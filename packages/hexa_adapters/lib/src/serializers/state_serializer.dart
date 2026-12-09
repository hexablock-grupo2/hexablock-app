import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/json_map.dart';

/// Writes the state of one variant as JSON and reads it back, to continue a
/// saved game (Strategy).
///
/// Each variant has its own, because each state is different. The repository
/// that saves the game only sees this interface, so a fifth variant adds a
/// serializer and changes nothing else.
abstract interface class IStateSerializer<TState> {
  /// [state] as JSON.
  JsonMap toJson(TState state);

  /// The state written in [json]. It fails when [json] is not a state of
  /// this variant.
  @useResult
  Result<TState, AppError> fromJson(JsonMap json);
}
