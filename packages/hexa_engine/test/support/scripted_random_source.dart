import 'package:hexa_engine/hexa_engine.dart';

/// Gives the numbers of a fixed script, in order, and remembers which
/// maximums it was asked for.
final class ScriptedRandomSource implements IRandomSource {
  ScriptedRandomSource(this._script);

  final List<int> _script;
  var _next = 0;

  final List<int> requestedMaximums = [];

  @override
  int nextInt(int maxExclusive) {
    requestedMaximums.add(maxExclusive);
    return _script[_next++];
  }
}
