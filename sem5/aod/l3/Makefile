PYTHON := python3

INPUTS := ch9-1.1/inputs
RESULTS := results
ROAD := USA-road-d.USA.gr

SEED := 42
TIMEOUT := 1200

.PHONY: all build gen test ss p2p plots clean
.PHONY: dijkstra dial radixheap

all: test

build: dijkstra dial radixheap

.PHONY: test-dial

test-dial: dial
	$(PYTHON) benchmark.py \
		--inputs $(INPUTS) \
		--road $(ROAD) \
		--results $(RESULTS) \
		--seed $(SEED) \
		--timeout $(TIMEOUT) \
		--mode all \
		--alg dial

dijkstra:
	cd dijkstra && go build -o dijkstra-bin .

dial:
	cd dial && go build -o dial-bin .

radixheap:
	cd radixheap && go build -o radix-bin .

gen:
	$(MAKE) -C ch9-1.1
	$(MAKE) -C ch9-1.1 gen

test: build
	$(PYTHON) benchmark.py \
		--inputs $(INPUTS) \
		--road $(ROAD) \
		--results $(RESULTS) \
		--seed $(SEED) \
		--timeout $(TIMEOUT) \
		--mode all

ss: build
	$(PYTHON) benchmark.py \
		--inputs $(INPUTS) \
		--road $(ROAD) \
		--results $(RESULTS) \
		--seed $(SEED) \
		--timeout $(TIMEOUT) \
		--mode ss

p2p: build
	$(PYTHON) benchmark.py \
		--inputs $(INPUTS) \
		--road $(ROAD) \
		--results $(RESULTS) \
		--seed $(SEED) \
		--timeout $(TIMEOUT) \
		--mode p2p

plots:
	$(PYTHON) plots.py $(RESULTS)

clean:
	rm -rf $(RESULTS)
	rm -f dijkstra/dijkstra-bin
	rm -f dial/dial-bin
	rm -f radixheap/radix-bin
