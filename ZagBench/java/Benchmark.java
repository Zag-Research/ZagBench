/**
 * ZagBench – Benchmark base class, Run timer and command-line entry point
 * (Java port of Benchmark.class.st).
 *
 * Usage:
 *   java Benchmark <BenchmarkName> [numIterations [innerIterations]] [--warmup=N]
 *
 * --warmup=N runs the benchmark N extra times first, untimed, so JIT compilation
 * and other start-up effects are over before the timed runs (default 0).
 *
 * Example:
 *   java Benchmark MemoizedFibonacci
 *   java Benchmark Fannkuch 2 10
 *   java Benchmark MatrixInversion 10 250
 *   java Benchmark DataFrame 10 500
 *
 * Compile all .java files first:
 *   javac *.java
 * Run DataFrame from the directory containing mnist_test.csv.
 *
 * No java.util.* imports in benchmark logic; subclasses hand-roll all algorithms.
 * Run's helpers are hand-rolled too (insertion sort, quartiles); the standard
 * deviation uses the built-in square root, the same as Smalltalk's `sqrt`.
 */
public abstract class Benchmark {

    /** Default outer (timed) iteration count – override in subclass. */
    public int mainIterations()  { return 10; }

    /** Default inner loop count per timed run – override in subclass. */
    public int innerIterations() { return 250000; }

    /**
     * Run the benchmark for {@code innerIterations} and return {@code true}
     * iff the result is correct.
     */
    public abstract boolean innerBenchmarkLoop(int innerIterations);

    // =======================================================================
    // Command-line entry point
    // =======================================================================

    public static void main(String[] args) {
        // Optional flag --warmup=N (anywhere); everything else is positional.
        int warmup = 0;
        String[] pos = new String[args.length];
        int np = 0;
        for (String a : args) {
            if (a.startsWith("--warmup=")) warmup = parseWhole(a.substring(9), "--warmup", 0);
            else pos[np++] = a;
        }
        if (np < 1) {
            printUsage();
            System.exit(1);
        }

        Run run = new Run(pos[0]);
        if (np > 1) run.setNumIterations(parsePositive(pos[1], "num-iterations"));
        if (np > 2) run.setInnerIterations(parsePositive(pos[2], "inner-iter"));
        run.setWarmupIterations(warmup);

        run.runBenchmark();
        run.printTotal();
    }

    /** Parse a whole number >= 1, or print usage and exit 1. */
    private static int parsePositive(String s, String what) {
        return parseWhole(s, what, 1);
    }

    /** Parse a whole number >= min, or print usage and exit 1. */
    private static int parseWhole(String s, String what, int min) {
        int n = -1;
        try {
            n = Integer.parseInt(s);
        } catch (NumberFormatException e) {
            n = -1;
        }
        if (n < min || !s.matches("\\d+")) {
            System.out.println("Error: " + what + " must be a whole number >= " + min + ", got '" + s + "'");
            printUsage();
            System.exit(1);
        }
        return n;
    }

    /** Factory: create a fresh benchmark instance by name (no reflection). */
    public static Benchmark createBenchmark(String name) {
        switch (name.toLowerCase()) {
            case "memoizedfibonacci":
            case "bememoizedfibonacci":   return new BeMemoizedFibonacci();
            case "fannkuch":
            case "befannkuch":            return new BeFannkuch();
            case "matrixinversion":
            case "bematrixinversion":     return new BeMatrixInversion();
            case "resilientblocks":
            case "beresilientblocks":     return new BeResilientBlocks();
            case "stressgc":
            case "bestressgc":            return new BeStressGC();
            case "dataframe":
            case "bedataframe":           return new BeDataFrame();
            case "richards":
            case "berichards":            return new BeRichards();
            case "deltablue":
            case "bedeltablue":           return new BeDeltaBlue();
            case "nbody":
            case "benbody":               return new BeNBody();
            case "queens":
            case "bequeens":              return new BeQueens();
            case "sieve":
            case "besieve":               return new BeSieve();
            case "mandelbrot":
            case "bemandelbrot":          return new BeMandelbrot();
            default:
                throw new RuntimeException("Unknown benchmark: " + name);
        }
    }

    private static void printUsage() {
        System.out.println("Usage: java Benchmark <benchmark> [num-iterations [inner-iter]] [--warmup=N]");
        System.out.println();
        System.out.println("  benchmark  BeMemoizedFibonacci | BeFannkuch | BeMatrixInversion |");
        System.out.println("             BeResilientBlocks   | BeStressGC | BeDataFrame       |");
        System.out.println("             BeRichards | BeDeltaBlue | BeNBody | BeQueens | BeSieve | BeMandelbrot");
    }

    // =======================================================================
    // Run / harness class (timing logic of Benchmark.class.st)
    // =======================================================================

    public static class Run {

        private final String name;
        private int    numIterations;   // -1 = use benchmark default
        private int    innerIterations; // -1 = use benchmark default
        private int    warmupIterations; // untimed runs before the timed ones (default 0)
        private long[] times;
        private int    timeCount;

