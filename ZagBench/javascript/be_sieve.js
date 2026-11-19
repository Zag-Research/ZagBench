// ZagBench: adapted from Are We Fast Yet (MIT licence, header below). Sizes from the
// ZagBench Smalltalk class; library calls replaced with loops where marked 'ZagBench'.
// @ts-check
// This code is derived from the SOM benchmarks, see AUTHORS.md file.
//
// Copyright (c) 2015-2016 Stefan Marr <git@stefan-marr.de>
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the 'Software'), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED 'AS IS', WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

const { Benchmark } = require('./benchmark');

// ZagBench: Sieve of Eratosthenes. Sizes from BeSieve.class.st: innerIterations is
// the sieve size (one sieve of 12,500,000 flags), not a repeat count as in AWFY.
class BeSieve extends Benchmark {
  static get mainIterations()  { return 10; }
  static get innerIterations() { return 12500000; }

  innerBenchmarkLoop(innerIterations) {
    const flags = new Array(innerIterations);
    for (let i = 0; i < innerIterations; i += 1) flags[i] = true; // ZagBench: no Array#fill
    return this.verify(this.sieve(flags, innerIterations), innerIterations);
  }

  sieve(flags, size) {
    let primeCount = 0;

    for (let i = 2; i <= size; i += 1) {
      if (flags[i - 1]) {
        primeCount += 1;
        let k = i + i;
        while (k <= size) {
          flags[k - 1] = false;
          k += i;
        }
      }
    }
    return primeCount;
  }

  verify(result, size) {
    if (size === 12500000) return result === 818703;
    if (size === 10000000) return result === 664579;
    if (size === 1000000) return result === 78498;
    if (size === 250000) return result === 22044;
    if (size === 10000) return result === 1229;
    if (size === 5000) return result === 669;
    if (size === 1) return result === 0;
    process.stdout.write(`No verification result for ${size} found\n`);
    process.stdout.write(`Result is: ${result}\n`);
    return false;
  }
}

module.exports = { BeSieve };
