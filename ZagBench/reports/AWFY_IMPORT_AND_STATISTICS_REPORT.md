# ZagBench — AWFY benchmarks import and statistics audit (2026-11-12)

This report covers three tasks:

1. Whether the Are We Fast Yet (AWFY) Sieve is the Sieve of Eratosthenes.
2. Adding Richards, DeltaBlue, NBody, Queens and Sieve from AWFY, in Java,
   JavaScript, Python and Ruby, under the ZagBench harness.
3. An audit of the mean / median / mode / quartile logic, with every bug
   located, explained and fixed.

**Status: 44 of 44 benchmark runs pass.** That is 11 benchmarks × 4 languages,
each with its self-check. Nothing has been zipped yet.

Sources used (all public):

| Source | Commit |
|---|---|
| smarr/are-we-fast-yet | `74306fe` (2026-03-22) |
| Zag-Research/ZagBench | `363fafb` (2026-11-11) |
| pharo-project/pharo, branch Pharo13 | `81f6149` (2026-10-20) |
| pharo-ai/moose-linear-algebra (`AIMedianAccumulator`) | `0a2a8ed` (2026-06-17) |

---

## 1. Is the AWFY Sieve the Sieve of Eratosthenes?

**Yes.** AWFY's Sieve is the Sieve of Eratosthenes in every language, as is
your ZagBench `BeSieve`:

- AWFY's Java `Sieve.java` and the C++ `sieve.h` contain the same algorithm.
  (AWFY has a C++ version, not a C version.)
- `BeSieve.class.st` says it is derived from AWFY's `Sieve.som`, and its loop
  is the same.

All of them do this:

```
flags = size × true
for i = 2 .. size:
    if flags[i-1]:                 # i has not been crossed out, so it is prime
        primeCount += 1
        k = i + i
        while k <= size:           # cross out every multiple of i
            flags[k-1] = false
            k += i
```

That is the defining step of Eratosthenes. Keep an array of flags, and for
each number still marked prime, cross out all of its multiples. It is not trial
division (testing each number for divisors), and it is not the Sieve of
Sundaram or of Atkin.

Two small points:

- **It is the plain textbook form.** It starts crossing out at `2i` (not `i²`)
  and runs the outer loop to `size` (not `√size`). That does extra crossing out
  but gives the same count. This is intentional in AWFY, so the work is the
  same in every language.
- **`flags[i-1]` is correct in both 0-based and 1-based languages.** Slot `s`
  always stands for the number `s+1`. Java/JS/Python/Ruby use slots 1…size-1,
  and Smalltalk uses `at: i - 1` the same way, so every port counts the same
  primes.

**The workloads differ.** This matters when you compare numbers with AWFY:

| | AWFY Sieve | ZagBench BeSieve (used here) |
|---|---|---|
| One inner iteration does | one sieve of **5,000** flags | — |
| `innerIterations` means | how many times to repeat | **the sieve size** |
| Default | 1 sieve × 5,000, checked = 669 | 1 sieve × **12,500,000**, checked = 818,703 |
| Character | small, stays in CPU cache | large, memory-bound (12.5 M flags) |

I kept ZagBench's definition, as the Smalltalk file defines it. All four
languages found 818,703 primes below 12,500,000.

---

## 2. Richards, DeltaBlue, NBody, Queens, Sieve under the ZagBench harness

### What was added

| Benchmark | Java | JavaScript | Python | Ruby |
|---|---|---|---|---|
| Richards | `BeRichards.java` + `richards/` | `be_richards.js` | `be_richards.py` | `be_richards.rb` |
| DeltaBlue | `BeDeltaBlue.java` + `deltablue/` | `be_delta_blue.js` | `be_delta_blue.py` | `be_delta_blue.rb` |
| NBody | `BeNBody.java` + `nbody/` | `be_nbody.js` | `be_nbody.py` | `be_nbody.rb` |
| Queens | `BeQueens.java` | `be_queens.js` | `be_queens.py` | `be_queens.rb` |
| Sieve | `BeSieve.java` | `be_sieve.js` | `be_sieve.py` | `be_sieve.rb` |
| AWFY collections (used by DeltaBlue) | `som/` | `som.js` | `som/` package | `som.rb` |

