/// A cell type that exists only in tests, so the generic board serializer is
/// tested without any variant.
final class Marker {
  const Marker(this.label);

  final String label;

  @override
  bool operator ==(Object other) => other is Marker && other.label == label;

  @override
  int get hashCode => label.hashCode;

  @override
  String toString() => 'Marker($label)';
}
