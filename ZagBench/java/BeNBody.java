import nbody.NBodySystem;

/**
 * ZagBench – BeNBody (Java). Algorithm from Are We Fast Yet (NBody.java + nbody/*,
 * based on the Computer Language Benchmarks Game; MIT, see AWFY_LICENSE.md).
 * Sizes from ZagBench BeNBody.class.st: one system, innerIterations advance(0.01) steps.
 */
public class BeNBody extends Benchmark {

    @Override public int mainIterations()  { return 10; }
    @Override public int innerIterations() { return 250000; }

    @Override
    public boolean innerBenchmarkLoop(int innerIterations) {
        NBodySystem system = new NBodySystem();
        for (int i = 0; i < innerIterations; i++) {
            system.advance(0.01);
        }
        return verify(system.energy(), innerIterations);
    }

    private boolean verify(double result, int innerIterations) {
        if (innerIterations == 250000) return result == -0.1690859889909308;
        if (innerIterations == 1)      return result == -0.16907495402506745;
        System.out.println("No verification result for " + innerIterations + " found");
        System.out.println("Result is: " + result);
        return false;
    }
}