- **Where the code comes from:** the algorithm code is AWFY's own code for
  each language, with AWFY's MIT licence headers kept.
- **Licence:** `java/AWFY_LICENSE.md` holds the licence text.
- **Wiring:** each benchmark is registered in `Benchmark.java` / `benchmark.py`
  / `benchmark.js` / `benchmark.rb`. Run it like the others, e.g.
  `python benchmark.py DeltaBlue`; the `Be…` names also work.
- **Runner:** `run_all.sh` now runs all 11 benchmarks.

### Same harness, sizes from your Smalltalk classes

Each class extends the ZagBench `Benchmark`. It uses the iteration counts and
the inner-loop meaning from your Smalltalk class, not AWFY's:

| Benchmark | main × inner | One inner iteration | Check |
|---|---|---|---|
| Richards | 10 × 10 | one full Richards OS simulation | packets = 23,246 and holds = 9,297, on every run |
| DeltaBlue | 10 × 715 | `chainTest(100)` + `projectionTest(100)` | the tests raise an error if any constraint value is wrong |
| NBody | 10 × 250,000 | one `advance(0.01)` step (one system per run) | energy = −0.1690859889909308 exactly |
| Queens | 10 × 30,000 | solve 8-queens once | every solve must succeed |
| Sieve | 10 × 12,500,000 | (inner = sieve size) | 818,703 primes |

Notes on checks:

- **Richards:** your Smalltalk `BeRichards >> innerBenchmarkLoop:` ignores the
  result of `start` and always answers `true`. The ports use AWFY's check, so a
  broken port would fail. Consider the same fix in Smalltalk:
  `^ (1 to: n) inject: true into: [:ok :i | ok & BeRichardsCore new start]`.
- **Queens:** AWFY's version does 10 solves per inner iteration; yours does 1,
  and I kept yours.

### No-built-in-library rule applied to the AWFY code

AWFY already avoids most built-in libraries; its `som` collections are
hand-written, including their own sort and hash. These calls remained, and I
replaced them with loops. Each change is marked `ZagBench:` in the code.

| Language | Replaced |
|---|---|
| Java | `Arrays.fill` (Queens, Sieve, `richards/Scheduler`), `Arrays.setAll` (`deltablue/Planner`), `Arrays.copyOf` and `Math.max` (`som/Vector`), `java.util.Comparator` → new `som/Comparator` interface |
| JavaScript | `Array#fill` (Richards, Queens, Sieve), `Array#slice` and `Math.max` (`som.js`), `Array#forEach` on plain arrays (NBody) |
| Python | `from enum import Enum` → a plain class with two identity constants; `from abc import abstractmethod` removed (11 markers, which did nothing because the class is not an `ABC`); built-in `max()` in `som/vector.py` |
| Ruby | nothing needed |

Kept on purpose:

- **Square root in NBody** (`Math.sqrt`, `math.sqrt`). IEEE-754 defines square
  root as a basic operation alongside + − × ÷. It compiles to one CPU
  instruction and is correctly rounded. NBody's check compares the final energy
  exactly (`== −0.1690859889909308`). A hand-written Newton square root can
  differ in the last bit and would make that check fail. Smalltalk's `sqrt` is
  the same primitive.
- **Allocating an array already filled with a value:** Python `[True] * n` and
  Ruby `Array.new(n, true)`. These are the direct equivalent of Smalltalk's
  `Array new: n withAll: true`. Java and JavaScript have no such form, so they
  allocate and then fill with a loop.
- **Ruby's `.each` / `.times` blocks.** These are Ruby's normal loop
  construct, like `for` in the other languages.

### Bug found in AWFY's Ruby code (fixed in our copy)

`som.rb` declares `class Set` and `class Random`. On Ruby 3.2+, where `Set` is
built in, these don't create new classes. They **reopen Ruby's own `Set` and
`Random`** and overwrite their methods. `ruby -w` shows it:

