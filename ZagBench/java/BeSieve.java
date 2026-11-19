/**
 * ZagBench – BeSieve (Java). Sieve of Eratosthenes; algorithm from Are We Fast Yet
 * (Sieve.java, MIT, see AWFY_LICENSE.md). Sizes from ZagBench BeSieve.class.st:
 * innerIterations is the sieve size (one sieve of 12,500,000 flags), not a repeat
 * count as in AWFY (which sieves 5000 flags per inner iteration).
 */
public class BeSieve extends Benchmark {

    @Override public int mainIterations()  { return 10; }
    @Override public int innerIterations() { return 12500000; }

    @Override
    public boolean innerBenchmarkLoop(int innerIterations) {
        boolean[] flags = new boolean[innerIterations];
        for (int i = 0; i < innerIterations; i++) flags[i] = true; // no Arrays.fill
        return verify(sieve(flags, innerIterations), innerIterations);
    }

    private int sieve(final boolean[] flags, final int size) {
        int primeCount = 0;

        for (int i = 2; i <= size; i++) {
            if (flags[i - 1]) {
                primeCount++;
                int k = i + i;
                while (k <= size) {
                    flags[k - 1] = false;
                    k += i;
                }
            }
        }
        return primeCount;
    }

    private boolean verify(int result, int size) {
        if (size == 12500000) return result == 818703;
        if (size == 10000000) return result == 664579;
        if (size ==  1000000) return result == 78498;
        if (size ==   250000) return result == 22044;
        if (size ==    10000) return result == 1229;
        if (size ==     5000) return result == 669;
        if (size ==        1) return result == 0;
        System.out.println("No verification result for " + size + " found");
        System.out.println("Result is: " + result);
        return false;
    }
}
