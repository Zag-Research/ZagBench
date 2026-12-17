#!/usr/bin/env ruby
# ZagBench – Benchmark base class, Run timer and command-line entry point
# (Ruby port of Benchmark.class.st; same layout as java/Benchmark.java).
#
# Usage: ruby benchmark.rb <BenchmarkName> [numIterations [innerIterations]] [--warmup=N]
#
# --warmup=N runs the benchmark N extra times first, untimed, so start-up effects
# are over before the timed runs (default 0).
#
# Example:
#   ruby benchmark.rb MemoizedFibonacci
#   ruby benchmark.rb Fannkuch 2 10
#   ruby benchmark.rb MatrixInversion 10 250
#   ruby benchmark.rb DataFrame 10 500
#
# Hand-rolled helpers: insertion sort, quartiles; the standard deviation uses
# the built-in square root, the same as Smalltalk's `sqrt` (Math.sqrt).
# Only Process.clock_gettime (no require) is used for timing.
# No require statements for computational libraries in benchmark logic.
# Run DataFrame from the directory containing mnist_test.csv.

# When run as a script, register this file as already loaded, so the
# benchmark files' `require_relative 'benchmark'` doesn't load it a second time.
$LOADED_FEATURES << File.expand_path(__FILE__) if __FILE__ == $PROGRAM_NAME

# ---------------------------------------------------------------------------
# Benchmark base class
# ---------------------------------------------------------------------------

