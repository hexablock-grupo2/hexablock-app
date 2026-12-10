import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../storage/progress_owner.dart';

/// Runs a command with the use case of whoever owns the progress when the
/// command starts (Proxy).
///
/// Each owner has its own use case, built once over its own part of the
/// device and its own account. If another account logs in while the command
/// is running, the command goes on with the owner it started with, so it
/// cannot write one account's data into the other's.
final class PerOwnerCommand<TIn, TOut> implements ICommandService<TIn, TOut> {
  PerOwnerCommand(this._owners, this._useCaseOf);

  final ProgressOwners _owners;
  final ICommandService<TIn, TOut> Function(ProgressOwner owner) _useCaseOf;
  final Map<ProgressOwner, ICommandService<TIn, TOut>> _useCases = {};

  @override
  Future<Result<TOut, AppError>> execute(TIn command) async =>
      switch (await _owners.current()) {
        Failure(:final error) => Failure(error),
        Success(value: final owner) =>
          await _useCases
              .putIfAbsent(owner, () => _useCaseOf(owner))
              .execute(command),
      };
}
