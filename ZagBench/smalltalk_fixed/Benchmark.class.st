"
Benchmark runner and superclass

All benchmarks should be subclasses of this.

Run a benchmark doing something like:

      `Benchmark` `NBody`
or
		`Benchmark` run: #NBody

It will create an instance of the benchmark and send it an `innerBenchmarkLoop:` message to run the benchmark.
The number of runs for that benchmark is the number returned by the class-side method `mainIterations`, which defaults to 10.
The number of iterations for that method to run is the number returned by the class-side method `innerIterations`, which defaults to 250,000.
A garbage collection is done before the first run, so depending on the benchmark, some variance may come from collection within individual runs.

Statistics of execution are printed on the `Transcript`, including mean, standard deviation, and several other usefull values.

All the values can be accessed from the run benchmark: `mean`, `stdDev`, `min`, `max`, `firstQuartile`, `median`, `thirdQuartile`, as well as the raw runtimes in `times`.

Orginally based on https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/Smalltalk/Run.som which has the following copyright:

Copyright (c) 2011-2016 see AUTHORS.md file

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the 'Software'), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED 'AS IS', WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
"
Class {
	#name : 'Benchmark',
	#superclass : 'Object',
	#instVars : [
		'name',
		'benchmarkSuite',
		'total',
		'innerIterations',
		'totalsq',
		'logging',
		'times',
		'mainIterations',
		'random'
	],
	#classVars : [
		'ScriptConsole'
	],
	#category : 'ZagBench-Benchmarking',
	#package : 'ZagBench',
	#tag : 'Benchmarking'
}

