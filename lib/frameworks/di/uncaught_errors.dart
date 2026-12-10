import 'package:flutter/foundation.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';

/// Writes to [logger] the errors that nobody caught, so the app goes on.
///
/// Only the type and the stack are written: the message of an error may carry
/// a token or a text from the server. A debug build also shows the whole error
/// to the developer.
void logUncaughtErrors(ILogger logger) {
  void log(Object error, StackTrace? stack) {
    logger.error('Uncaught ${error.runtimeType}', AdapterErrors.unexpected);
    if (stack != null) {
      logger.info('$stack');
    }
  }

  FlutterError.onError = (details) {
    log(details.exception, details.stack);
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log(error, stack);
    return true;
  };
}