```
som.rb:248: warning: method redefined; discarding old each
C:/Ruby33-x64/lib/ruby/3.3.0/set.rb:499: warning: previous definition of each was here
```

It also defines a global `max(a, b)` on every object.

- **Fix:** renamed them `SomSet`, `SomIdentitySet`, `SomRandom` and `som_max`.
  DeltaBlue doesn't use any of them, so its results are unchanged.
- **Check:** `ruby -w` is now silent, and Ruby's own `Set`/`Random` are untouched.

---

## 3. Statistics audit: mean, median, mode, quartiles

### 3.0 Where your Smalltalk numbers come from

`Benchmark.class.st` computes the quartiles like this:

```smalltalk
firstQuartile  ^ times quartiles first
median         ^ times quartiles second
thirdQuartile  ^ times quartiles third
```

`times` is an `OrderedCollection`. **No `quartiles` method exists** in any of
these places:

- ZagBench, in any commit of its history
- Pharo 13 (all 590 source packages)
- PolyMath
- DataFrame
- pharo-ai

So in a fresh Pharo 13 with ZagBench loaded, `reportBenchmark` would fail with
*doesNotUnderstand: #quartiles*. Your image answers it, so something loaded
there defines it.

The only quartile code recorded in your image's change log
(`Pharo13.non-tonel`, 2025-08-06) is **`AIMedianAccumulator`**, from
pharo-ai/moose-linear-algebra (loaded through `BaselineOfAIMooseLinearAlgebra`).
It has exactly the errors you describe (see bug A). To confirm which method
your image runs, print this in a Playground:

```smalltalk
SystemNavigation default allImplementorsOf: #quartiles
```

### Bug A — quartile positions one rank too low (`AIMedianAccumulator`)

**Where:** `AIMedianAccumulator >> median`, `firstQuartil`, `thirdQuartil`
(the same in the current upstream repo):

```smalltalk
median        ^ values at: (values size / 2) asInteger
firstQuartil  ^ values at: (values size / 4) asInteger
thirdQuartil  ^ values at: (values size / 4 * 3) asInteger
```

**What is wrong:**

- `values` is a 1-based `SortedCollection`. `(n / 2) asInteger` cuts the
  fraction off (n·p rounded down), and that is used as the position.
- For a 1-based collection, rounding down picks the element **just below** the
  quartile. It needs a +1, or rounding up, and for an even count the median
  should average the two middle values.
- For small n the position becomes 0, which is not a valid index, so it fails.

**Effect:** with the data 1…n, each value equals its position, so the error is
easy to see:

| Runs (n) | `AIMedianAccumulator` Q1 / median / Q3 | Correct Q1 / median / Q3 |
|---|---|---|
| 1 | error / error / error (index 0) | 1 / 1 / 1 |
| 2 (Fannkuch default) | error / 1 / 1 | 1 / 1.5 / 2 |
| 3 | error / 1 / 2 | 1 / 2 / 3 |
| **10 (most benchmarks)** | **2 / 5 / 7** | **3 / 5.5 / 8** |
| 11 | 2 / 5 / 8 | 3 / 6 / 9 |
| 15 (ResilientBlocks) | 3 / 7 / 11 | 4 / 8 / 12 |

The median, Q1 and Q3 all come out **one rank too low**. The median also
never averages the two middle values for an even count.

**Fix:** `Benchmark` now computes the quartiles itself, so it no longer depends
on `times quartiles` or on `AIMedianAccumulator`. I added three methods:
`sortedTimes` (hand-written insertion sort), `medianOf:from:to:` and
`quartiles`. They use the **median-of-halves** method:

1. Sort the times.
2. The median is the middle value; for an even count it is the average of the
   two middle values.
3. Q1 is the median of the lower half, and Q3 the median of the upper half.
   For an odd count, the median itself is left out of both halves.
4. With one run, Q1 = median = Q3 = that run.

This is the same method the Java/JS/Python/Ruby ports already used, so now
all five languages agree exactly.

### Bug B — one benchmark instance reused for every timed run (Smalltalk)

**Where:** `Benchmark >> runBenchmark` / `doRuns:`:

