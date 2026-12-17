#!/usr/bin/env python3
"""
ZagBench – Benchmark base class, Run timer and command-line entry point
(Python port of Benchmark.class.st; same layout as java/Benchmark.java).

Usage: python benchmark.py <BenchmarkName> [numIterations [innerIterations]] [--warmup=N]

--warmup=N runs the benchmark N extra times first, untimed, so start-up effects
are over before the timed runs (default 0).

Example:
  python benchmark.py MemoizedFibonacci
  python benchmark.py Fannkuch 2 10
  python benchmark.py MatrixInversion 10 250
  python benchmark.py DataFrame 10 500

Only sys and time are imported here (harness infrastructure).
The statistics helpers are hand-rolled (no statistics module); the standard
deviation uses the built-in square root, the same as Smalltalk's `sqrt` (math.sqrt), and
no standard-library imports are used for computation in the subclasses.
Run from the directory containing mnist_test.csv when running BeDataFrame.
"""
import math
import sys
import time


# ---------------------------------------------------------------------------
# Benchmark base class
# ---------------------------------------------------------------------------

class Benchmark:
    """Abstract base for every ZagBench benchmark.

    Sub-classes must override ``inner_benchmark_loop`` (and optionally
    declare ``MAIN_ITERATIONS`` / ``INNER_ITERATIONS`` class variables to
    set per-benchmark defaults used by the Run harness).
    """

    # Override these in sub-classes to set benchmark-specific defaults.
    MAIN_ITERATIONS = 10
    INNER_ITERATIONS = 250000

    def inner_benchmark_loop(self, inner_iterations):
        """Run the benchmark for *inner_iterations* and return True on success."""
        raise NotImplementedError(
            "Sub-classes must implement inner_benchmark_loop(inner_iterations)"
        )


# ---------------------------------------------------------------------------
# Command-line entry point
# ---------------------------------------------------------------------------

def _print_usage():
    print("Usage: python benchmark.py <benchmark> [num-iterations [inner-iter]] [--warmup=N]")
    print()
    print("  benchmark      BeMemoizedFibonacci | BeFannkuch | BeMatrixInversion |")
    print("                 BeResilientBlocks   | BeStressGC | BeDataFrame       |")
    print("                 BeRichards | BeDeltaBlue | BeNBody | BeQueens | BeSieve | BeMandelbrot")
    print("  num-iterations number of timed runs (default: benchmark default)")
    print("  inner-iter     inner loop count    (default: benchmark default)")
    print("  --warmup=N     untimed runs before the timed ones (default: 0)")


def _parse_positive(s, what):
    """Parse a whole number >= 1, or print usage and exit 1."""
    return _parse_whole(s, what, 1)


def _parse_whole(s, what, minimum):
    """Parse a whole number >= minimum, or print usage and exit 1."""
    if not (s.isascii() and s.isdigit()) or int(s) < minimum:
        print("Error: {} must be a whole number >= {}, got '{}'".format(what, minimum, s))
        _print_usage()
        sys.exit(1)
    return int(s)


def main(args):
    # Optional flag --warmup=N (anywhere); everything else is positional.
    warmup = 0
    pos = []
    for a in args:
        if a.startswith("--warmup="):
            warmup = _parse_whole(a[len("--warmup="):], "--warmup", 0)
        else:
            pos.append(a)
    if len(pos) < 1:
        _print_usage()
        sys.exit(1)

    run = Run(pos[0])
    if len(pos) > 1:
        run.set_num_iterations(_parse_positive(pos[1], "num-iterations"))
    if len(pos) > 2:
        run.set_inner_iterations(_parse_positive(pos[2], "inner-iter"))
    run.set_warmup_iterations(warmup)

    run.run_benchmark()
    run.print_total()



# ---------------------------------------------------------------------------
# Hand-rolled statistics helpers (no math / statistics import)
# ---------------------------------------------------------------------------

def _insertion_sort(lst):
    """In-place insertion sort on a plain Python list."""
    n = len(lst)
    for i in range(1, n):
        key = lst[i]
        j = i - 1
        while j >= 0 and lst[j] > key:
            lst[j + 1] = lst[j]
            j -= 1
        lst[j + 1] = key


def _median_of(arr, start, stop):
    """Exact median of sorted arr[start:stop]; an even count gives the average of the middle two."""
    n = stop - start
    if n <= 0:
        return 0
    mid = start + n // 2
    if n % 2 == 1:
        return arr[mid]
    return (arr[mid - 1] + arr[mid]) / 2


def run_statistics(times):
    """Statistics of the run times, all in µs: [mean, std_dev, min, Q1, median, Q3, max].

    - mean is exact (not truncated).
    - std_dev is the population standard deviation (divide by n, as in
      Are We Fast Yet), computed in two passes for accuracy.
    - Quartiles use the median-of-halves method: split the sorted times at the
      median; with an odd count the median is left out of both halves. With one
      run, Q1 = median = Q3 = that run.
    """
    n = len(times)
    if n == 0:
        return [0, 0, 0, 0, 0, 0, 0]
    s = [0] * n
    for i in range(n):
        s[i] = times[i]
    _insertion_sort(s)

    total = 0
    for i in range(n):
        total += s[i]
    mean = total / n

    sum_sq = 0.0
    for i in range(n):
        d = s[i] - mean
        sum_sq += d * d
    sd = math.sqrt(sum_sq / n)  # built-in square root, the same as Smalltalk's `sqrt`

    median = _median_of(s, 0, n)
    half = n // 2
    q1 = median if n < 2 else _median_of(s, 0, half)
    q3 = median if n < 2 else _median_of(s, n - half, n)
    return [mean, sd, s[0], q1, median, q3, s[n - 1]]


