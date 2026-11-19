import richards.Scheduler;

/**
 * ZagBench – BeRichards (Java). Algorithm from Are We Fast Yet (Richards.java +
 * richards/*, MIT, see AWFY_LICENSE.md); sizes from ZagBench BeRichards.class.st.
 *
 * Each inner iteration runs one complete Richards OS simulation.
 * Scheduler.start() returns true only if queuePacketCount == 23246 and
 * holdCount == 9297, so every run is verified (the Smalltalk version ignores it).
 */
public class BeRichards extends Benchmark {

    @Override public int mainIterations()  { return 10; }
    @Override public int innerIterations() { return 10; }

    @Override
    public boolean innerBenchmarkLoop(int innerIterations) {
        boolean ok = true;
        for (int i = 0; i < innerIterations; i++) {
            ok = ok && new Scheduler().start();
        }
        return ok;
    }
}
