# ZagBench: adapted from Are We Fast Yet (MIT licence, header below). Sizes from the
# ZagBench Smalltalk class; library calls replaced where marked 'ZagBench'.
# This code is based on the SOM class library.
#
# Copyright (c) 2001-2021 see AUTHORS.md file
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the 'Software'), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED 'AS IS', WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
# THE SOFTWARE.
from benchmark import Benchmark


# ZagBench: Sieve of Eratosthenes. Sizes from BeSieve.class.st: inner_iterations is
# the sieve size (one sieve of 12,500,000 flags), not a repeat count as in AWFY.
class BeSieve(Benchmark):
    MAIN_ITERATIONS = 10
    INNER_ITERATIONS = 12500000

    def inner_benchmark_loop(self, inner_iterations):
        flags = [True] * inner_iterations
        return self._verify(self._sieve(flags, inner_iterations), inner_iterations)

    @staticmethod
    def _sieve(flags, size):
        prime_count = 0

        for i in range(2, size + 1):
            if flags[i - 1]:
                prime_count += 1
                k = i + i
                while k <= size:
                    flags[k - 1] = False
                    k += i

        return prime_count

    @staticmethod
    def _verify(result, size):
        if size == 12500000:
            return result == 818703
        if size == 10000000:
            return result == 664579
        if size == 1000000:
            return result == 78498
        if size == 250000:
            return result == 22044
        if size == 10000:
            return result == 1229
        if size == 5000:
            return result == 669
        if size == 1:
            return result == 0
        print("No verification result for {} found".format(size))
        print("Result is: {}".format(result))
        return False
