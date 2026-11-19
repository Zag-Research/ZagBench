package som;

/** ZagBench: replaces java.util.Comparator so som.Vector#sort uses no java.util type. */
@FunctionalInterface
public interface Comparator<E> {
  int compare(E a, E b);
}
