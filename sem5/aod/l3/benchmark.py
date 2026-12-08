import argparse
import csv
import random
import subprocess
import io

from pathlib import Path


ALGORITHMS = {
    "dijkstra": "./dijkstra/dijkstra-bin",
    "dial": "./dial/dial-bin",
    "radixheap": "./radixheap/radix-bin",
}

FAMILIES = {
    "Random4-n": [2**i for i in range(10, 22)],
    "Random4-C": list(range(16)),
    "Long-n":    [2**i for i in range(10, 22)],
    "Long-C":    list(range(16)),
    "Square-n":  [2**i for i in range(10, 22)],
    "Square-C":  list(range(16)),
    "USA-road-d": ["USA"],
}


def find_graph(inputs, family, param):
    if family.endswith("-n"):
        param = param.bit_length() - 1

    path = inputs / family / f"{family}.{param}.0.gr"

    return path if path.exists() else None


def read_header(graph):
    with graph.open() as f:
        for line in f:
            if line.startswith("p "):
                _, _, n, m = line.split()
                return int(n), int(m)

    raise ValueError(f"Missing graph header: {graph}")


def write_ss(path, sources):
    with path.open("w") as f:
        f.write(f"p aux sp ss {len(sources)}\n")

        for s in sources:
            f.write(f"s {s}\n")


def write_p2p(path, pairs):
    with path.open("w") as f:
        f.write(f"p aux sp p2p {len(pairs)}\n")

        for s, t in pairs:
            f.write(f"q {s} {t}\n")


def run(algorithm, graph, queries, output, mode, timeout):
    output.unlink(missing_ok=True)

    print(
        f"{algorithm:12} {graph.name:30} {queries.name}",
        flush=True,
    )

    try:
        subprocess.run(
            [
                ALGORITHMS[algorithm],
                "-d", str(graph),
                f"-{mode}", str(queries),
                f"-o{mode}", str(output),
            ],
            timeout=timeout,
            check=True,
        )

        return "ok"

    except subprocess.TimeoutExpired:
        output.unlink(missing_ok=True)
        return "timeout"

    except subprocess.CalledProcessError as e:
        output.unlink(missing_ok=True)
        return f"error:{e.returncode}"


def read_time(path):
    with path.open() as f:
        for line in f:
            if line.startswith("t "):
                return float(line.split()[1])

    raise ValueError(f"Missing time: {path}")


def read_distances(path):
    distances = {}

    with path.open() as f:
        for line in f:
            if line.startswith("d "):
                _, s, t, d = line.split()
                distances[int(s), int(t)] = int(d)

    return distances


def test_ss(args, family, param, graph, writer):
    n, m = read_header(graph)

    if family.endswith("-C"):
        C = 4**param
    elif family.endswith("-n"):
        C = n
    else:
        C = ""

    directory = args.results / family / str(param)
    directory.mkdir(parents=True, exist_ok=True)

    rng = random.Random(f"{args.seed}:{family}:{param}")

    tests = {
        "single": [1],
        "random5": rng.sample(range(1, n + 1), 5),
    }

    for test, sources in tests.items():
        queries = directory / f"{test}.ss"
        write_ss(queries, sources)

        for algorithm in ALGORITHMS:
            if args.alg != "all" and algorithm != args.alg:
                continue
            output = directory / f"{algorithm}.{test}.ss.res"

            status = run(
                algorithm,
                graph,
                queries,
                output,
                "ss",
                args.timeout,
            )

            elapsed = ""

            if status == "ok":
                try:
                    elapsed = read_time(output)
                except (OSError, ValueError):
                    status = "invalid-output"

            writer.writerow([
                family,
                param,
                graph.name,
                n,
                m,
                C,
                algorithm,
                test,
                elapsed,
                status,
            ])


def test_p2p(args, family, param, graph, writer):
    n, m = read_header(graph)

    directory = args.results / family / str(param)
    directory.mkdir(parents=True, exist_ok=True)

    rng = random.Random(f"{args.seed}:{family}:{param}:p2p")

    pairs = [(1, n)]

    while len(pairs) < 5:
        pair = tuple(rng.sample(range(1, n + 1), 2))

        if pair not in pairs:
            pairs.append(pair)

    queries = directory / "pairs.p2p"
    write_p2p(queries, pairs)

    results = {}

    for algorithm in ALGORITHMS:
        output = directory / f"{algorithm}.p2p.res"

        if output.exists():
            results[algorithm] = read_distances(output)
        else:
            results[algorithm] = {}

    for algorithm in ALGORITHMS:
        if args.alg != "all" and algorithm != args.alg:
            continue
        output = directory / f"{algorithm}.p2p.res"

        status = run(
            algorithm,
            graph,
            queries,
            output,
            "p2p",
            args.timeout,
        )

        if status == "ok":
            try:
                results[algorithm] = read_distances(output)
                continue
            except (OSError, ValueError):
                status = "invalid-output"

        results[algorithm] = {
            pair: status for pair in pairs
        }

    for s, t in pairs:
        distances = [
            results[algorithm].get((s, t), "missing")
            for algorithm in ALGORITHMS
        ]

        writer.writerow([
            family,
            param,
            graph.name,
            s,
            t,
            *distances,
        ])

        valid = [d for d in distances if isinstance(d, int)]

        if len(set(valid)) > 1:
            print(
                f"ERROR: inconsistent distances "
                f"{family}.{param}: {s} -> {t}: {distances}"
            )


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument("--inputs", type=Path, required=True)
    parser.add_argument("--road", type=Path, required=True)
    parser.add_argument("--results", type=Path, required=True)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--timeout", type=int, default=600)

    parser.add_argument(
        "--alg",
        choices=["all", *ALGORITHMS.keys()],
        default="all",
    )
    parser.add_argument(
        "--mode",
        choices=["all", "ss", "p2p"],
        default="all",
    )

    args = parser.parse_args()
    args.results.mkdir(parents=True, exist_ok=True)

    if args.mode in ("all", "ss"):
        csv_path = args.results / "ss.csv"
        previous = []

        if args.alg != "all" and csv_path.exists():
            with csv_path.open() as f:
                previous = [
                    row for row in csv.reader(f)
                    if row[5] != args.alg
                ][1:]

        with csv_path.open("w") as f:
            writer = csv.writer(f)

            writer.writerow([
                "family",
                "param",
                "graph",
                "n",
                "m",
                "C",
                "algorithm",
                "test",
                "time_ms",
                "status",
            ])
            writer.writerows(previous)

            for family, params in FAMILIES.items():
                for param in params:
                    graph = (
                        args.road
                        if family == "USA-road-d"
                        else find_graph(args.inputs, family, param)
                    )

                    if graph is None or not graph.exists():
                        print(f"MISSING: {family}.{param}.gr")
                        continue

                    test_ss(args, family, param, graph, writer)
                    f.flush()

    if args.mode in ("all", "p2p"):
        with (args.results / "p2p.csv").open("w") as f:
            writer = csv.writer(f)

            writer.writerow([
                "family",
                "param",
                "graph",
                "source",
                "target",
                *ALGORITHMS.keys(),
            ])

            for family, params in FAMILIES.items():
                # Only test the largest required instance.
                param = params[-1]

                graph = (
                    args.road
                    if family == "USA-road-d"
                    else find_graph(args.inputs, family, param)
                )

                if graph is None or not graph.exists():
                    print(f"MISSING: {family}.{param}.gr")
                    continue

                test_p2p(args, family, param, graph, writer)
                f.flush()


if __name__ == "__main__":
    main()
