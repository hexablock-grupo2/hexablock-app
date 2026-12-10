import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// An [IAssetReader] over a map of paths and texts: the "bundle" of the
/// level tests. [failLists] and [failReads] make it fail as a damaged bundle
/// would.
final class FakeAssetReader implements IAssetReader {
  FakeAssetReader(this.files);

  /// The file texts, by path.
  final Map<String, String> files;

  bool failLists = false;
  bool failReads = false;

  @override
  Future<Result<List<String>, AppError>> list(String folder) async {
    if (failLists) {
      return const Failure(AdapterErrors.unexpected);
    }
    return Success([
      for (final path in files.keys)
        if (path.startsWith('$folder/') &&
            !path.substring(folder.length + 1).contains('/'))
          path,
    ]);
  }

  @override
  Future<Result<String, AppError>> readText(String path) async {
    final text = files[path];
    if (failReads || text == null) {
      return const Failure(AdapterErrors.unexpected);
    }
    return Success(text);
  }
}
