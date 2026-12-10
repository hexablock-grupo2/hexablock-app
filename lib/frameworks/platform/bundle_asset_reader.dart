import 'package:flutter/services.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// Reads the files bundled with the app (Flutter's asset bundle).
///
/// Paths are the ones declared in `pubspec.yaml`, such as
/// `assets/levels/hexa-fit/hexa-fit-01.json`. Only a folder listed there has
/// files to find.
final class BundleAssetReader implements IAssetReader {
  BundleAssetReader([AssetBundle? bundle]) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  @override
  Future<Result<List<String>, AppError>> list(String folder) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      final prefix = folder.endsWith('/') ? folder : '$folder/';
      final paths = manifest
          .listAssets()
          .where(
            (path) =>
                path.startsWith(prefix) &&
                !path.substring(prefix.length).contains('/'),
          )
          .toList();
      return Success(paths);
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }

  @override
  Future<Result<String, AppError>> readText(String path) async {
    try {
      return Success(await _bundle.loadString(path));
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }
}
