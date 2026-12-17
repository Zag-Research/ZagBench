# ZagBench: adapted from Are We Fast Yet (MIT licence, header below). Sizes from the
# ZagBench Smalltalk class; library calls replaced where marked 'ZagBench'.
# frozen_string_literal: true

# This code is derived from the SOM benchmarks, see AUTHORS.md file.
#
# Copyright (c) 2015-2016 Stefan Marr <git@stefan-marr.de>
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

require_relative 'benchmark'

# ZagBench: Sieve of Eratosthenes. Sizes from BeSieve.class.st: inner_iterations is
# the sieve size (one sieve of 12,500,000 flags), not a repeat count as in AWFY.
class BeSieve < Benchmark
  def self.main_iterations
    10
  end
  def self.inner_iterations
    12_500_000
  end

  def inner_benchmark_loop(inner_iterations)
    flags = Array.new(inner_iterations, true)
    verify(sieve(flags, inner_iterations), inner_iterations)
  end

  def sieve(flags, size)
    prime_count = 0

    (2..size).each do |i|
      if flags[i - 1]
        prime_count += 1
        k = i + i
        while k <= size
          flags[k - 1] = false
          k += i
        end
      end
    end
    prime_count
  end

  def verify(result, size)
    return result == 818_703 if size == 12_500_000
    return result == 664_579 if size == 10_000_000
    return result ==  78_498 if size ==  1_000_000
    return result ==  22_044 if size ==    250_000
    return result ==   1_229 if size ==     10_000
    return result ==     669 if size ==      5_000
    return result ==       0 if size ==          1

    puts "No verification result for #{size} found"
    puts "Result is: #{result}"
    false
  end
end
