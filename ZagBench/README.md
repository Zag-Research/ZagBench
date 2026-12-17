# ZagBench — Java / Python / JavaScript / Ruby (latest, 2026-11-17)

Twelve ZagBench benchmarks, written the same way in four languages under one harness
(MemoizedFibonacci, Fannkuch, MatrixInversion, ResilientBlocks, StressGC, DataFrame,
plus Richards, DeltaBlue, NBody, Queens, Sieve and Mandelbrot taken from Are We Fast Yet
with your Smalltalk sizes). Same structure in each language:

- **No built-in libraries:** the hash map, big integers (Java), copy/search/abs
  and the statistics are hand-written. File reading and timers are the only
  library use, as harness infrastructure.
- **Identical results:** the outputs match bit-for-bit across the four languages.
- **All fixes from the reports in `reports/` are included** (statistics fixes, built-in sqrt
  for the standard deviation, fresh benchmark instance per run).
- **`smalltalk_fixed/`** holds the corrected Smalltalk `Benchmark.class.st` and its diff.

## What you need

| Tool | Version tested | Check with |
|---|---|---|
| Java JDK | 21.0.1 | `java -version` and `javac -version` |
| Node.js | 18.16.0 (22 LTS also fine) | `node --version` |
| Python | 3.15.2 | `python --version` |
| Ruby | 3.3.13 (any Ruby 2.x or newer runs the code) | `ruby --version` |
| Data | `mnist_test.csv` (10,001 lines, 785 columns) | committed zipped as `../mnist_test.csv.zip` |

**Unzip `mnist_test.csv` into this folder** (next to this README), once:
```powershell
Expand-Archive ..\mnist_test.csv.zip -DestinationPath . -Force
```
On macOS / Linux: `unzip -o ../mnist_test.csv.zip -d .`

## Folder layout

```
ZagBench/
├─ java/  python/  javascript/  ruby/   ← the benchmarks + harness, one folder per language
├─ run_all.ps1          ← run all 48 benchmarks (12 × 4 languages) on Windows (PowerShell, no bash needed)
├─ run_all.sh           ← same in bash (Git Bash / macOS / Linux)
├─ probes/              ← scripts that print each language's results, to prove they match
├─ results_2026-11-17/  ← my last run's logs (48 / 48 pass), for comparison
├─ smalltalk_fixed/     ← corrected Smalltalk Benchmark.class.st + diff
├─ .vscode/tasks.json   ← VS Code tasks
├─ .zed/tasks.json      ← Zed tasks
└─ reports/             ← bug/fix reports, statistics audit and timings
```

## Quick start (Windows PowerShell, in VS Code, Zed or any terminal)