class Benchmark
  # Override in subclasses for per-benchmark defaults
  def self.main_iterations
    10
  end
  def self.inner_iterations
    250_000
  end

  # Run the benchmark inner_iterations times; return true on success.
  def inner_benchmark_loop(inner_iterations)
    raise NotImplementedError, "#{self.class}#inner_benchmark_loop not implemented"
  end

  # -------------------------------------------------------------------------
  # Command-line entry point
  # -------------------------------------------------------------------------

  def self.main(args)
    # Optional flag --warmup=N (anywhere); everything else is positional.
    warmup = 0
    pos = []
    args.each do |a|
      if a.start_with?('--warmup=')
        warmup = parse_whole(a['--warmup='.length..-1], '--warmup', 0)
      else
        pos << a
      end
    end
    if pos.length < 1
      print_usage
      exit 1
    end

    run = Run.new(pos[0])
    run.set_num_iterations(parse_positive(pos[1], 'num-iterations'))   if pos[1]
    run.set_inner_iterations(parse_positive(pos[2], 'inner-iter'))     if pos[2]
    run.set_warmup_iterations(warmup)

    run.run_benchmark
    run.print_total
  end

  # Parse a whole number >= 1, or print usage and exit 1.
  def self.parse_positive(s, what)
    parse_whole(s, what, 1)
  end

  # Parse a whole number >= min, or print usage and exit 1.
  def self.parse_whole(s, what, min)
    unless s.match?(/\A\d+\z/) && s.to_i >= min
      puts "Error: #{what} must be a whole number >= #{min}, got '#{s}'"
      print_usage
      exit 1
    end
    s.to_i
  end

  # Factory: look up a benchmark class by name. The subclass files are loaded
  # here, on first use, because each of them requires this file.
  def self.create_benchmark_class(name)
    entry = REGISTRY[name.downcase]
    raise "Unknown benchmark: #{name}" unless entry

    file_name, class_name = entry
    require_relative file_name
    Object.const_get(class_name)
  end

  def self.print_usage
    puts "Usage: ruby benchmark.rb <benchmark> [num-iterations [inner-iter]] [--warmup=N]"
    puts
    puts "  benchmark  BeMemoizedFibonacci | BeFannkuch | BeMatrixInversion |"
    puts "             BeResilientBlocks   | BeStressGC | BeDataFrame       |"
    puts "             BeRichards | BeDeltaBlue | BeNBody | BeQueens | BeSieve | BeMandelbrot"
  end

  # -------------------------------------------------------------------------
  # Benchmark name → [file, class] registry
  # -------------------------------------------------------------------------

  REGISTRY = {
    'memoizedfibonacci'   => ['be_memoized_fibonacci',  'BeMemoizedFibonacci'],
    'bememoizedfibonacci' => ['be_memoized_fibonacci',  'BeMemoizedFibonacci'],
    'fannkuch'            => ['be_fannkuch',             'BeFannkuch'],
    'befannkuch'          => ['be_fannkuch',             'BeFannkuch'],
    'matrixinversion'     => ['be_matrix_inversion',     'BeMatrixInversion'],
    'bematrixinversion'   => ['be_matrix_inversion',     'BeMatrixInversion'],
    'resilientblocks'     => ['be_resilient_blocks',     'BeResilientBlocks'],
    'beresilientblocks'   => ['be_resilient_blocks',     'BeResilientBlocks'],
    'stressgc'            => ['be_stress_gc',            'BeStressGC'],
    'bestressgc'          => ['be_stress_gc',            'BeStressGC'],
    'dataframe'           => ['be_data_frame',           'BeDataFrame'],
    'bedataframe'         => ['be_data_frame',           'BeDataFrame'],
    'richards'            => ['be_richards',             'BeRichards'],
    'berichards'          => ['be_richards',             'BeRichards'],
    'deltablue'           => ['be_delta_blue',           'BeDeltaBlue'],
    'bedeltablue'         => ['be_delta_blue',           'BeDeltaBlue'],
    'nbody'               => ['be_nbody',                'BeNBody'],
    'benbody'             => ['be_nbody',                'BeNBody'],
    'queens'              => ['be_queens',               'BeQueens'],
    'bequeens'            => ['be_queens',               'BeQueens'],
    'sieve'               => ['be_sieve',                'BeSieve'],
    'besieve'             => ['be_sieve',                'BeSieve'],
    'mandelbrot'          => ['be_mandelbrot',           'BeMandelbrot'],
    'bemandelbrot'        => ['be_mandelbrot',           'BeMandelbrot'],
  }.freeze

  # -------------------------------------------------------------------------
  # Run / harness class
  # -------------------------------------------------------------------------

  class Run
    def initialize(name)
      @name             = name
      @num_iterations   = nil
      @inner_iterations = nil
      @warmup_iterations = 0 # untimed runs before the timed ones
      @times            = []
    end

    def set_num_iterations(n)
      @num_iterations   = n
    end
    def set_inner_iterations(n)
      @inner_iterations = n
    end
    def set_warmup_iterations(n)
      @warmup_iterations = n
    end

    def run_benchmark
      puts "Starting #{@name} benchmark ..."
      $stdout.flush

      bench_class = Benchmark.create_benchmark_class(@name)
      ni = @num_iterations   || bench_class.main_iterations
      ii = @inner_iterations || bench_class.inner_iterations
      @num_iterations = ni

      if @warmup_iterations > 0
        puts "Warming up: #{@warmup_iterations} untimed run(s) ..."
        $stdout.flush
        @warmup_iterations.times do
          unless bench_class.new.inner_benchmark_loop(ii)
            raise "Benchmark failed with incorrect result (warm-up)"
          end
        end
      end

      ni.times do
        bench = bench_class.new # fresh instance per run
        _measure(bench, ii)
      end
    end

    def print_total
      _report
    end

    # -- Statistics (class methods, so they can be tested on their own) ------

    # Statistics of the run times, all in µs: [mean, std_dev, min, Q1, median, Q3, max].
    #  - mean is exact (not truncated).
    #  - std_dev is the population standard deviation (divide by n, as in
    #    Are We Fast Yet), computed in two passes for accuracy.
    #  - Quartiles use the median-of-halves method: split the sorted times at the
    #    median; with an odd count the median is left out of both halves. With one
    #    run, Q1 = median = Q3 = that run.
    def self.statistics(times)
      n = times.length
      return [0, 0, 0, 0, 0, 0, 0] if n == 0

      s = Array.new(n)
      n.times { |i| s[i] = times[i] }
      insertion_sort(s)

      total = 0
      n.times { |i| total += s[i] }
      mean = total.to_f / n

      sum_sq = 0.0
      n.times do |i|
        d = s[i] - mean
        sum_sq += d * d
      end
      sd = Math.sqrt(sum_sq / n) # built-in square root, the same as Smalltalk's `sqrt`

      median = median_of(s, 0, n)
      half   = n / 2
      q1 = n < 2 ? median : median_of(s, 0, half)
      q3 = n < 2 ? median : median_of(s, n - half, n)
      [mean, sd, s[0], q1, median, q3, s[n - 1]]
    end

    def self.insertion_sort(arr)
      n = arr.length
      (1...n).each do |i|
        key = arr[i]
        j   = i - 1
        while j >= 0 && arr[j] > key
          arr[j + 1] = arr[j]
          j -= 1
        end
        arr[j + 1] = key
      end
    end

    # Exact median of sorted[from, to); an even count gives the average of the middle two.
    def self.median_of(sorted, from, to)
      len = to - from
      return 0 if len <= 0
      mid = from + len / 2
      if len.odd?
        sorted[mid]
      else
        (sorted[mid - 1] + sorted[mid]) / 2.0
      end
    end

    # Round half up to a whole µs, for printing (values are never negative).
    def self.round_us(x)
      (x + 0.5).to_i
    end

    private_class_method :insertion_sort, :median_of

    private

    # -- Timing and report ----------------------------------------------------

    def _measure(bench, ii)
      start_us = (Process.clock_gettime(Process::CLOCK_MONOTONIC) * 1_000_000).to_i
      ok       = bench.inner_benchmark_loop(ii)
      end_us   = (Process.clock_gettime(Process::CLOCK_MONOTONIC) * 1_000_000).to_i

      raise "Benchmark failed with incorrect result" unless ok

      @times << end_us - start_us
    end

    def _report
      mean, sd, mn, q1, median, q3, mx = Run.statistics(@times)
      pct = mean > 0 ? (sd / mean * 100.0) : 0.0
      r   = ->(x) { Run.round_us(x) }

      printf(
        "%s: n=%d mean: %dus stdDev: %dus (%.1f%%) min: %dus 1stQ: %dus median: %dus 3rdQ: %dus max: %dus
",
        @name, @num_iterations, r.(mean), r.(sd), pct, r.(mn), r.(q1), r.(median), r.(q3), r.(mx)
      )
    end
  end
end

Benchmark.main(ARGV) if __FILE__ == $PROGRAM_NAME
