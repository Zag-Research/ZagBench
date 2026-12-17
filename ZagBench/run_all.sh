#!/usr/bin/env bash
# Runs ZagBench benchmarks for each language given, one at a time.
# Git Bash on Windows, macOS, Linux.
#
# Usage:  bash run_all.sh [options] <zagbench-dir> <mnist_test.csv> <out-dir> java python javascript ruby
#
# Options (all optional, before the other arguments):
#   -r RUNS     timed runs per process (default: each benchmark's own count)
#   -w WARMUP   untimed runs before the timed ones, in the same process, so JIT
#               compilation / start-up effects are over before timing (default 0)
#   -n REPEAT   start each benchmark REPEAT times as a separate process (default 1);
#               every repeat starts a fresh JVM / Node / Python / Ruby
#   -b "LIST"   only these benchmarks, e.g. -b "Richards NBody"
#
# Examples (from this folder):
#   bash run_all.sh "$PWD" "$PWD/mnist_test.csv" "$PWD/logs" java javascript python ruby
#   bash run_all.sh -r 20 -n 10 -w 5 "$PWD" "$PWD/mnist_test.csv" "$PWD/logs" java
#
# Output in <out-dir>:
#   <lang>_<benchmark>[_rep<k>].txt   full output of each process
#   summary.csv                       one row per process (all statistics)
#   aggregate.csv                     per language and benchmark: median, min and max
#                                     of the per-process medians across repeats
#
# The CSV is copied next to each harness (the benchmarks open "mnist_test.csv"
# from the working directory). Java sources are compiled first.
RUNS=0; WARMUP=0; REPEAT=1
BENCHES="MemoizedFibonacci Fannkuch MatrixInversion ResilientBlocks StressGC DataFrame Richards DeltaBlue NBody Queens Sieve Mandelbrot"
while getopts "r:w:n:b:" opt; do
  case $opt in
    r) RUNS="$OPTARG" ;;
    w) WARMUP="$OPTARG" ;;
    n) REPEAT="$OPTARG" ;;
    b) BENCHES="$OPTARG" ;;
    *) echo "usage: bash run_all.sh [-r runs] [-w warmup] [-n repeat] [-b \"benchmarks\"] <dir> <csv> <out-dir> langs..."; exit 1 ;;
  esac
done
shift $((OPTIND - 1))
if [ $# -lt 4 ]; then
  echo "usage: bash run_all.sh [-r runs] [-w warmup] [-n repeat] [-b \"benchmarks\"] <dir> <csv> <out-dir> langs..."; exit 1
fi
T="$1"; CSV="$2"; R="$3"; shift 3
mkdir -p "$R"
R="$(cd "$R" && pwd)"
SUMMARY="$R/summary.csv"
echo "lang,benchmark,repeat,warmup,n,mean_us,stddev_us,stddev_pct,min_us,q1_us,median_us,q3_us,max_us,exit,wall_s" > "$SUMMARY"
# Same statistics line in every language (Java also adds a marker and the raw times around it)
STATS='n=([0-9]+) mean: ([0-9]+)us stdDev: ([0-9]+)us \(([0-9.]+)%\) min: ([0-9]+)us 1stQ: ([0-9]+)us median: ([0-9]+)us 3rdQ: ([0-9]+)us max: ([0-9]+)us'
failed=0

for lang in "$@"; do
  case $lang in
    java)       cmd="java Benchmark" ;;
    python)     cmd="python3 benchmark.py" ;;
    javascript) cmd="node benchmark.js" ;;
    ruby)       cmd="ruby benchmark.rb" ;;
    *)          echo "unknown language: $lang"; continue ;;
  esac
  cd "$T/$lang" || continue
  [ -f "$CSV" ] && cp "$CSV" mnist_test.csv
  [ "$lang" = java ] && javac -encoding UTF-8 *.java
  for b in $BENCHES; do
    k=1
    while [ "$k" -le "$REPEAT" ]; do
      if [ "$REPEAT" -gt 1 ]; then out="$R/${lang}_${b}_rep${k}.txt"; else out="$R/${lang}_${b}.txt"; fi
      extra=""
      [ "$RUNS" -gt 0 ] && extra="$RUNS"
      [ "$WARMUP" -gt 0 ] && extra="$extra --warmup=$WARMUP"
      start=$(date +%s)
      timeout 7200 $cmd $b $extra > "$out" 2>&1
      rc=$?
      wall=$(( $(date +%s) - start ))
      echo "exit=$rc wall=${wall}s" >> "$out"
      [ "$rc" -ne 0 ] && failed=$((failed + 1))
      vals=$(grep -oE "$STATS" "$out" | head -1 | sed -E "s/$STATS/\1,\2,\3,\4,\5,\6,\7,\8,\9/")
      [ -z "$vals" ] && vals=",,,,,,,,"
      echo "$lang,$b,$k,$WARMUP,$vals,$rc,$wall" >> "$SUMMARY"
      rep=""; [ "$REPEAT" -gt 1 ] && rep=" rep $k/$REPEAT"
      echo "$lang $b$rep exit=$rc median=$(echo "$vals" | cut -d, -f7)us (${wall}s)"
      k=$((k + 1))
    done
  done
done

# Per language and benchmark: median / min / max of the per-process medians
AGG="$R/aggregate.csv"
echo "lang,benchmark,processes,median_of_medians_us,min_median_us,max_median_us" > "$AGG"
tail -n +2 "$SUMMARY" | awk -F, '$11 != "" { print $1 "," $2 "," $11 }' | sort -t, -k1,1 -k2,2 -k3,3n |
  awk -F, '
    function flush() {
      if (n == 0) return
      if (n % 2 == 1) mid = v[(n + 1) / 2]; else mid = int((v[n / 2] + v[n / 2 + 1] + 1) / 2)
      print key "," n "," mid "," v[1] "," v[n]
    }
    { k = $1 "," $2; if (k != key) { flush(); key = k; n = 0 } v[++n] = $3 }
    END { flush() }' >> "$AGG"

echo "Logs: $R   (summary.csv, aggregate.csv)   Failed: $failed"
[ "$failed" -gt 0 ] && exit 1
exit 0