Open this folder in the editor (VS Code: File → Open Folder; Zed: File → Open),
then open the terminal with `` Ctrl+` ``.

**Run all 48 benchmarks (12 × 4 languages) with their default settings:**
```powershell
powershell -ExecutionPolicy Bypass -File .\run_all.ps1
```
**All 12 benchmarks for one language** (`java`, `javascript`, `python` or `ruby`):
```powershell
powershell -ExecutionPolicy Bypass -File .\run_all.ps1 -Langs ruby
```
**Repeated runs with warm-up** (here: 10 separate processes per benchmark, each doing
5 untimed warm-up runs and then 20 timed runs):
```powershell
powershell -ExecutionPolicy Bypass -File .\run_all.ps1 -Runs 20 -Repeat 10 -Warmup 5
```
Options (all optional, combine freely):

| Option | Meaning | Default |
|---|---|---|
| `-Langs java,ruby` | which languages | all four |
| `-Benches Richards,NBody` | which benchmarks | all twelve |
| `-Runs N` | timed runs per process | each benchmark's own count |
| `-Warmup N` | untimed runs first, in the same process (JIT warm-up) | 0 |
| `-Repeat N` | separate processes per benchmark (fresh JVM / Node / Python / Ruby each time) | 1 |
| `-Csv path` | where `mnist_test.csv` is | this folder |
| `-Out folder` | where the logs go | `logs_<date>_<time>` |

The script copies the CSV into each language folder, compiles Java, prints one line per
process (exit code, median, seconds) and writes, in the log folder:
- `<lang>_<benchmark>[_rep<k>].txt`: the full output of each process
- `summary.csv`: one row per process with every statistic (open it in Excel)
- `aggregate.csv`: per language and benchmark, the median, min and max of the
  per-process medians across the repeats

**Time needed:** with `-Runs 20 -Repeat 10` every benchmark runs 200 timed times,
which takes hours for Python and Ruby (e.g. Ruby Fannkuch ≈ 7 s per run). Try one
language or a few benchmarks first.

## Run one benchmark by hand

Every language runs from one file: `Benchmark.java`, `benchmark.py`, `benchmark.js` or `benchmark.rb`.
Each one holds:

- the `Benchmark` base class
- the `Run` timer and statistics
- the command-line entry point

So `java Benchmark <name>` or `python benchmark.py <name>` runs a benchmark directly.

Benchmark names: `MemoizedFibonacci`, `Fannkuch`, `MatrixInversion`,
`ResilientBlocks`, `StressGC`, `DataFrame`, `Richards`, `DeltaBlue`,
`NBody`, `Queens`, `Sieve`, `Mandelbrot`.

Optional arguments: `<name> [num-iterations [inner-iterations]] [--warmup=N]`.
`num-iterations` and `inner-iterations` are whole numbers ≥ 1; `--warmup=N` (N ≥ 0)
first runs the benchmark N extra times untimed, and can go anywhere on the line.

DataFrame needs `mnist_test.csv` **inside that language's folder**. `run_all.ps1`
copies it for you, or copy it once yourself:
```powershell
foreach ($l in 'java','python','javascript','ruby') { Copy-Item .\mnist_test.csv ".\$l\" }
```

**Java** (compile once, then run from the `java` folder):
```powershell
cd java; javac -encoding UTF-8 *.java; java Benchmark Fannkuch; cd ..
```
**Python:**
```powershell
cd python; python benchmark.py Fannkuch; cd ..
```
**JavaScript:**
```powershell
cd javascript; node benchmark.js Fannkuch; cd ..
```
**Ruby:**
```powershell
cd ruby; ruby benchmark.rb Fannkuch; cd ..
```
With custom iteration counts (e.g. 5 timed runs of Fannkuch n=10):
```powershell
cd python; python benchmark.py Fannkuch 5 10; cd ..
```
With warm-up (e.g. 5 untimed runs, then 20 timed runs):
```powershell
cd java; java Benchmark Richards 20 --warmup=5; cd ..
```

Output format (µs):
```
Fannkuch: n=2 mean: 5032276us stdDev: 22861us (0.5%) min: … 1stQ: … median: 5032276us 3rdQ: … max: …
```
With `--warmup=N` a line `Warming up: N untimed run(s) ...` comes first. Java's line
currently also shows an `XX` marker and then every individual run time (added in the
2026-12-01 commit); the other languages print only the statistics.

Exit code 0 means the result was checked and is correct. A failed check, a bad
argument or a missing CSV prints a message and exits 1.

## From the editor's task menu

Task files exist both in this folder and in the repo root, so the tasks work whether
you open the repo root (e.g. with `ZagBench_latest_2026-11-17.code-workspace`) or this
`ZagBench` folder.

- **VS Code:** `Ctrl+Shift+P` → **Tasks: Run Task**, then pick:
  - **ZagBench 1: <language> - one benchmark**: choose the benchmark, the number of
    timed runs and the warm-up runs
  - **ZagBench 2: <language> - all 12 benchmarks** (default settings)
  - **ZagBench 3: all languages - all 12 benchmarks** (default settings)
  - **ZagBench 4: repeated runs with warm-up (choose everything)**: asks for languages,
    benchmarks, runs (default 20), warm-up (default 5) and repeats (default 10)
- **Zed:** `Alt+Shift+T` (or the command palette → **task: spawn**). Zed cannot ask
  questions, so its tasks are presets: each language or all languages, either with
  default settings or with **20 runs × 10 repeats, 5 warm-up**.

## bash (Git Bash, macOS, Linux)

```bash
bash run_all.sh "$PWD" "$PWD/mnist_test.csv" "$PWD/logs" java javascript python ruby
```
With warm-up and repeats (`-r` runs, `-w` warm-up, `-n` repeats, `-b` benchmarks):
```bash
bash run_all.sh -r 20 -n 10 -w 5 "$PWD" "$PWD/mnist_test.csv" "$PWD/logs" java javascript python ruby
```

## Check that all four languages compute the same thing

From this folder, after copying the CSV into `python/` (see above):
```powershell
python probes\eq_probe.py "$PWD\python"
```
```powershell
python probes\gc_probe.py "$PWD\python"
```
Expected output (the same for every language):
- `invSum=1.0904031553063864`
- `fib200000 mod 1e9+7=216653165`
- `cols=785 rows=500 cellSum=12056910`
- `chop=9901 tree=34 rand=208433784`

The `.js` and `.rb` probes take the same argument (the path to their language
folder). The Java probes compile next to the `java/` sources.

## For fair timings

- **Power:** plug in the charger, set Windows to **Best performance**, and set
  **sleep to Never** while plugged in. A sleeping laptop wrecked one result last time.
- **Quiet machine:** close other apps, and ideally run from a plain terminal
  rather than inside the editor (its extensions use CPU).
- **Warm-up and repeats:** JVM / Node start-up is never inside the timings (the
  timer starts inside the program), but JIT compilation makes the first runs slow.
  Use `-Warmup` (e.g. 5) so those runs are not counted, and `-Repeat` (e.g. 10) to
  average over separate processes. Report the medians from `aggregate.csv`.
