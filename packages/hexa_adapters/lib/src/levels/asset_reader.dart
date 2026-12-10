import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// The files bundled with the app, read as text.
///
/// This layer does not know where they are kept: layer 4 implements it with
/// Flutter's asset bundle, and the tests with a map in memory.
///
/// It never throws. A file that cannot be read is a failure.
abstract interface class IAssetReader {
  /// The paths of the files inside [folder], not of its subfolders, in any
  /// order. A folder with no files, or that does not exist, gives an empty
  /// list.
  @useResult
  Future<Result<List<String>, AppError>> list(String folder);

  /// The text of the file at [path], one of the paths that [list] gave.
  @useResult
  Future<Result<String, AppError>> readText(String path);
}
