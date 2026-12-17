#!/usr/bin/env node
// ZagBench – Benchmark base class, Run timer and command-line entry point
// (JavaScript port of Benchmark.class.st; same layout as java/Benchmark.java).
//
// Usage: node benchmark.js <BenchmarkName> [numIterations [innerIterations]] [--warmup=N]
//
// --warmup=N runs the benchmark N extra times first, untimed, so JIT compilation
// and other start-up effects are over before the timed runs (default 0).
//
// Example:
//   node benchmark.js MemoizedFibonacci
//   node benchmark.js Fannkuch 2 10
//   node benchmark.js MatrixInversion 10 250
//   node benchmark.js DataFrame 10 500
//
// Hand-rolled helpers: insertion sort, quartiles; the standard deviation uses
// the built-in square root, the same as Smalltalk's `sqrt` (Math.sqrt).
// Timing uses process.hrtime.bigint() (Node built-in, no require needed).
// Run DataFrame from the directory containing mnist_test.csv.
'use strict';

// ---------------------------------------------------------------------------
// Benchmark base class
// ---------------------------------------------------------------------------

class Benchmark {
  static get mainIterations()  { return 10; }
  static get innerIterations() { return 250000; }

  innerBenchmarkLoop(innerIterations) {
    throw new Error('Subclass must implement innerBenchmarkLoop');
  }

  // -------------------------------------------------------------------------
  // Command-line entry point
  // -------------------------------------------------------------------------

  static main(args) {
    // Optional flag --warmup=N (anywhere); everything else is positional.
    let warmup = 0;
    const pos = [];
    for (const a of args) {
      if (a.startsWith('--warmup=')) warmup = Benchmark.parseWhole(a.substring(9), '--warmup', 0);
      else pos.push(a);
    }
    if (pos.length < 1) {
      Benchmark.printUsage();
      process.exit(1);
    }

    const run = new Run(pos[0]);
    if (pos.length > 1) run.setNumIterations(Benchmark.parsePositive(pos[1], 'num-iterations'));
    if (pos.length > 2) run.setInnerIterations(Benchmark.parsePositive(pos[2], 'inner-iter'));
    run.setWarmupIterations(warmup);

    run.runBenchmark();
    run.printTotal();
  }

  // Parse a whole number >= 1, or print usage and exit 1.
  static parsePositive(s, what) {
    return Benchmark.parseWhole(s, what, 1);
  }

  // Parse a whole number >= min, or print usage and exit 1.
  static parseWhole(s, what, min) {
    if (!/^\d+$/.test(s) || parseInt(s, 10) < min) {
      process.stdout.write(`Error: ${what} must be a whole number >= ${min}, got '${s}'\n`);
      Benchmark.printUsage();
      process.exit(1);
    }
    return parseInt(s, 10);
  }

  // Factory: look up a benchmark class by name. The subclass files are loaded
  // here, on first use, because each of them requires this file.
  static createBenchmarkClass(name) {
    const entry = REGISTRY[name.toLowerCase()];
    if (!entry) throw new Error(`Unknown benchmark: ${name}`);
    const [filePath, className] = entry;
    return require(filePath)[className];
  }

  static printUsage() {
    process.stdout.write('Usage: node benchmark.js <benchmark> [num-iterations [inner-iter]] [--warmup=N]\n');
    process.stdout.write('\n');
    process.stdout.write('  benchmark  BeMemoizedFibonacci | BeFannkuch | BeMatrixInversion |\n');
    process.stdout.write('             BeResilientBlocks   | BeStressGC | BeDataFrame       |\n');
    process.stdout.write('             BeRichards | BeDeltaBlue | BeNBody | BeQueens | BeSieve | BeMandelbrot\n');
  }
}

// ---------------------------------------------------------------------------
// Benchmark name → [file, class] registry
// ---------------------------------------------------------------------------

const REGISTRY = {
  'memoizedfibonacci':   ['./be_memoized_fibonacci',  'BeMemoizedFibonacci'],
  'bememoizedfibonacci': ['./be_memoized_fibonacci',  'BeMemoizedFibonacci'],
  'fannkuch':            ['./be_fannkuch',              'BeFannkuch'],
  'befannkuch':          ['./be_fannkuch',              'BeFannkuch'],
  'matrixinversion':     ['./be_matrix_inversion',      'BeMatrixInversion'],
  'bematrixinversion':   ['./be_matrix_inversion',      'BeMatrixInversion'],
  'resilientblocks':     ['./be_resilient_blocks',      'BeResilientBlocks'],
  'beresilientblocks':   ['./be_resilient_blocks',      'BeResilientBlocks'],
  'stressgc':            ['./be_stress_gc',              'BeStressGC'],
  'bestressgc':          ['./be_stress_gc',              'BeStressGC'],
  'dataframe':           ['./be_data_frame',             'BeDataFrame'],
  'bedataframe':         ['./be_data_frame',             'BeDataFrame'],
  'richards':            ['./be_richards',               'BeRichards'],
  'berichards':          ['./be_richards',               'BeRichards'],
  'deltablue':           ['./be_delta_blue',             'BeDeltaBlue'],
  'bedeltablue':         ['./be_delta_blue',             'BeDeltaBlue'],
  'nbody':               ['./be_nbody',                  'BeNBody'],
  'benbody':             ['./be_nbody',                  'BeNBody'],
  'queens':              ['./be_queens',                 'BeQueens'],
  'bequeens':            ['./be_queens',                 'BeQueens'],
  'sieve':               ['./be_sieve',                  'BeSieve'],
  'besieve':             ['./be_sieve',                  'BeSieve'],
  'mandelbrot':          ['./be_mandelbrot',             'BeMandelbrot'],
  'bemandelbrot':        ['./be_mandelbrot',             'BeMandelbrot'],
};

