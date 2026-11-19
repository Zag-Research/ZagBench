# ZagBench cross-language run — 2026-11-02

> **Update 2026-11-03:** rerun with Python 3.15.2, plus a bug list. See `RERUN_REPORT_python315.md`.

## 1. Environment

| Item | Value |
|---|---|
| Machine | Intel i7-1165G7 @ 2.80 GHz, 4 cores / 8 threads, 11.7 GB RAM |
| OS | Windows 11 Home 10.0.26300, **native (no VM)** |
| Java | Oracle JDK 21.0.1 (HotSpot, default flags) |
| Python | CPython 3.10.11 (`python`) |
| Node.js | v18.16.0 |
| Ruby | 3.3.13 x64-mingw-ucrt (no YJIT) |
| Data | `F:\mnist_test.csv` (10,001 lines, 18.3 MB), copied next to each harness |

**Why there's no VM:** no hypervisor tooling is installed (no WSL, Docker, VirtualBox, Hyper-V, Multipass or Vagrant), and `HypervisorPresent = False`. All four languages ran natively on the same hardware, one benchmark at a time, so the results are comparable with each other. They are not identical to your original bench environment.

**Memory:** the first run (stage 1) had only 0.9 GB of RAM free, and committed memory (19.2 GB) was larger than physical RAM, so Windows was paging to disk. You then closed background apps, and the final run (stage 3) had 3.6 GB free with 12.1 GB committed.

Every benchmark ran with its **default** iteration counts (`harness <Name>` with no arguments). Each language's harness creates a fresh benchmark instance per timed iteration and has no warm-up.

## 2. Rule: no built-in libraries

The final code follows these rules, which you chose:

| Area | Rule |
|---|---|
| Big integers | Java uses the hand-rolled `BeLargeInteger` (int[] base 2^32, schoolbook add), with no `java.math.BigInteger`. Python `int`, Ruby `Integer` and JS `BigInt` stay, because they are part of each language, not a library (like Pharo's LargeInteger). |
| Dictionaries | All four use the same hand-rolled `BeIntMap`: open addressing, linear probing, Fibonacci hashing, power-of-two capacity, grows at 50% load. No `dict`, `Map`, `Hash` or `java.util`. |
| Helper methods | Search, remove, copy, reverse, abs, min/max and sum are plain loops in every language. This removes `System.arraycopy`, `list.remove`, `reversed`, `extend`, slice copies, `enumerate`, `indexOf`, `splice`, `Array.from`, `fill`, `map`, `Math.abs/min/max`, `Array#index`, `delete_at`, `reverse_each`, `dup`, `minmax`, `sum` and `chomp`. |
| Kept (unavoidable) | Array/string allocation, `push`/`append`/`pop`, substring/slice to cut a CSV token, `Math.trunc` (JS's only integer division, the equivalent of Java's `(int)` cast or Python's `//`), and output formatting (`printf`, `format`, `toFixed`). |
| Infrastructure | File reading (`java.io.BufferedReader`, Python `open().readline()`, Node `fs.openSync/readSync` with a hand-rolled 8 KB line reader, Ruby `File#gets`) and timers (`System.nanoTime`, `time.perf_counter_ns`, `process.hrtime.bigint`, `Process.clock_gettime`). The harness's benchmark-name lookup table is also kept; it runs once and is never timed. |

## 3. What works / what doesn't

### Original code (stage 1)

| Benchmark | Java | Python | JavaScript | Ruby |
|---|---|---|---|---|
| MemoizedFibonacci | ✅ | ✅ | ✅ | ✅ |
| Fannkuch | ❌ **fails verification** | ✅ | ✅ | ✅ |
| MatrixInversion | ✅ | ✅ | ✅ | ✅ |
| ResilientBlocks | ✅ | ✅ | ✅ | ✅ |
| StressGC | ✅ | ✅ | ✅ | ✅ |
| DataFrame | ✅ | ✅ | ✅ | ✅ |

- **Java Fannkuch** generated permutations in lexicographic order. The checksum adds and subtracts flip counts in alternating order, so its value depends on the exact permutation order, and the expected table comes from the Benchmark Game rotation order. Java got the right `maxFlips` but the wrong checksum (n=10: −292742 instead of 73196). **Fixed.**
- **`F:\01_Harness_Infrastructure\01_harness\javascript\harness.js`** used ES-module `import` while `run.js` is CommonJS, so it crashed on start. **Fixed** (it now uses `require`).

### Final code (stage 3): 24 / 24 pass ✅

### Cross-language equivalence (final code)
The probes in `probes/` run the same computation in each language and print the result:

```
            MatrixInversion          MemoizedFibonacci            DataFrame (500 rows)                StressGC (10,000 iters)
java        invSum=1.0904031553063864  fib(200000) mod 1e9+7=216653165  cols=785 rows=500 cellSum=12056910  chop=9901 tree=34 rand=208433784
python      invSum=1.0904031553063864  fib(200000) mod 1e9+7=216653165  cols=785 rows=500 cellSum=12056910  chop=9901 tree=34 rand=208433784
javascript  invSum=1.0904031553063864  fib(200000) mod 1e9+7=216653165  cols=785 rows=500 cellSum=12056910  chop=9901 tree=34 rand=208433784
ruby        invSum=1.0904031553063864  fib(200000) mod 1e9+7=216653165  cols=785 rows=500 cellSum=12056910  chop=9901 tree=34 rand=208433784
```
The results are bit-identical: the same floating-point inverse to 17 digits, the same 138,000-bit Fibonacci number, the same parsed CSV, and the same tree and random-number state. Fannkuch passes its built-in check for n = 1…10 in every language.

## 4. Final results (stage 3: aligned, no libraries), µs

| Benchmark (n) | Java | JavaScript | Python | Ruby |
|---|---|---|---|---|
| MemoizedFibonacci (10) — median | **761,183** | 1,413,351 | 948,336 | 1,903,562 |
|  mean ± sd | 769,695 ± 5.9% | 1,478,873 ± 12.0% | 988,138 ± 17.1% | 1,872,198 ± 7.0% |
| Fannkuch (2) — median | **202,026** | 266,873 | 10,705,670 | 9,260,355 |
|  mean ± sd | 202,026 ± 5.4% | 266,873 ± 0.0% | 10,705,670 ± 1.0% | 9,260,355 ± 1.4% |
| MatrixInversion (10) — median | 3,497 | **1,292** | 74,394 | 70,423 |
|  mean ± sd | 3,398 ± 29.6% | 2,134 ± 116.9% | 75,278 ± 4.0% | 69,726 ± 6.9% |
| ResilientBlocks (15) — median | **11,114** | 13,526 | 666,987 | 600,201 |
|  mean ± sd | 11,388 ± 16.1% | 14,087 ± 11.2% | 675,430 ± 4.5% | 588,435 ± 9.7% |
| StressGC (10) — median | **9,879** | 12,982 | 316,330 | 179,618 |
|  mean ± sd | 11,573 ± 40.3% | 15,266 ± 29.2% | 323,258 ± 11.6% | 185,729 ± 9.7% |
| DataFrame (10) — median | **14,331** | 15,324 | 270,639 | 630,088 |
|  mean ± sd | 20,501 ± 78.1% | 16,563 ± 22.5% | 277,179 ± 6.6% | 647,557 ± 9.8% |

### Slowdown relative to Java (median)

| Benchmark | Java | JS | Python | Ruby |
|---|---|---|---|---|
| MemoizedFibonacci | 1.00 | 1.86× | 1.25× | 2.50× |
| Fannkuch | 1.00 | 1.32× | 53.0× | 45.8× |
| MatrixInversion | 1.00 | 0.37× | 21.3× | 20.1× |
| ResilientBlocks | 1.00 | 1.22× | 60.0× | 54.0× |
| StressGC | 1.00 | 1.31× | 32.0× | 18.2× |
| DataFrame | 1.00 | 1.07× | 18.9× | 44.0× |

**Overall:**
- Java and Node are within about 1.3× of each other on most benchmarks.
- CPython 3.10 and Ruby 3.3 (no JIT) are 18–60× slower on pure-loop benchmarks.
- MemoizedFibonacci is the exception: most of its time goes to adding 138,000-bit numbers, which runs in native code in every language, so all four are within 2.5×.
- MatrixInversion favours JS only because the workload is tiny (about 3 ms per iteration). Java's numbers there are dominated by JIT warm-up across only 10 iterations.

## 5. How the numbers changed (median, µs)

| Benchmark | Lang | Stage 1 original | Stage 2 aligned | Stage 3 no-libs | Main cause |
|---|---|---|---|---|---|
| MemoizedFibonacci | Java | 1,187,314 | 1,388,132 | **761,183** | Stage 2: array → hash map. Stage 3: `BigInteger` → `BeLargeInteger` (leaner add). |
| MemoizedFibonacci | Python | 452,064 | 728,366 | 948,336 | Stage 3: `dict` → hand-rolled `BeIntMap`. |
| MemoizedFibonacci | JS | 1,759,377 | 1,895,415 | 1,413,351 | `Map` → `BeIntMap` |
| MemoizedFibonacci | Ruby | 1,480,935 | 1,290,006 | 1,903,562 | `Hash` → `BeIntMap` |
| Fannkuch | Java | ❌ failed | 379,414 | 202,026 | Correct algorithm (variance between runs is large at n=2) |
| DataFrame | Python | 1,326,088 | 331,863 | 270,639 | Stage 2: streams 501 lines instead of reading all 10,001 |
| DataFrame | JS | 51,987 | 22,996 | 15,324 | Same as Python |
| StressGC | Python | 1,379,711 | 497,536 | 316,330 | Stage 2: single scan on remove. Stage 3: index-loop DFS. |

The stage 2 logs are in `raw_logs_stage2_alignment_fixes/`. That run was interrupted once by Task Manager, then repeated completely.

## 6. Every change made to your code

Originals are backed up in `originals_before_fixes/`.

**Correctness**
1. `java/BeFannkuch.java` — rotation-based permutation generator (matches the Python/JS/Ruby ports and the expected table).
2. `01_harness/javascript/harness.js` — `import` → `require`.

**Same work in every language (stage 2)**
3. DataFrame: Python and JS now stream line by line and stop after header + N rows, like Java and Ruby. Java and Ruby no longer read one extra line past the last row. JS no longer skips empty lines.
4. MatrixInversion: JS and Ruby now use the Java/Python operation order (normalise the pivot row, then eliminate), without the extra singular-matrix check. Multiply reads the other matrix's array directly, and results are written straight into the new matrix (no second copy). Python and Ruby no longer short-circuit the iteration loop.
5. StressGC: Python and Ruby remove a child with a single scan-and-shift, like Java.
6. Fannkuch verification tables are arrays indexed n−1 in every language (as in Java), not hash maps.

**No libraries (stage 3)**
7. New `java/BeLargeInteger.java`; `java/BeMemoizedFibonacci.java` uses it.
8. New `BeIntMap` in all four languages (`java/BeIntMap.java`, `python/be_int_map.py`, `javascript/be_int_map.js`, `ruby/be_int_map.rb`); MemoizedFibonacci uses it everywhere, with one lookup per call.
9. Helper calls replaced with loops:
   - Java: all `System.arraycopy`, including in `Run.java`.
   - Python: `reversed`, `extend`, `list.remove`, slice copies, `enumerate`; quartiles use index ranges.
   - JS: `map`, `slice` copies, `fill`, `Array.from`, `indexOf`, `splice`, `Math.abs/min/max`; my earlier `require('string_decoder')` was removed.
   - Ruby: `map(&:dup)`, slice copies, `abs`, `sum`, `reverse_each`, `index`/`delete_at`, `dup`, `minmax`, `chomp`.

## 7. Remaining caveats

1. **No warm-up iterations.** The first timed iteration in Java and Node includes JIT compilation, hence the high stdDev (Java DataFrame 78%, JS MatrixInversion 117%). Compare **medians**, or add discarded warm-up runs to `Run` in all four languages.
2. **Fannkuch runs only 2 iterations**, too few for meaningful spread or quartiles.
3. **Quartiles when n=1:** `1stQ` and `3rdQ` print 0 because the lower and upper halves are empty. Same in all four harnesses.
4. **Python version:** your `__pycache__` shows you previously ran 3.13; this machine has 3.10.11. Pin interpreter versions for publication. Ruby could also be run with `--yjit` as the JIT counterpart.
5. **Native, not VM:** numbers are from Windows on a laptop CPU with turbo boost. Run on your bench VM for publishable figures.

## 8. Files

- `raw_logs_stage1_original/`, `raw_logs_stage2_alignment_fixes/`, `raw_logs_stage3_no_libraries/` — harness output per run (`<lang>_<Benchmark>.txt`, plus exit code and wall time). `stage1/javafixed_Fannkuch.txt` is the first fixed-Java run.
- `probes/` — the equivalence checks (`EqProbe`, `DfProbe`, `GcProbe`, `FkProbe` for Java; `eq_probe.*` and `gc_probe.*` for the others; pass the language folder as the argument).
- `run_all.sh` — the sequential runner: `bash run_all.sh <translations-dir> <mnist_test.csv> <out-dir> java python javascript ruby`.
- `originals_before_fixes/` — your files as they were before any change.
