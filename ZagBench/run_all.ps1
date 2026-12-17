# Runs ZagBench benchmarks for each language given, one at a time.
# Windows PowerShell 5.1+ / PowerShell 7, no bash needed.
#
# Usage (from this folder):
#   .\run_all.ps1                                        # all 12 benchmarks x 4 languages, defaults
#   .\run_all.ps1 -Langs python,ruby                     # only some languages
#   .\run_all.ps1 -Benches Richards,NBody                # only some benchmarks
#   .\run_all.ps1 -Runs 20 -Repeat 10 -Warmup 5          # 10 processes x (5 untimed + 20 timed runs)
#   .\run_all.ps1 -Csv D:\data\mnist_test.csv -Out .\logs_today
#
#   -Runs N     timed runs per process (default: each benchmark's own count)
#   -Warmup N   untimed runs before the timed ones, in the same process, so JIT
#               compilation / start-up effects are over before timing (default 0)
#   -Repeat N   start each benchmark N times as a separate process (default 1);
#               every repeat starts a fresh JVM / Node / Python / Ruby
#
# Output in the -Out folder:
#   <lang>_<benchmark>[_rep<k>].txt   full output of each process
#   summary.csv                       one row per process (all statistics)
#   aggregate.csv                     per language and benchmark: median, min and max
#                                     of the per-process medians across repeats
#
# If scripts are blocked:  powershell -ExecutionPolicy Bypass -File .\run_all.ps1
param(
    [string]   $Csv     = (Join-Path $PSScriptRoot 'mnist_test.csv'),
    [string]   $Out     = (Join-Path $PSScriptRoot ('logs_' + (Get-Date -Format 'yyyy-MM-dd_HHmm'))),
    [string[]] $Langs   = @('java', 'javascript', 'python', 'ruby'),
    [string[]] $Benches = @('MemoizedFibonacci', 'Fannkuch', 'MatrixInversion', 'ResilientBlocks', 'StressGC',
                            'DataFrame', 'Richards', 'DeltaBlue', 'NBody', 'Queens', 'Sieve', 'Mandelbrot'),
    [int]      $Runs    = 0,
    [int]      $Warmup  = 0,
    [int]      $Repeat  = 1
)

# "powershell -File" passes a list such as -Langs java,python as ONE string, so split it here
$Langs   = @($Langs   | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Benches = @($Benches | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

if ($Runs -lt 0 -or $Warmup -lt 0 -or $Repeat -lt 1) { Write-Host "-Runs and -Warmup must be >= 0, -Repeat >= 1"; exit 1 }
if (($Benches -contains 'DataFrame') -and -not (Test-Path $Csv)) {
    Write-Host "mnist_test.csv not found at $Csv (use -Csv <path>, or unzip ..\mnist_test.csv.zip here)"; exit 1
}
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$summaryFile = Join-Path $Out 'summary.csv'
'lang,benchmark,repeat,warmup,n,mean_us,stddev_us,stddev_pct,min_us,q1_us,median_us,q3_us,max_us,exit,wall_s' |
    Set-Content -Encoding ASCII $summaryFile
# Same statistics line in every language (Java also adds a marker and the raw times around it)
$statsPattern = 'n=(\d+) mean: (\d+)us stdDev: (\d+)us \(([\d.]+)%\) min: (\d+)us 1stQ: (\d+)us median: (\d+)us 3rdQ: (\d+)us max: (\d+)us'
$failed = 0
$medians = @{}

foreach ($lang in $Langs) {
    $exe = $null
    switch ($lang) {
        'java'       { $exe = 'java';   $pre = @('Benchmark') }
        'python'     { $exe = 'python'; $pre = @('benchmark.py') }
        'javascript' { $exe = 'node';   $pre = @('benchmark.js') }
        'ruby'       { $exe = 'ruby';   $pre = @('benchmark.rb') }
    }
    # ('continue' inside a switch only leaves the switch, so skip unknown languages here)
    if (-not $exe) { Write-Host "unknown language: $lang (use java, javascript, python, ruby)"; $failed++; continue }
    Push-Location (Join-Path $PSScriptRoot $lang)
    if (Test-Path $Csv) { Copy-Item $Csv 'mnist_test.csv' -Force }   # benchmarks open it from their own folder
    if ($lang -eq 'java') { & javac -encoding UTF-8 *.java }
    foreach ($b in $Benches) {
        for ($k = 1; $k -le $Repeat; $k++) {
            $cmdArgs = @($b)
            if ($Runs -gt 0)   { $cmdArgs += "$Runs" }
            if ($Warmup -gt 0) { $cmdArgs += "--warmup=$Warmup" }
            if ($Repeat -gt 1) { $name = "${lang}_${b}_rep${k}.txt" } else { $name = "${lang}_${b}.txt" }
            $log   = Join-Path $Out $name
            $start = Get-Date
            & $exe @pre @cmdArgs *> $log
            $rc    = $LASTEXITCODE
            $wall  = [int]((Get-Date) - $start).TotalSeconds
            Add-Content $log "exit=$rc wall=${wall}s"
            if ($rc -ne 0) { $failed++ }

            $m = Select-String -Path $log -Pattern $statsPattern | Select-Object -First 1
            if ($m) {
                $g = $m.Matches[0].Groups
                $vals = (1..9 | ForEach-Object { $g[$_].Value }) -join ','
                "$lang,$b,$k,$Warmup,$vals,$rc,$wall" | Add-Content -Encoding ASCII $summaryFile
                $median = [long]$g[7].Value
                $key = "$lang,$b"
                if (-not $medians.ContainsKey($key)) { $medians[$key] = New-Object System.Collections.ArrayList }
                [void]$medians[$key].Add($median)
            } else {
                "$lang,$b,$k,$Warmup,,,,,,,,,,$rc,$wall" | Add-Content -Encoding ASCII $summaryFile
                $median = '-'
            }
            if ($Repeat -gt 1) { $rep = " rep $k/$Repeat" } else { $rep = '' }
            Write-Host ("{0,-11} {1,-18}{2} exit={3}  median={4}us  ({5}s)" -f $lang, $b, $rep, $rc, $median, $wall)
        }
    }
    Pop-Location
}

# Per language and benchmark: median / min / max of the per-process medians
$aggFile = Join-Path $Out 'aggregate.csv'
'lang,benchmark,processes,median_of_medians_us,min_median_us,max_median_us' | Set-Content -Encoding ASCII $aggFile
foreach ($key in ($medians.Keys | Sort-Object)) {
    $s = @($medians[$key] | Sort-Object)
    $n = $s.Count
    if ($n % 2 -eq 1) { $mid = $s[($n - 1) / 2] } else { $mid = [long][math]::Floor(($s[$n / 2 - 1] + $s[$n / 2] + 1) / 2) }
    "$key,$n,$mid,$($s[0]),$($s[$n - 1])" | Add-Content -Encoding ASCII $aggFile
}

Write-Host "Logs: $Out   (summary.csv, aggregate.csv)   Failed: $failed"
if ($failed -gt 0) { exit 1 }
