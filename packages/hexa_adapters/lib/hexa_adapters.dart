/// Layer 3 (Interface Adapters) of HexaBlock Suite: the aspects that wrap
/// the generic use cases, and the adapters that implement the ports of
/// layer 2 with their libraries.
///
/// It depends only on the inner layers and on the libraries it adapts. It
/// never imports a screen, a widget or anything in the app's `lib/`.
library;

export 'src/decorators/active_game_log_formatter.dart';
export 'src/decorators/error_handling_decorator.dart';
export 'src/decorators/logging_decorator.dart';
export 'src/shared/adapter_errors.dart';