        public Run(String name) {
            this.name            = name;
            this.numIterations   = -1;
            this.innerIterations = -1;
        }

        public void setNumIterations(int n)   { this.numIterations   = n; }
        public void setInnerIterations(int n) { this.innerIterations = n; }
        public void setWarmupIterations(int n) { this.warmupIterations = n; }

        // -----------------------------------------------------------------------
        // Public API
        // -----------------------------------------------------------------------

        public void runBenchmark() {
            System.out.println("Starting " + name + " benchmark ...");
            System.out.flush();

            Benchmark bench = createBenchmark(name);

            int ni = (numIterations   >= 0) ? numIterations   : bench.mainIterations();
            int ii = (innerIterations >= 0) ? innerIterations : bench.innerIterations();
            numIterations = ni;

            if (warmupIterations > 0) {
                System.out.println("Warming up: " + warmupIterations + " untimed run(s) ...");
                System.out.flush();
                for (int i = 0; i < warmupIterations; i++) {
                    if (!createBenchmark(name).innerBenchmarkLoop(ii)) {
                        throw new RuntimeException("Benchmark failed with incorrect result (warm-up)");
                    }
                }
            }

            times     = new long[ni];
            timeCount = 0;

            for (int i = 0; i < ni; i++) {
                bench = createBenchmark(name); // fresh instance per run
                measure(bench, ii);
            }
        }

        public void printTotal() {
            report();
        }

        // -----------------------------------------------------------------------
        // Private timing & stats
        // -----------------------------------------------------------------------

        private void measure(Benchmark bench, int ii) {
            long startUs = System.nanoTime() / 1000L;
            boolean ok   = bench.innerBenchmarkLoop(ii);
            long endUs   = System.nanoTime() / 1000L;

            if (!ok) throw new RuntimeException("Benchmark failed with incorrect result");

            times[timeCount++] = endUs - startUs;
        }

        // -----------------------------------------------------------------------
        // Statistics: insertion sort, median-of-halves quartiles
        // -----------------------------------------------------------------------

        private static void insertionSort(long[] arr, int n) {
            for (int i = 1; i < n; i++) {
                long key = arr[i];
                int  j   = i - 1;
                while (j >= 0 && arr[j] > key) {
                    arr[j + 1] = arr[j];
                    j--;
                }
                arr[j + 1] = key;
            }
        }

        /** Exact median of sorted[from, to); an even count gives the average of the middle two. */
        private static double medianOf(long[] sorted, int from, int to) {
            int len = to - from;
            if (len <= 0) return 0.0;
            int mid = from + len / 2;
            if (len % 2 == 1) return sorted[mid];
            return (sorted[mid - 1] + sorted[mid]) / 2.0;
        }

        /**
         * Statistics of the run times, all in µs:
         * {mean, stdDev, min, Q1, median, Q3, max}.
         *
         * - mean is exact (not truncated).
         * - stdDev is the population standard deviation (divide by n, as in
         *   Are We Fast Yet), computed in two passes for accuracy.
         * - Quartiles use the median-of-halves method: split the sorted times
         *   at the median; with an odd count the median is left out of both
         *   halves. With one run, Q1 = median = Q3 = that run.
         */
        public static double[] statistics(long[] times, int n) {
            if (n == 0) return new double[7];
            long[] s = new long[n];
            for (int i = 0; i < n; i++) s[i] = times[i];
            insertionSort(s, n);

            long total = 0L;
            for (int i = 0; i < n; i++) total += s[i];
            double mean = (double) total / n;

            double sumSq = 0.0;
            for (int i = 0; i < n; i++) {
                double d = s[i] - mean;
                sumSq += d * d;
            }
            double sd = Math.sqrt(sumSq / n); // built-in square root, the same as Smalltalk's `sqrt`

            double median = medianOf(s, 0, n);
            int half = n / 2;
            double q1 = (n < 2) ? median : medianOf(s, 0, half);
            double q3 = (n < 2) ? median : medianOf(s, n - half, n);
            return new double[]{mean, sd, s[0], q1, median, q3, s[n - 1]};
        }

        /** Round half up to a whole µs, for printing (values are never negative). */
        private static long roundUs(double x) {
            return (long) (x + 0.5);
        }

        private void report() {
            double[] st  = statistics(times, timeCount);
            double   pct = (st[0] > 0.0) ? (st[1] / st[0] * 100.0) : 0.0;
            System.out.printf(
                "%s:XX n=%d mean: %dus stdDev: %dus (%.1f%%) min: %dus 1stQ: %dus median: %dus 3rdQ: %dus max: %dus",
                name, numIterations, roundUs(st[0]), roundUs(st[1]), pct,
                roundUs(st[2]), roundUs(st[3]), roundUs(st[4]), roundUs(st[5]), roundUs(st[6])
            );
            for (int i = 0; i < numIterations; ++i)
                System.out.printf("%dus ",times[i]);
            System.out.printf("%n");
        }
    }
}