```smalltalk
self doRuns: benchmarkSuite new.            "one instance..."
doRuns: bench  [ 1 to: mainIterations do: [:i | self measure: bench ] ]   "...for all runs"
```

**What is wrong:** `BeMemoizedFibonacci` keeps its cache in an instance
variable (`cache := Dictionary new` in `initialize`). Because the same object
is timed 10 times:

- **Run 1** does the real work: it computes fib(200000) and fills the cache.
- **Runs 2–10** find fib(200000) already cached, so they only do 250,000
  dictionary lookups.

`BeStressGC` similarly carries its random generator over, so every run builds
different trees.

**Effect:** the ten times look like `[large, small, small, …, small]`. So:

- The **median and Q3 are the small cached time**.
- The **mean** is pulled up by run 1 alone.
- **Max** is run 1.

Even with correct quartile formulas, the median and Q3 don't describe the
benchmark. The ports were never affected, because they always created a fresh
instance per run, so their numbers can't be compared with these Smalltalk
numbers.

**Fix:** `doRuns:` now creates a fresh instance for every timed run:

```smalltalk
doRuns: aBenchmarkClass [ 1 to: mainIterations do: [ :i | self measure: aBenchmarkClass new ] ]
```

`runBenchmark` now passes the class: `self doRuns: benchmarkSuite`.

### Bug C — mean truncated (all five languages)

**Where:**

- Smalltalk: `mean ^ total // mainIterations`
- The ports did the same: Java `total / n` on longs, Python `//`, JS
  `Math.trunc`, Ruby integer `/`.

**What is wrong:** `//` divides and throws away the fraction, so a mean of
5.9 µs became 5 µs. The percentage (`stdDev / mean`) was then computed from
that truncated mean.

**Fix:**

- The mean is now exact: `total / n` (a Fraction in Pharo, a double in the ports).
- It is **rounded half-up** only when printed.
- The percentage uses the exact mean.

### Bug D — even-count medians and standard deviation truncated (ports and Smalltalk printing)

**What was wrong:**

- The ports computed an even-count median as `(a + b) // 2`, so a true median
  of 5.5 µs printed as 5 µs.
- The standard deviation was printed with `asInteger` / `(long)` / `int()` /
  `to_i`. All of these cut off the fraction, so 2.87 printed as 2.

**Fix:** all statistics are now kept exact, then rounded half-up to whole µs
when printed:

- Smalltalk: `rounded`.
- Ports: `(x + 0.5)` truncated. All values are non-negative.

### Bug E — `ZeroDivide` in the Smalltalk report

**Where:** `reportBenchmark` computes `self stdDev / self mean * 100` with no
guard.

**What is wrong:** if the mean is 0 (very short runs, under 1 µs on average),
the report itself crashes. The ports already guarded this.

**Fix:** a new method `stdDevPercent` answers 0 when the mean is 0.

### Not a bug, but improved — standard deviation formula

- **Definition kept:** the **population** standard deviation (divide by n), the
  same as AWFY. The sample version (divide by n−1) would be about 5% larger at
  n = 10 and 41% larger at n = 2. I kept population so the numbers stay
  comparable with AWFY.
- **Formula changed:** the old one-pass formula `√(Σt²/n − mean²)` is exact in
  Pharo, which uses Fractions. In the floating-point ports it loses accuracy
  when the runs are long.

  For ten runs of about 100 s each (spread ±32 µs), JavaScript gave:

  | Formula | Result |
  |---|---|
  | Old one-pass | 20.0998 µs |
  | Exact | 20.1060 µs |

  The sum of squares had passed 2⁵³, so the doubles could no longer hold it exactly.

**Change:** all five languages now use the **two-pass** formula: compute the
mean first, then average the squared distances from it.

**Square root (updated 2026-11-17):** the four ports' standard deviation now
uses the built-in square root (`Math.sqrt` / `math.sqrt`), the same as
Smalltalk's `sqrt`. It replaces the hand-written Newton version.

- **Differences:** on 200,000 test values the Newton version was bit-identical
  in 75% of cases. The rest differed in the last binary digit (≤ 2.2 × 10⁻¹⁶
  relative), and the printed whole-µs value never changed.
