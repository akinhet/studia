package main

import (
	"fmt"
	"math/rand"
	"sync"
	"time"
	"unicode"
)

const (
	NrOfTravelers = 15

	MinSteps = 10
	MaxSteps = 100

	MinDelay = 10 * time.Millisecond
	MaxDelay = 50 * time.Millisecond

	Timeout = MaxDelay * 2

	BoardWidth  = 15
	BoardHeight = 15

	MaxWildLocators = 10

	MinWildLifetime = 200 * time.Millisecond
	MaxWildLifetime = time.Second

	MaxSpawnDelay  = 800 * time.Millisecond
	CellCheckDelay = 10 * time.Millisecond

	NrOfTraps = 10
	TrapDelay = 50 * time.Millisecond
)

var startTime = time.Now()

type Position struct {
	X, Y int
}

type Trace struct {
	TimeStamp time.Duration
	ID        int
	Position  Position
	Symbol    rune
}

type TracesSequence struct {
	Traces []Trace
}

func printTrace(t Trace) {
	fmt.Printf(
		"%.9f %d %d %d %c\n",
		t.TimeStamp.Seconds(),
		t.ID,
		t.Position.X,
		t.Position.Y,
		t.Symbol,
	)
}

func printTraces(ts TracesSequence) {
	for _, trace := range ts.Traces {
		printTrace(trace)
	}
}

func printer(
	reports <-chan TracesSequence,
	done *sync.WaitGroup,
) {
	defer done.Done()

	for traces := range reports {
		printTraces(traces)
	}
}

type WildLocator struct {
	ID      int
	Symbol  rune
	Expires time.Time
	Traces  TracesSequence
}

type CellState int

const (
	Free CellState = iota
	Occupied
	Wild
	TrappedWild
)

type EnterResult int

const (
	Rejected EnterResult = iota
	Entered
	Trapped
)

type StepResult int

const (
	Moved StepResult = iota
	Blocked
	Dead
	Caught
)

type EnterRequest struct {
	From    Position
	Initial bool
	Result  chan EnterResult
}

type WildRequest struct {
	Locator WildLocator
	Result  chan bool
}

type Cell struct {
	Enter       chan EnterRequest
	ReceiveWild chan WildRequest
	Leave       chan struct{}
}

var Board [BoardWidth][BoardHeight]Cell

func neighbor(p Position, direction int) Position {
	switch direction {
	case 0:
		p.Y = (p.Y + 1) % BoardHeight
	case 1:
		p.Y = (p.Y + BoardHeight - 1) % BoardHeight
	case 2:
		p.X = (p.X + 1) % BoardWidth
	case 3:
		p.X = (p.X + BoardWidth - 1) % BoardWidth
	}

	return p
}

