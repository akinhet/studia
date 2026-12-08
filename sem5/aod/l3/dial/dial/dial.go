package dial

import (
	"math"
)

const Infinity = math.MaxInt

type Edge struct {
	To   int
	Cost int
}

type Graph struct {
	Adj     [][]Edge
	N       int
	M       int
	MinCost int
	MaxCost int
}

func NewGraph(n int) *Graph {
	return &Graph{
		Adj:     make([][]Edge, n+1),
		N:       n,
		MinCost: Infinity,
		MaxCost: 0,
	}
}

func (g *Graph) AddEdge(from, to, cost int) {
	g.Adj[from] = append(g.Adj[from], Edge{
		To:   to,
		Cost: cost,
	})

	g.M++
	g.MinCost = min(g.MinCost, cost)
	g.MaxCost = max(g.MaxCost, cost)
}

func Dial(g *Graph, source, target int) []int {
	dist := make([]int, g.N+1)
	prev := make([]int, g.N+1)
	next := make([]int, g.N+1)

	// Distance -> first vertex in the bucket.
	buckets := make(map[int]int)

	for i := 1; i <= g.N; i++ {
		dist[i] = Infinity
	}

	// Insert a vertex at the beginning of a bucket.
	insert := func(v, d int) {
		head := buckets[d]

		prev[v] = 0
		next[v] = head

		if head != 0 {
			prev[head] = v
		}

		buckets[d] = v
	}

	// Remove a vertex from its current bucket.
	remove := func(v, d int) {
		p := prev[v]
		n := next[v]

		if p != 0 {
			next[p] = n
		} else {
			if n != 0 {
				buckets[d] = n
			} else {
				delete(buckets, d)
			}
		}

		if n != 0 {
			prev[n] = p
		}

		prev[v] = 0
		next[v] = 0
	}

	dist[source] = 0
	insert(source, 0)

	current := 0
	active := 1

	for active > 0 {
		// Find the next nonempty bucket.
		for buckets[current] == 0 {
			current++
		}

		// Extract the vertex with minimum distance.
		u := buckets[current]

		remove(u, current)
		active--

		if u == target {
			break
		}

		for _, edge := range g.Adj[u] {
			v := edge.To

			if dist[u] > Infinity-edge.Cost {
				continue
			}

			newDist := dist[u] + edge.Cost

			if newDist >= dist[v] {
				continue
			}

			if dist[v] != Infinity {
				remove(v, dist[v])
			} else {
				active++
			}

			dist[v] = newDist
			insert(v, newDist)
		}
	}

	return dist
}