// ---------------------------------------------------------------------------
// Hand-rolled statistics helpers
// ---------------------------------------------------------------------------

function _insertionSort(arr) {
  const n = arr.length;
  for (let i = 1; i < n; i++) {
    const key = arr[i];
    let j = i - 1;
    while (j >= 0 && arr[j] > key) {
      arr[j + 1] = arr[j];
      j--;
    }
    arr[j + 1] = key;
  }
}

// Exact median of sorted[from, to); an even count gives the average of the middle two.
function _medianOf(sorted, from, to) {
  const len = to - from;
  if (len <= 0) return 0;
  const mid = from + Math.trunc(len / 2);
  if (len % 2 === 1) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2;
}

// Statistics of the run times, all in µs: [mean, stdDev, min, Q1, median, Q3, max].
//  - mean is exact (not truncated).
//  - stdDev is the population standard deviation (divide by n, as in
//    Are We Fast Yet), computed in two passes for accuracy.
//  - Quartiles use the median-of-halves method: split the sorted times at the
//    median; with an odd count the median is left out of both halves. With one
//    run, Q1 = median = Q3 = that run.
function statistics(times) {
  const n = times.length;
  if (n === 0) return [0, 0, 0, 0, 0, 0, 0];
  const s = new Array(n);
  for (let i = 0; i < n; i++) s[i] = times[i];
  _insertionSort(s);

  let total = 0;
  for (let i = 0; i < n; i++) total += s[i];
  const mean = total / n;

  let sumSq = 0;
  for (let i = 0; i < n; i++) {
    const d = s[i] - mean;
    sumSq += d * d;
  }
  const sd = Math.sqrt(sumSq / n); // built-in square root, the same as Smalltalk's `sqrt`

  const median = _medianOf(s, 0, n);
  const half = Math.trunc(n / 2);
  const q1 = (n < 2) ? median : _medianOf(s, 0, half);
  const q3 = (n < 2) ? median : _medianOf(s, n - half, n);
  return [mean, sd, s[0], q1, median, q3, s[n - 1]];
}

// Round half up to a whole µs, for printing (values are never negative).
function _roundUs(x) {
  return Math.trunc(x + 0.5);
}

// ---------------------------------------------------------------------------
// Run / harness class
// ---------------------------------------------------------------------------

class Run {
  constructor(name) {
    this._name             = name;
    this._numIterations    = null;
    this._innerIterations  = null;
    this._warmupIterations = 0;     // untimed runs before the timed ones
    this._times            = [];
  }

  setNumIterations(n)   { this._numIterations   = n; }
  setInnerIterations(n) { this._innerIterations = n; }
  setWarmupIterations(n) { this._warmupIterations = n; }

  runBenchmark() {
    process.stdout.write(`Starting ${this._name} benchmark ...\n`);

    const BenchClass = Benchmark.createBenchmarkClass(this._name);

    const ni = this._numIterations   !== null ? this._numIterations   : BenchClass.mainIterations;
    const ii = this._innerIterations !== null ? this._innerIterations : BenchClass.innerIterations;
    this._numIterations = ni;

    if (this._warmupIterations > 0) {
      process.stdout.write(`Warming up: ${this._warmupIterations} untimed run(s) ...\n`);
      for (let i = 0; i < this._warmupIterations; i++) {
        if (!new BenchClass().innerBenchmarkLoop(ii)) {
          throw new Error('Benchmark failed with incorrect result (warm-up)');
        }
      }
    }

    for (let i = 0; i < ni; i++) {
      const bench = new BenchClass(); // fresh instance per run
      this._measure(bench, ii);
    }
  }

  printTotal() {
    this._report();
  }

  // -------------------------------------------------------------------------

  _measure(bench, ii) {
    const startNs = process.hrtime.bigint();
    const ok      = bench.innerBenchmarkLoop(ii);
    const endNs   = process.hrtime.bigint();

    if (!ok) throw new Error('Benchmark failed with incorrect result');

    this._times.push(Number((endNs - startNs) / 1000n));
  }

  _report() {
    const [mean, sd, mn, q1, median, q3, mx] = statistics(this._times);
    const pct = mean > 0 ? (sd / mean * 100.0) : 0.0;
    const r   = _roundUs;

    process.stdout.write(
      `${this._name}: n=${this._numIterations} mean: ${r(mean)}us stdDev: ${r(sd)}us ` +
      `(${pct.toFixed(1)}%) min: ${r(mn)}us 1stQ: ${r(q1)}us median: ${r(median)}us ` +
      `3rdQ: ${r(q3)}us max: ${r(mx)}us\n`
    );
  }
}

Run.statistics = statistics;
Benchmark.Run = Run;

module.exports = { Benchmark, Run };

if (require.main === module) Benchmark.main(process.argv.slice(2));
