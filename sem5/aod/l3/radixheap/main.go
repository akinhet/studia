package main

import (
	"bufio"
	"flag"
	"fmt"
	"os"
	"strings"
	"time"

	"radixheap/radixheap"
)

type Pair struct {
	Source int
	Target int
}

// Read a DIMACS .gr file.
func readGraph(path string) (*radixheap.Graph, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()

	var g *radixheap.Graph
	var expectedEdges int

	scanner := bufio.NewScanner(file)

	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())

		if line == "" {
			continue
		}

		switch line[0] {
		case 'c':
			continue

		case 'p':
			var n, m int

			_, err := fmt.Sscanf(line, "p sp %d %d", &n, &m)
			if err != nil {
				return nil, err
			}

			if g != nil || n <= 0 || m < 0 {
				return nil, fmt.Errorf("invalid graph header")
			}

			g = radixheap.NewGraph(n)
			expectedEdges = m

		case 'a':
			var u, v, cost int

			_, err := fmt.Sscanf(
				line, "a %d %d %d", &u, &v, &cost,
			)
			if err != nil {
				return nil, err
			}

			if g == nil {
				return nil, fmt.Errorf("missing graph header")
			}

			if u < 1 || u > g.N ||
				v < 1 || v > g.N ||
				cost < 0 {
				return nil, fmt.Errorf("invalid edge: %s", line)
			}

			g.AddEdge(u, v, cost)
		}
	}

	if err := scanner.Err(); err != nil {
		return nil, err
	}

	if g == nil {
		return nil, fmt.Errorf("missing graph header")
	}

	if g.M != expectedEdges {
		return nil, fmt.Errorf("incorrect number of edges")
	}

	if g.M == 0 {
		g.MinCost = 0
	}

	return g, nil
}

// Read a DIMACS .ss or .p2p file.
// For single-source queries Target is set to 0.
func readQueries(path, mode string) ([]Pair, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()

	var queries []Pair
	expected := -1

	scanner := bufio.NewScanner(file)

	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())

		if line == "" {
			continue
		}

		switch line[0] {
		case 'c':
			continue

		case 'p':
			var fileMode string

			_, err := fmt.Sscanf(
				line, "p aux sp %s %d",
				&fileMode, &expected,
			)
			if err != nil {
				return nil, err
			}

			if fileMode != mode || expected < 0 {
				return nil, fmt.Errorf("invalid query header")
			}

			queries = make([]Pair, 0, expected)

		case 's':
			if mode != "ss" || expected < 0 {
				return nil, fmt.Errorf("unexpected source")
			}

			var s int

			_, err := fmt.Sscanf(line, "s %d", &s)
			if err != nil {
				return nil, err
			}

			queries = append(queries, Pair{
				Source: s,
				Target: 0,
			})

		case 'q':
			if mode != "p2p" || expected < 0 {
				return nil, fmt.Errorf("unexpected pair")
			}

			var s, t int

			_, err := fmt.Sscanf(line, "q %d %d", &s, &t)
			if err != nil {
				return nil, err
			}

			queries = append(queries, Pair{
				Source: s,
				Target: t,
			})
		}
	}

	if err := scanner.Err(); err != nil {
		return nil, err
	}

	if expected < 0 || len(queries) != expected {
		return nil, fmt.Errorf("incorrect number of queries")
	}

	return queries, nil
}

func run(
	graphPath string,
	queryPath string,
	outputPath string,
	mode string,
) error {
	g, err := readGraph(graphPath)
	if err != nil {
		return err
	}

	queries, err := readQueries(queryPath, mode)
	if err != nil {
		return err
	}

	for _, q := range queries {
		if q.Source < 1 || q.Source > g.N {
			return fmt.Errorf("invalid source: %d", q.Source)
		}

		if mode == "p2p" &&
			(q.Target < 1 || q.Target > g.N) {
			return fmt.Errorf("invalid target: %d", q.Target)
		}
	}

	if mode == "ss" && len(queries) == 0 {
		return fmt.Errorf("no sources provided")
	}

	file, err := os.Create(outputPath)
	if err != nil {
		return err
	}
	defer file.Close()

	writer := bufio.NewWriter(file)

	if mode == "ss" {
		fmt.Fprintln(writer, "p res sp ss radixheap")
	}

	fmt.Fprintf(
		writer, "f %s %s\n",
		graphPath, queryPath,
	)

	fmt.Fprintf(
		writer, "g %d %d %d %d\n",
		g.N, g.M, g.MinCost, g.MaxCost,
	)

	switch mode {
	case "ss":
		var total time.Duration

		for _, q := range queries {
			start := time.Now()

			radixheap.Radix(g, q.Source, 0)

			total += time.Since(start)
		}

		average := float64(total) /
			float64(len(queries)) /
			float64(time.Millisecond)

		fmt.Fprintf(writer, "t %.6f\n", average)

	case "p2p":
		for _, q := range queries {
			dist := radixheap.Radix(
				g, q.Source, q.Target,
			)

			distance := dist[q.Target]

			if distance == radixheap.Infinity {
				distance = -1
			}

			fmt.Fprintf(
				writer, "d %d %d %d\n",
				q.Source, q.Target, distance,
			)
		}
	}

	return writer.Flush()
}

func main() {
	graphPath := flag.String("d", "", "Graph file")

	ssPath := flag.String("ss", "", "Source file")
	ossPath := flag.String("oss", "", "SS output file")

	p2pPath := flag.String("p2p", "", "Pair file")
	op2pPath := flag.String("op2p", "", "P2P output file")

	flag.Parse()

	var err error

	switch {
	case *graphPath != "" &&
		*ssPath != "" &&
		*ossPath != "" &&
		*p2pPath == "" &&
		*op2pPath == "":

		err = run(*graphPath, *ssPath, *ossPath, "ss")

	case *graphPath != "" &&
		*p2pPath != "" &&
		*op2pPath != "" &&
		*ssPath == "" &&
		*ossPath == "":

		err = run(*graphPath, *p2pPath, *op2pPath, "p2p")

	default:
		fmt.Fprintln(os.Stderr, "Invalid arguments")
		flag.Usage()
		os.Exit(1)
	}

	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
