/**
 * ZagBench – BeQueens (Java). Algorithm from Are We Fast Yet (Queens.java, MIT,
 * see AWFY_LICENSE.md); sizes from ZagBench BeQueens.class.st: each inner
 * iteration solves the 8-queens problem once.
 */
public class BeQueens extends Benchmark {

    @Override public int mainIterations()  { return 10; }
    @Override public int innerIterations() { return 30000; }

    private boolean[] freeMaxs;
    private boolean[] freeRows;
    private boolean[] freeMins;
    private int[]     queenRows;

    @Override
    public boolean innerBenchmarkLoop(int innerIterations) {
        boolean result = true;
        for (int i = 0; i < innerIterations; i++) {
            result = result && queens();
        }
        return result;
    }

    private boolean queens() {
        // ZagBench: fill loops instead of java.util.Arrays.fill
        freeRows  = new boolean[ 8]; for (int i = 0; i <  8; i++) freeRows[i]  = true;
        freeMaxs  = new boolean[16]; for (int i = 0; i < 16; i++) freeMaxs[i]  = true;
        freeMins  = new boolean[16]; for (int i = 0; i < 16; i++) freeMins[i]  = true;
        queenRows = new     int[ 8]; for (int i = 0; i <  8; i++) queenRows[i] = -1;

        return placeQueen(0);
    }

    private boolean placeQueen(final int c) {
        for (int r = 0; r < 8; r++) {
            if (getRowColumn(r, c)) {
                queenRows[r] = c;
                setRowColumn(r, c, false);

                if (c == 7) {
                    return true;
                }

                if (placeQueen(c + 1)) {
                    return true;
                }
                setRowColumn(r, c, true);
            }
        }
        return false;
    }

    private boolean getRowColumn(final int r, final int c) {
        return freeRows[r] && freeMaxs[c + r] && freeMins[c - r + 7];
    }

    private void setRowColumn(final int r, final int c, final boolean v) {
        freeRows[r        ] = v;
        freeMaxs[c + r    ] = v;
        freeMins[c - r + 7] = v;
    }
}
