/// Whether [a] and [b] hold equal elements in the same order.
bool sameElements<T>(List<T> a, List<T> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// Whether [a] and [b] hold the same keys with equal values.
bool sameEntries<K, V>(Map<K, V> a, Map<K, V> b) =>
    a.length == b.length &&
    a.entries.every(
      (entry) => b.containsKey(entry.key) && b[entry.key] == entry.value,
    );

/// A hash of [map] that does not depend on the order of its entries.
int hashEntries<K, V>(Map<K, V> map) => Object.hashAllUnordered(
  map.entries.map((entry) => Object.hash(entry.key, entry.value)),
);