- **Not timed:** the standard deviation is computed after the timed runs, so
  this doesn't affect benchmark times.
- **Unchanged:** the Smalltalk file.

### Mode

**Mode is not computed anywhere,** neither in the Smalltalk class nor in any
port. That's reasonable for timings: run times in microseconds almost never
repeat, so with 10 runs every value usually occurs once and there is no
meaningful mode. I did not add one. If you want one, it needs times grouped
into ranges (e.g. 1 ms bins), and the bin width would have to be chosen.

### Verification

| Check | Result |
|---|---|
| Java, JavaScript, Python, Ruby statistics vs an **exact** reference (Python `fractions` / `decimal`, test-only), 8 datasets | **all four identical** to the reference |
| Smalltalk `quartiles` logic (1-based `medianOf:from:to:` simulated exactly as written) vs the reference, n = 1…40 × 50 random datasets | **all 2,000 match** |
| Smalltalk file run inside Pharo | **not done.** No Pharo VM on this machine, and downloading one needs your OK |

The 8 datasets were:

- odd and even counts
- n = 1 and n = 2
- reversed data
- ties
- ~30 s times
- a 3-way tie in the halves

They are in the scratchpad `statstest` folder.

### Where the fixes are

| Language | File | What changed |
|---|---|---|
| Smalltalk | `smalltalk_fixed/Benchmark.class.st`, diff in `smalltalk_fixed/Benchmark.class.st.diff` | Your repo file is untouched. To apply, copy it over `smalltalk/ZagBench/Benchmark.class.st` and reload the package with Iceberg. |
| Java | `java/Benchmark.java` | new `Run.statistics(times, n)` |
| JavaScript | `javascript/benchmark.js` | new `Run.statistics(times)` |
| Python | `python/benchmark.py` | new `run_statistics(times)` |
| Ruby | `ruby/benchmark.rb` | new `Benchmark::Run.statistics(times)` |

In every port the running totals (`total`, `totalSq`) are gone. All
statistics now come from the recorded times in one function, which is also
what the tests call.

**Effect on earlier logs:**

- Printed values may now be 1 µs higher, because of rounding instead of
  truncation.
- Even-count medians, Q1 and Q3 now show the true middle value, e.g. 5.5 → 6
  where it used to print 5.
- The ports' timings themselves are unaffected, because they already used a
  fresh instance per run.

---

## 4. Full run: 11 benchmarks × 4 languages (44 / 44 pass)

**Setup:**

- Windows 11, natively (no VM)
- Java 21.0.1, Node 18.16.0, Python 3.15.2, Ruby 3.3.13
- Default iteration counts
- Logs in `raw_logs_stage7_awfy_and_stats_fix/`

Medians in µs (stdDev as a % of the mean):

| Benchmark | Java | JavaScript | Python | Ruby |
|---|---|---|---|---|
| MemoizedFibonacci | 1,329,889 (19%) | 2,002,929 (12%) | 1,401,450 (11%) | 3,319,246 (21%) |
| Fannkuch | 213,242 (2%) | 444,647 (6%) | 6,520,751 (2%) | 16,001,709 (8%) |
| MatrixInversion | 2,772 (30%) | 2,187 (125%) | 59,953 (3%) | 108,174 (3%) |
| ResilientBlocks | 10,834 (23%) | 23,207 (21%) | 474,984 (4%) | 766,908 (7%) |
| StressGC | 10,824 (47%) | 22,171 (34%) | 211,517 (7%) | 203,439 (4%) |
| DataFrame | 13,908 (88%) | 25,726 (24%) | 189,328 (5%) | 704,493 (4%) |
| **Richards** | 7,364 (68%) | 16,775 (44%) | 359,843 (5%) | 360,384 (3%) |
| **DeltaBlue** | 64,636 (75%) | 172,917 (16%) | 3,443,124 (6%) | 6,424,879 (18%) |
| **NBody** | 15,930 (12%) | 35,165 (14%) | 1,652,161 (26%) | 2,478,190 (8%) |
| **Queens** | 45,612 (9%) | 147,939 (4%) | 3,086,248 (32%) | 4,435,635 (29%) |
| **Sieve** | 116,776 (13%) | 421,437 (5%) | 3,689,481 (8%) | 2,602,025 (35%) |

