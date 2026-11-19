import deltablue.Planner;

/**
 * ZagBench – BeDeltaBlue (Java). Algorithm from Are We Fast Yet (DeltaBlue.java +
 * deltablue/*, derived from Mario Wolczko's DeltaBlue; MIT, see AWFY_LICENSE.md).
 * Sizes from ZagBench BeDeltaBlue.class.st: each inner iteration runs
 * chainTest(100) and projectionTest(100). Both throw if a constraint fails.
 */
public class BeDeltaBlue extends Benchmark {

    @Override public int mainIterations()  { return 10; }
    @Override public int innerIterations() { return 715; }

    @Override
    public boolean innerBenchmarkLoop(int innerIterations) {
        for (int i = 0; i < innerIterations; i++) {
            Planner.chainTest(100);
            Planner.projectionTest(100);
        }
        return true;
    }
}
