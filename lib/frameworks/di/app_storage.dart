import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// What the app keeps on the device, and whose it is.
///
/// The settings and the saved games belong to the device. The progress belongs
/// to an owner: the guest or an account.
final class AppStorage {
  AppStorage({required this.device, required ISecureKeyValueStore secrets})
    : owners = ProgressOwners(device),
      tokens = SecureAuthTokenRepository(secrets);

  final IKeyValueStore device;
  final ProgressOwners owners;

  /// The tokens for the API client, which only renews them.
  final SecureAuthTokenRepository tokens;

  /// The tokens for the login, which also changes the owner.
  late final IAuthTokenRepository session = OwnerAuthTokenRepository(
    tokens,
    owners,
  );

  late final ISettingsRepository settings = LocalSettingsRepository(device);

  /// The progress that the screens show: the current owner's.
  late final IProgressRepository progress = LocalProgressRepository(
    OwnedKeyValueStore.ofCurrent(device, owners),
  );

  /// The themes unlocked by the current owner.
  late final IThemeUnlockRepository themeUnlocks = LocalThemeUnlockRepository(
    OwnedKeyValueStore.ofCurrent(device, owners),
  );

  /// The progress of [owner], even after another account logs in.
  IProgressRepository progressOf(ProgressOwner owner) =>
      LocalProgressRepository(OwnedKeyValueStore.of(device, owner));

  /// Fails when the device cannot read what it saved. Without it there is no
  /// game to play.
  Future<Result<void, AppError>> check() async => switch (await device.keys()) {
    Failure(:final error) => Failure(error),
    Success() => const Success(null),
  };
}
