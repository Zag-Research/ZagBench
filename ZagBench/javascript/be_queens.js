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

// ZagBench: sizes from BeQueens.class.st: each inner iteration solves 8-queens once.
class BeQueens extends Benchmark {
  static get mainIterations()  { return 10; }
  static get innerIterations() { return 30000; }

  innerBenchmarkLoop(innerIterations) {
    let result = true;
    for (let i = 0; i < innerIterations; i += 1) {
      result = result && this.queens();
    }
    return result;
  }

  constructor() {
    super();

    this.freeMaxs = null;
    this.freeRows = null;
    this.freeMins = null;
    this.queenRows = null;
  }

  queens() {
    // ZagBench: fill loops instead of Array#fill
    this.freeRows = new Array(8);
    for (let i = 0; i < 8; i += 1) this.freeRows[i] = true;
    this.freeMaxs = new Array(16);
    for (let i = 0; i < 16; i += 1) this.freeMaxs[i] = true;
    this.freeMins = new Array(16);
    for (let i = 0; i < 16; i += 1) this.freeMins[i] = true;
    this.queenRows = new Array(8);
    for (let i = 0; i < 8; i += 1) this.queenRows[i] = -1;

    return this.placeQueen(0);
  }

  placeQueen(c) {
    for (let r = 0; r < 8; r += 1) {
      if (this.getRowColumn(r, c)) {
        this.queenRows[r] = c;
        this.setRowColumn(r, c, false);

        if (c === 7) {
          return true;
        }

        if (this.placeQueen(c + 1)) {
          return true;
        }
        this.setRowColumn(r, c, true);
      }
    }
    return false;
  }

  getRowColumn(r, c) {
    return this.freeRows[r] && this.freeMaxs[c + r] && this.freeMins[c - r + 7];
  }

  setRowColumn(r, c, v) {
    this.freeRows[r] = v;
    this.freeMaxs[c + r] = v;
    this.freeMins[c - r + 7] = v;
  }
}

module.exports = { BeQueens };
