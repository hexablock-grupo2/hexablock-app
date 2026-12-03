import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';

/// Output port to the progress saved in the player's account on the
/// server (Gateway).
abstract interface class IRemoteProgressGateway {
  /// The progress saved in the account, one per game.
  @useResult
  Future<Result<List<PlayerProgress>, AppError>> pull();

  /// Sends [progress] to the account.
  @useResult
  Future<Result<void, AppError>> push(List<PlayerProgress> progress);
}
