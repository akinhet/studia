package radixheap

import "math"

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

func Radix(g *Graph, source, target int) []int {
	dist := make([]int, g.N+1)
	items := make([]*RadixItem, g.N+1)

	for i := 1; i <= g.N; i++ {
		dist[i] = Infinity
	}

	h := RadixHeap{}

	dist[source] = 0
	items[source] = h.Push(source, 0)

	for h.Len() > 0 {
		item := h.Pop()
		u := item.value

		items[u] = nil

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

			dist[v] = newDist

			if items[v] == nil {
				items[v] = h.Push(v, uint64(newDist))
			} else {
				h.DecreaseKey(items[v], uint64(newDist))
			}
		}
	}

	return dist
}