func cellTask(
	position Position,
	cell Cell,
	seed int64,
	spawnID int,
	trapID int,
	reports chan<- TracesSequence,
	finish <-chan struct{},
	stop <-chan struct{},
	ready *sync.WaitGroup,
	quiet *sync.WaitGroup,
	wg *sync.WaitGroup,
) {
	defer wg.Done()

	rng := rand.New(rand.NewSource(seed))

	state := Free

	var wildLocator WildLocator

	pendingWildID := spawnID

	spawnTime := time.Now().Add(
		time.Duration(
			rng.Float64() * float64(MaxSpawnDelay),
		),
	)

	isTrap := trapID >= 0

	var trapTraces TracesSequence
	var trapRelease time.Time

	finishing := false
	quietReported := false

	storeTrapTrace := func(initial bool) {
		stamp := time.Since(startTime)

		if initial {
			stamp = 0
		}

		trapTraces.Traces = append(
			trapTraces.Traces,
			Trace{
				TimeStamp: stamp,
				ID:        NrOfTravelers + MaxWildLocators + trapID,
				Position:  position,
				Symbol:    '#',
			},
		)
	}

	if isTrap {
		storeTrapTrace(true)
	}

	ready.Done()

	storeWildTrace := func(disappearing bool) {
		symbol := wildLocator.Symbol

		if disappearing {
			symbol = '.'
		}

		wildLocator.Traces.Traces = append(
			wildLocator.Traces.Traces,
			Trace{
				TimeStamp: time.Since(startTime),
				ID:        wildLocator.ID,
				Position:  position,
				Symbol:    symbol,
			},
		)
	}

	spawnWild := func() {
		lifetime := MinWildLifetime + time.Duration(
			rng.Float64()*
				float64(MaxWildLifetime-MinWildLifetime),
		)

		wildLocator = WildLocator{
			ID:      NrOfTravelers + pendingWildID,
			Symbol:  rune('0' + pendingWildID),
			Expires: time.Now().Add(lifetime),
		}

		pendingWildID = -1
		state = Wild

		storeWildTrace(false)
	}

	removeWild := func() {
		storeWildTrace(true)

		if isTrap {
			storeTrapTrace(false)
		}

		reports <- wildLocator.Traces

		wildLocator = WildLocator{}
		state = Free
	}

	expireWild := func() {
		now := time.Now()

		if (state == Wild &&
			!now.Before(wildLocator.Expires)) ||
			(state == TrappedWild &&
				!now.Before(trapRelease)) {

			removeWild()
		}
	}

	checkWild := func() {
		expireWild()

		if !finishing &&
			!isTrap &&
			state == Free &&
			pendingWildID >= 0 &&
			!time.Now().Before(spawnTime) {

			spawnWild()
		}
	}

	relocateWild := func(from Position) bool {
		for direction := 0; direction < 4; direction++ {
			next := neighbor(position, direction)

			if next == from {
				continue
			}

			result := make(chan bool, 1)

			request := WildRequest{
				Locator: wildLocator,
				Result:  result,
			}

			select {
			case Board[next.X][next.Y].ReceiveWild <- request:

				if <-result {
					wildLocator = WildLocator{}
					state = Free

					return true
				}

			default:

			}
		}

		return false
	}

	ticker := time.NewTicker(CellCheckDelay)
	defer ticker.Stop()

	for {
		checkWild()

		if finishing &&
			!quietReported &&
			state != Wild &&
			state != TrappedWild {

			quietReported = true
			quiet.Done()
		}

		var enter chan EnterRequest

		if state != Occupied {
			enter = cell.Enter
		}

		select {

		case request := <-enter:

			expireWild()

			result := Rejected

			switch state {

			case Free:

				if !isTrap {
					state = Occupied
					result = Entered

				} else if !request.Initial {

					state = Occupied
					result = Trapped
				}

			case Wild:

				if !request.Initial &&
					relocateWild(request.From) {

					state = Occupied
					result = Entered
				}

			case TrappedWild:

			case Occupied:
			}

			request.Result <- result

		case request := <-cell.ReceiveWild:

			expireWild()

			success := state == Free

			if success {
				wildLocator = request.Locator

				if isTrap {

					state = TrappedWild
					wildLocator.Symbol = '!'

					trapRelease = time.Now().Add(
						TrapDelay,
					)

				} else {
					state = Wild
				}

				storeWildTrace(false)
			}

			request.Result <- success

		case <-cell.Leave:

			state = Free

			if isTrap {
				storeTrapTrace(false)
			}

		case <-ticker.C:

		case <-finish:

			finishing = true
			pendingWildID = -1

			finish = nil

		case <-stop:

			if isTrap {
				reports <- trapTraces
			}

			return
		}
	}
}

type Traveler struct {
	ID       int
	Symbol   rune
	Position Position
}

func makeStep(
	t *Traveler,
	rng *rand.Rand,
) StepResult {

	next := neighbor(t.Position, rng.Intn(4))

	result := make(chan EnterResult, 1)

	request := EnterRequest{
		From:    t.Position,
		Initial: false,
		Result:  result,
	}

	timer := time.NewTimer(Timeout)
	defer timer.Stop()

	select {
	case Board[next.X][next.Y].Enter <- request:

	case <-timer.C:
		return Dead
	}

	outcome := <-result

	if outcome == Rejected {
		return Blocked
	}

	Board[t.Position.X][t.Position.Y].Leave <- struct{}{}

	t.Position = next
	if outcome == Trapped {
		return Caught
	}

	return Moved
}

