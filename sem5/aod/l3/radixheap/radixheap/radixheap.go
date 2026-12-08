package radixheap

import "math/bits"

type RadixItem struct {
	value  int
	key    uint64
	bucket int
	index  int
}

type RadixHeap struct {
	buckets [65][]*RadixItem
	last    uint64
	size    int
}

func (h *RadixHeap) Len() int {
	return h.size
}

func (h *RadixHeap) bucketIndex(key uint64) int {
	return bits.Len64(key ^ h.last)
}

func (h *RadixHeap) insert(item *RadixItem) {
	b := h.bucketIndex(item.key)

	item.bucket = b
	item.index = len(h.buckets[b])

	h.buckets[b] = append(h.buckets[b], item)
}

func (h *RadixHeap) remove(item *RadixItem) {
	b := item.bucket
	i := item.index

	bucket := h.buckets[b]
	last := len(bucket) - 1

	bucket[i] = bucket[last]
	bucket[i].index = i

	bucket[last] = nil
	h.buckets[b] = bucket[:last]

	item.index = -1
	item.bucket = -1
}

func (h *RadixHeap) Push(value int, key uint64) *RadixItem {
	if key < h.last {
		panic("radix heap: key smaller than last minimum")
	}

	item := &RadixItem{
		value: value,
		key:   key,
	}

	h.insert(item)
	h.size++

	return item
}

func (h *RadixHeap) DecreaseKey(item *RadixItem, key uint64) {
	if key < h.last || key > item.key {
		panic("radix heap: invalid decrease-key")
	}

	h.remove(item)
	item.key = key
	h.insert(item)
}

func (h *RadixHeap) Pop() *RadixItem {
	if h.size == 0 {
		return nil
	}

	if len(h.buckets[0]) == 0 {
		// Find the first nonempty bucket.
		b := 1
		for len(h.buckets[b]) == 0 {
			b++
		}

		// Find the minimum key in that bucket.
		newLast := h.buckets[b][0].key

		for _, item := range h.buckets[b] {
			if item.key < newLast {
				newLast = item.key
			}
		}

		h.last = newLast

		// Redistribute all items from the selected bucket.
		items := h.buckets[b]
		h.buckets[b] = nil

		for _, item := range items {
			h.insert(item)
		}
	}

	// All items in bucket 0 have key == h.last.
	item := h.buckets[0][len(h.buckets[0])-1]

	h.remove(item)
	h.size--

	return item
}