{ #category : 'as yet unclassified' }
Benchmark class >> allBenchmarks [

	^ self instanceSide subclasses
]

{ #category : 'reflective operations' }
Benchmark class >> benchmark: aString [

	^ self new initialize: aString
]

{ #category : 'reflective operations' }
Benchmark class >> doesNotUnderstand: aMessage [

	(Smalltalk classNamed: aMessage selector) ifNil: [
		(Smalltalk classNamed: #Be, aMessage selector) ifNil: [
			^ super doesNotUnderstand: aMessage ]].
	^ self run: aMessage selector
]

{ #category : 'class initialization' }
Benchmark class >> initialize [

	ScriptConsole := Transcript
]

{ #category : 'benchmarking' }
Benchmark class >> innerIterations [

	^ 250000
]

{ #category : 'benchmarking' }
Benchmark class >> mainIterations [

	^ 10
]

{ #category : 'running' }
Benchmark class >> run [

	self == Benchmark ifTrue: [
		^ self allBenchmarks do: [ : benchmark | self run: benchmark name ] ].
	^ self run: name
]

{ #category : 'reflective operations' }
Benchmark class >> run: aString [

	^ (self benchmark: aString asSymbol) runBenchmark
]

{ #category : 'running' }
Benchmark >> doRuns: aBenchmarkClass [
	"Time mainIterations runs, each on a fresh instance, so no state (such as
	 BeMemoizedFibonacci's cache or BeStressGC's random generator) carries over
	 from one timed run to the next. ZagBench fix: the old version reused one
	 instance, so later runs of stateful benchmarks did less work."

	1 to: mainIterations do: [ :i | self measure: aBenchmarkClass new ]
]

{ #category : 'calculating' }
Benchmark >> firstQuartile [

	^ self quartiles first
]

{ #category : 'initialization' }
Benchmark >> initialize [

	super initialize.
	logging := false.
	random := BeRandom new
]

{ #category : 'initialization' }
Benchmark >> initialize: aName [

	name := aName.
	benchmarkSuite := self loadBenchmarkSuite: aName.
	total := 0.
	totalsq := 0.
	mainIterations := benchmarkSuite mainIterations.
	innerIterations := benchmarkSuite innerIterations.
	times := OrderedCollection new
]

{ #category : 'running' }
Benchmark >> innerBenchmarkLoop: unreferenced [

	^ self subclassResponsibility
]

{ #category : 'initialization' }
Benchmark >> loadBenchmarkSuite: className [

	| cls |
	cls := Smalltalk classNamed: className.
	cls ifNil: [
		cls := Smalltalk classNamed: (#Be, className).
		cls ifNil: [
			self error: 'Failed loading benchmark: ', className ] ].
	^ cls
]

{ #category : 'calculating' }
Benchmark >> max [

	times isEmpty ifTrue: [ ^ 0 ].
	^ self sortedTimes last
]

{ #category : 'calculating' }
Benchmark >> mean [
	"Exact mean run time in microseconds (an Integer or a Fraction).
	 ZagBench fix: was `total // mainIterations`, which truncated."

	times isEmpty ifTrue: [ ^ 0 ].
	^ total / times size
]

{ #category : 'running' }
Benchmark >> measure: bench [

	| startTime endTime runTime |
	startTime := Time primUTCMicrosecondsClock.
	(bench innerBenchmarkLoop: innerIterations) ifFalse: [
		self error: 'Benchmark failed with incorrect result' ].
	endTime := Time primUTCMicrosecondsClock.

	runTime := endTime - startTime.
	logging ifTrue: [self printResult: runTime].

	times add: runTime.
	totalsq := totalsq + (runTime * runTime).
	total := total + runTime
]

{ #category : 'calculating' }
Benchmark >> median [

	^ self quartiles second
]

{ #category : 'calculating' }
Benchmark >> min [

	times isEmpty ifTrue: [ ^ 0 ].
	^ self sortedTimes first
]

{ #category : 'reporting' }
Benchmark >> printResult: runTime [

	ScriptConsole
		<<< name;
		<<< ': iterations=1 runtime: ';
		<<< runTime;
		<<< 'us';
		cr
]

{ #category : 'reporting' }
Benchmark >> printTotal [

	ScriptConsole
		<<< 'Total Runtime: ';
		<<< total;
		<<< 'us';
		cr
]

{ #category : 'reporting' }
Benchmark >> reportBenchmark [

	ScriptConsole
		<< name;
		<< ': n=';
		<< mainIterations;
		<< ' mean: ';
		<< self mean rounded;
		<< 'us stdDev: ';
		<< self stdDev rounded;
		<< 'us (';
		<< (self stdDevPercent printShowingDecimalPlaces: 1);
		<< '%) min: ';
		<< self min;
		<< 'us 1stQ: ';
		<< self firstQuartile rounded;
		<< 'us ';
		<< ' median: ';
		<< self median rounded;
		<< 'us ';
		<< ' 3rdQ: ';
		<< self thirdQuartile rounded;
		<< 'us ';
		<< ' max: ';
		<< self max;
		<< 'us ';
		cr
]

{ #category : 'running' }
Benchmark >> runBenchmark [

	ScriptConsole
		<< 'Starting ' << name << ' benchmark ... ';cr;
		flush.
	WorldMorph doOneCycle.
	Smalltalk garbageCollect.

	self doRuns: benchmarkSuite.
	self reportBenchmark.

	ScriptConsole cr
]

{ #category : 'calculating' }
Benchmark >> medianOf: sorted from: start to: stop [
	"Exact median of sorted[start..stop] (1-based, inclusive). An even count gives the
	 average of the two middle values (a Fraction such as 11/2). Empty range answers 0."

	| len mid |
	len := stop - start + 1.
	len <= 0 ifTrue: [ ^ 0 ].
	mid := start + (len // 2).
	len odd ifTrue: [ ^ sorted at: mid ].
	^ ((sorted at: mid - 1) + (sorted at: mid)) / 2
]

{ #category : 'calculating' }
Benchmark >> quartiles [
	"Answer { Q1. median. Q3 } of the run times, using the median-of-halves method:
	 split the sorted times at the median; for an odd count the median itself is left
	 out of both halves. With a single run all three are that run's time.

	 ZagBench fix: this replaces `times quartiles`. No such method exists in ZagBench
	 or in Pharo 13, and the quartile code that was loaded in the image
	 (AIMedianAccumulator) picks one position too low: `values at: (n / 2) asInteger`."

	| s n half |
	s := self sortedTimes.
	n := s size.
	n = 0 ifTrue: [ ^ Array with: 0 with: 0 with: 0 ].
	n < 2 ifTrue: [ ^ Array with: s first with: s first with: s first ].
	half := n // 2.
	^ Array
		  with: (self medianOf: s from: 1 to: half)
		  with: (self medianOf: s from: 1 to: n)
		  with: (self medianOf: s from: n - half + 1 to: n)
]

{ #category : 'calculating' }
Benchmark >> sortedTimes [
	"A sorted copy of the run times (hand-written insertion sort, like the other ports)."

	| s |
	s := Array new: times size.
	1 to: times size do: [ :i | s at: i put: (times at: i) ].
	2 to: s size do: [ :i |
		| key j |
		key := s at: i.
		j := i - 1.
		[ j >= 1 and: [ (s at: j) > key ] ] whileTrue: [
			s at: j + 1 put: (s at: j).
			j := j - 1 ].
		s at: j + 1 put: key ].
	^ s
]

{ #category : 'calculating' }
Benchmark >> stdDevPercent [
	"Standard deviation as a percentage of the mean; 0 when the mean is 0
	 (the old report divided by the mean and failed with ZeroDivide)."

	self mean = 0 ifTrue: [ ^ 0 ].
	^ self stdDev / self mean * 100
]

{ #category : 'calculating' }
Benchmark >> stdDev [
	"Population standard deviation (divide by n, as in Are We Fast Yet), computed
	 in two passes: first the mean, then the squared distances from it. In Pharo
	 the arithmetic is exact (Fractions), so this gives the same value as the old
	 one-pass formula; it is written this way to match the other language ports,
	 where the one-pass formula loses accuracy in floating point."

	| n m sumSq |
	n := times size.
	n = 0 ifTrue: [ ^ 0 ].
	m := total / n.
	sumSq := 0.
	times do: [ :t | sumSq := sumSq + ((t - m) * (t - m)) ].
	^ (sumSq / n) sqrt
]

{ #category : 'calculating' }
Benchmark >> thirdQuartile [

	^ self quartiles third
]

{ #category : 'accessing' }
Benchmark >> times [

	^ times asArray
]