func travelerTask(
	id int,
	seed int64,
	symbol rune,
	start <-chan struct{},
	reports chan<- TracesSequence,
	ready *sync.WaitGroup,
	wg *sync.WaitGroup,
) {
	defer wg.Done()
	rng := rand.New(rand.NewSource(seed))

	traveler := Traveler{
		ID:     id,
		Symbol: symbol,
	}

findstart:
	for {
		p := Position{
			X: rng.Intn(BoardWidth),
			Y: rng.Intn(BoardHeight),
		}

		result := make(chan EnterResult, 1)

		request := EnterRequest{
			From:    p,
			Initial: true,
			Result:  result,
		}

		select {
		case Board[p.X][p.Y].Enter <- request:

			if <-result == Entered {
				traveler.Position = p
				break findstart
			}

		default:
		}
	}

	traces := TracesSequence{
		Traces: make([]Trace, 0, MaxSteps+2),
	}

	storeTrace := func(stamp time.Duration) {
		traces.Traces = append(
			traces.Traces,
			Trace{
				TimeStamp: stamp,
				ID:        traveler.ID,
				Position:  traveler.Position,
				Symbol:    traveler.Symbol,
			},
		)
	}

	storeTrace(0)
	nrOfSteps := MinSteps + rng.Intn(MaxSteps-MinSteps)
	ready.Done()
	<-start

travel:
	for step := 0; step <= nrOfSteps; step++ {
		time.Sleep(
			MinDelay + time.Duration(
				rng.Float64()*
					float64(MaxDelay-MinDelay),
			),
		)

		switch makeStep(&traveler, rng) {
		case Moved:
			storeTrace(time.Since(startTime))

		case Blocked:
		case Dead:
			traveler.Symbol = unicode.ToLower(
				traveler.Symbol,
			)
			storeTrace(time.Since(startTime))
			break travel

		case Caught:
			traveler.Symbol = unicode.ToLower(
				traveler.Symbol,
			)

			storeTrace(time.Since(startTime))
			time.Sleep(TrapDelay)
			Board[traveler.Position.X][traveler.Position.Y].Leave <- struct{}{}
			break travel
		}
	}

	reports <- traces
}

func main() {
	fmt.Printf(
		"-1 %d %d %d\n",
		NrOfTravelers+MaxWildLocators+NrOfTraps,
		BoardWidth,
		BoardHeight,
	)

	reports := make(chan TracesSequence)
	start := make(chan struct{})
	finish := make(chan struct{})
	stop := make(chan struct{})

	var travelersWG sync.WaitGroup
	var printerWG sync.WaitGroup
	var cellsWG sync.WaitGroup
	var readyWG sync.WaitGroup
	var quietWG sync.WaitGroup

	rng := rand.New(rand.NewSource(
		time.Now().UnixNano(),
	))

	var spawnIDs [BoardWidth][BoardHeight]int
	var trapIDs [BoardWidth][BoardHeight]int

	for x := 0; x < BoardWidth; x++ {
		for y := 0; y < BoardHeight; y++ {
			spawnIDs[x][y] = -1
			trapIDs[x][y] = -1
		}
	}

	for i := 0; i < NrOfTraps; i++ {
		for {
			x := rng.Intn(BoardWidth)
			y := rng.Intn(BoardHeight)

			if trapIDs[x][y] == -1 {
				trapIDs[x][y] = i
				break
			}
		}
	}

	for i := 0; i < MaxWildLocators; i++ {
		for {
			x := rng.Intn(BoardWidth)
			y := rng.Intn(BoardHeight)

			if spawnIDs[x][y] == -1 &&
				trapIDs[x][y] == -1 {

				spawnIDs[x][y] = i
				break
			}
		}
	}

	for x := 0; x < BoardWidth; x++ {
		for y := 0; y < BoardHeight; y++ {
			Board[x][y] = Cell{
				Enter:       make(chan EnterRequest),
				ReceiveWild: make(chan WildRequest),
				Leave:       make(chan struct{}),
			}
		}
	}

	printerWG.Add(1)
	go printer(reports, &printerWG)

	cellsWG.Add(BoardWidth * BoardHeight)
	quietWG.Add(BoardWidth * BoardHeight)
	readyWG.Add(BoardWidth * BoardHeight)

	for x := 0; x < BoardWidth; x++ {
		for y := 0; y < BoardHeight; y++ {

			go cellTask(
				Position{X: x, Y: y},
				Board[x][y],
				rng.Int63(),
				spawnIDs[x][y],
				trapIDs[x][y],
				reports,
				finish,
				stop,
				&readyWG,
				&quietWG,
				&cellsWG,
			)
		}
	}

	readyWG.Wait()

	readyWG.Add(NrOfTravelers)
	travelersWG.Add(NrOfTravelers)
	for i := 0; i < NrOfTravelers; i++ {
		go travelerTask(
			i,
			rng.Int63(),
			rune('A'+i),
			start,
			reports,
			&readyWG,
			&travelersWG,
		)
	}

	readyWG.Wait()
	close(start)
	travelersWG.Wait()
	close(finish)
	quietWG.Wait()
	close(stop)
	cellsWG.Wait()
	close(reports)
	printerWG.Wait()
}
