// v0 `AppError` value object. [code] is stable and is what the screens
// translate; [message] is for developers and logs, never shown to players.

class AppError {
  const AppError(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AppError($code): $message';
}
