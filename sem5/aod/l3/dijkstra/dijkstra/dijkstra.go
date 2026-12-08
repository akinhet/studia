package dijkstra

import (
	"container/heap"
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

func Dijkstra(g *Graph, source, target int) []int {
	dist := make([]int, g.N+1)
	items := make([]*Item, g.N+1)

	for i := 1; i <= g.N; i++ {
		dist[i] = Infinity
	}

	pq := make(PriorityQueue, 0)
	heap.Init(&pq)

	dist[source] = 0

	items[source] = &Item{
		value:    source,
		priority: 0,
	}

	heap.Push(&pq, items[source])

	for pq.Len() > 0 {
		item := heap.Pop(&pq).(*Item)
		u := item.value

		if u == target {
			break
		}

		for _, edge := range g.Adj[u] {
			v := edge.To

			// Prevent integer overflow.
			if dist[u] > Infinity-edge.Cost {
				continue
			}

			newDist := dist[u] + edge.Cost

			if newDist >= dist[v] {
				continue
			}

			dist[v] = newDist

			if items[v] == nil {
				items[v] = &Item{
					value:    v,
					priority: newDist,
				}

				heap.Push(&pq, items[v])
			} else {
				items[v].priority = newDist
				heap.Fix(&pq, items[v].index)
			}
		}
	}

	return dist
}