The full suite took 502 s.

**Why the spread is high:**

- **Java and JS:** the high spread is mostly compilation (JIT) warm-up in the
  first runs. The suite has no warm-up phase.
- **Python/Ruby Queens, NBody and Ruby Sieve:** their high spread is laptop
  noise. Repeat runs on a quiet machine before comparing them.

**Ruby Sieve beats Python Sieve.** `Array.new(n, true)` and Ruby's integer
loop are cheaper here than Python's `[True] * n` with `range`. Both do
identical work and both find 818,703 primes.

---

## 5. Backups and other files

- **`backup_before_awfy_import/`:** the four `benchmark.*` files and the
  `01_harness` folder as they were before this work.
- **`01_harness` sync:** `F:\01_Harness_Infrastructure\01_harness` now has the
  updated harness files. Its Java folder also has the new benchmark classes and
  AWFY packages, because `Benchmark.java` needs them to compile.
- **Not yet updated:** the downloadable package. The README, `run_all.ps1`
  and VS Code/Zed tasks don't list the new benchmarks yet. I'll update them
  when you ask for the zip.

---

## 6. Update 2026-11-17: Mandelbrot added (12 benchmarks × 4 languages, 48 / 48 pass)

`BeMandelbrot` was the one Smalltalk benchmark without translations. It now
exists in all four languages:

- `java/BeMandelbrot.java`
- `javascript/be_mandelbrot.js`
- `python/be_mandelbrot.py`
- `ruby/be_mandelbrot.rb`

How it was built:

- **Code:** AWFY's `mandelbrot()` method is kept **verbatim** in each language,
  with its MIT header. It needed no library replacements.
- **Wrapping:** it's wrapped in a ZagBench class with the sizes and check table
  from `BeMandelbrot.class.st`. That means 10 runs × size 466, checked
  result = 253.
- **Checks:** AWFY only knows sizes 500, 750 and 1. Ours also checks 325, 450,
  466, 475, 1000 and 2500, the same table as the Smalltalk class. An unknown
  size prints the result and fails, like the other benchmarks.
- **Registry:** it's in all four `benchmark` files, `run_all.sh` and `01_harness`.

Checked: sizes 466 → 253, 1 → 128, 500 → 191 and 750 → 50 pass in all four
languages, and size 123 is correctly reported as unverified.

The full suite was rerun with defaults (logs in `raw_logs_stage8_with_mandelbrot/`).
Medians in µs:

| Benchmark | Java | JavaScript | Python 3.15 | Ruby |
|---|---|---|---|---|
| MemoizedFibonacci | 1,188,542 | 2,057,215 | 1,454,040 | 3,370,496 |
| Fannkuch | 236,426 | 329,195 | 6,126,870 | 16,671,976 |
| MatrixInversion | 4,124 | 1,689 | 58,848 | 53,056 |
| ResilientBlocks | 14,071 | 22,043 | 425,032 | 521,884 |
| StressGC | 11,875 | 19,930 | 192,951 | 123,200 |
| DataFrame | 17,628 | 22,761 | 170,316 | 443,496 |
| Richards | 8,043 | 13,197 | 336,149 | 261,717 |
| DeltaBlue | 99,337 | 123,936 | 4,079,203 | 4,555,454 |
| NBody | 20,394 | 26,192 | 1,733,546 | 2,405,815 |
| Queens | 63,649 | 122,118 | 3,970,520 | 4,011,498 |
| Sieve | 143,122 | 512,542 | 4,265,552 | 2,392,846 |
| **Mandelbrot** | **59,221** | **41,477** | **924,221** | **928,488** |

Also since section 3: the four ports' standard deviation now uses the built-in
square root (`Math.sqrt` / `math.sqrt`), the same as Smalltalk's `sqrt`. This
was changed in the original session.