def _round_us(x):
    """Round half up to a whole µs, for printing (values are never negative)."""
    return int(x + 0.5)


# ---------------------------------------------------------------------------
# Benchmark name → (module_name, class_name) registry
# ---------------------------------------------------------------------------

_REGISTRY = {
    "memoizedfibonacci":   ("be_memoized_fibonacci",  "BeMemoizedFibonacci"),
    "bememoizedfibonacci": ("be_memoized_fibonacci",  "BeMemoizedFibonacci"),
    "fannkuch":            ("be_fannkuch",             "BeFannkuch"),
    "befannkuch":          ("be_fannkuch",             "BeFannkuch"),
    "matrixinversion":     ("be_matrix_inversion",     "BeMatrixInversion"),
    "bematrixinversion":   ("be_matrix_inversion",     "BeMatrixInversion"),
    "resilientblocks":     ("be_resilient_blocks",     "BeResilientBlocks"),
    "beresilientblocks":   ("be_resilient_blocks",     "BeResilientBlocks"),
    "stressgc":            ("be_stress_gc",            "BeStressGC"),
    "bestressgc":          ("be_stress_gc",            "BeStressGC"),
    "dataframe":           ("be_data_frame",           "BeDataFrame"),
    "bedataframe":         ("be_data_frame",           "BeDataFrame"),
    "richards":            ("be_richards",             "BeRichards"),
    "berichards":          ("be_richards",             "BeRichards"),
    "deltablue":           ("be_delta_blue",           "BeDeltaBlue"),
    "bedeltablue":         ("be_delta_blue",           "BeDeltaBlue"),
    "nbody":               ("be_nbody",                "BeNBody"),
    "benbody":             ("be_nbody",                "BeNBody"),
    "queens":              ("be_queens",               "BeQueens"),
    "bequeens":            ("be_queens",               "BeQueens"),
    "sieve":               ("be_sieve",                "BeSieve"),
    "besieve":             ("be_sieve",                "BeSieve"),
    "mandelbrot":          ("be_mandelbrot",           "BeMandelbrot"),
    "bemandelbrot":        ("be_mandelbrot",           "BeMandelbrot"),
}


class Run:
    """Times a benchmark and reports statistics matching Pharo's reportBenchmark."""

    def __init__(self, name):
        self._name = name
        self._num_iterations = None   # None → use bench class default
        self._inner_iterations = None # None → use bench class default
        self._warmup_iterations = 0   # untimed runs before the timed ones
        self._times = []

    # ------------------------------------------------------------------
    # Public API used by main()
    # ------------------------------------------------------------------

    def set_num_iterations(self, n):
        self._num_iterations = n

    def set_inner_iterations(self, n):
        self._inner_iterations = n

    def set_warmup_iterations(self, n):
        self._warmup_iterations = n

    def run_benchmark(self):
        print("Starting {} benchmark ...".format(self._name), flush=True)
        bench_class = self._load_benchmark_class()

        num_iters   = self._num_iterations   if self._num_iterations   is not None \
                      else bench_class.MAIN_ITERATIONS
        inner_iters = self._inner_iterations if self._inner_iterations is not None \
                      else bench_class.INNER_ITERATIONS

        if self._warmup_iterations > 0:
            print("Warming up: {} untimed run(s) ...".format(self._warmup_iterations), flush=True)
            for _ in range(self._warmup_iterations):
                if not bench_class().inner_benchmark_loop(inner_iters):
                    raise RuntimeError("Benchmark failed with incorrect result (warm-up)")

        for _ in range(num_iters):
            bench = bench_class()
            self._measure(bench, inner_iters)

        self._num_iterations = num_iters  # remember for print_total

    def print_total(self):
        self._report()

    # ------------------------------------------------------------------
    # Private helpers
    # ------------------------------------------------------------------

    def _load_benchmark_class(self):
        key = self._name.lower()
        if key not in _REGISTRY:
            raise RuntimeError("Unknown benchmark: {}".format(self._name))
        module_name, class_name = _REGISTRY[key]
        # Use built-in __import__ – no 'import importlib' needed.
        mod = __import__(module_name)
        return getattr(mod, class_name)

    def _measure(self, bench, inner_iterations):
        start_us = time.perf_counter_ns() // 1000
        ok = bench.inner_benchmark_loop(inner_iterations)
        end_us = time.perf_counter_ns() // 1000

        if not ok:
            raise RuntimeError("Benchmark failed with incorrect result")

        self._times.append(end_us - start_us)

    def _report(self):
        mean, sd, mn, q1, median, q3, mx = run_statistics(self._times)
        pct = (sd / mean * 100.0) if mean > 0 else 0.0
        r = _round_us
        print(
            "{name}: n={n} mean: {mean}us stdDev: {sd}us ({pct:.1f}%)"
            " min: {mn}us 1stQ: {q1}us median: {q2}us 3rdQ: {q3}us max: {mx}us".format(
                name=self._name, n=self._num_iterations,
                mean=r(mean), sd=r(sd), pct=pct,
                mn=r(mn), q1=r(q1), q2=r(median), q3=r(q3), mx=r(mx),
            )
        )


if __name__ == "__main__":
    # Re-import this file as the module "benchmark", the same one the
    # benchmark files import Benchmark from, so only one copy is used.
    import benchmark
    benchmark.main(sys.argv[1:])
