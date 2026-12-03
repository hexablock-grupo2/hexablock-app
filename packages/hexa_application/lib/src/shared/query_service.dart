import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'app_error.dart';

/// Input port of every use case that only reads: a [TQuery] in, a [TResult]
/// or an [AppError] out (Query).
///
/// A query changes nothing, so a decorator can cache its answer. The one
/// exception is the active game, which changes with every move and is never
/// cached.
abstract interface class IQueryService<TQuery, TResult> {
  /// Answers [query]. A failure the player can meet comes back as a
  /// [Failure]; it never throws for it.
  @useResult
  Future<Result<TResult, AppError>> execute(TQuery query);
}
