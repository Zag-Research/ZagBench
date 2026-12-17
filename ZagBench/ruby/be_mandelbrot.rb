# frozen_string_literal: true

# Adapted based on SOM benchmark.
#
# Copyright (C) 2004-2013 Brent Fulgham
#
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
#   * Redistributions of source code must retain the above copyright notice,
#     this list of conditions and the following disclaimer.
#
#   * Redistributions in binary form must reproduce the above copyright notice,
#     this list of conditions and the following disclaimer in the documentation
#     and/or other materials provided with the distribution.
#
#   * Neither the name of "The Computer Language Benchmarks Game" nor the name
#     of "The Computer Language Shootout Benchmarks" nor the names of its
#     contributors may be used to endorse or promote products derived from this
#     software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

# The Computer Language Benchmarks Game
# http://benchmarksgame.alioth.debian.org
#
#  contributed by Karl von Laudermann
#  modified by Jeremy Echols
#  modified by Detlef Reichl
#  modified by Joseph LaFata
#  modified by Peter Zotov

# http://benchmarksgame.alioth.debian.org/u64q/program.php?test=mandelbrot&lang=yarv&id=3

require_relative 'benchmark'

# ZagBench: AWFY's mandelbrot() kept verbatim; sizes (10 x 466) and the check
# table come from BeMandelbrot.class.st (AWFY only checks 500, 750 and 1).
class BeMandelbrot < Benchmark
  def self.main_iterations
    10
  end
  def self.inner_iterations
    466
  end

  def inner_benchmark_loop(inner_iterations)
    verify(mandelbrot(inner_iterations), inner_iterations)
  end

  def verify(result, size)
    return result == 248 if size == 325
    return result == 13 if size == 450
    return result == 253 if size == 466
    return result == 191 if size == 475
    return result == 191 if size == 500
    return result == 50 if size == 750
    return result == 101 if size == 1000
    return result == 231 if size == 2500
    return result == 128 if size == 1

    puts "No verification result for #{size} found"
    puts "Result is: #{result}"
    false
  end

  def mandelbrot(size)
    sum      = 0
    byte_acc = 0
    bit_num  = 0

    y = 0
    while y < size
      ci = (2.0 * y / size) - 1.0
      x  = 0

      while x < size
        zrzr = 0.0
        zizi = zi = 0.0
        cr   = (2.0 * x / size) - 1.5

        z = 0
        not_done = true
        escape = 0
        while not_done && z < 50
          zr = zrzr - zizi + cr
          zi = 2.0 * zr * zi + ci

          # preserve recalculation
          zrzr = zr * zr
          zizi = zi * zi
          if zrzr + zizi > 4.0
            not_done = false
            escape   = 1
          end
          z += 1
        end

        byte_acc = (byte_acc << 1) + escape
        bit_num += 1

        # Code is very similar for these cases, but using separate blocks
        # ensures we skip the shifting when it's unnecessary,
        # which is most cases.
        if bit_num == 8
          sum ^= byte_acc
          byte_acc = 0
          bit_num  = 0
        elsif x == size - 1
          byte_acc <<= (8 - bit_num)
          sum ^= byte_acc
          byte_acc = 0
          bit_num  = 0
        end
        x += 1
      end
      y += 1
    end

    sum
  end
end
