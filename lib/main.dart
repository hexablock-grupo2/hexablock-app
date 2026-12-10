import 'package:material_ui/material_ui.dart';

import 'frameworks/di/app_composition.dart';
import 'frameworks/di/app_drivers.dart';
import 'frameworks/di/app_launcher.dart';
import 'frameworks/di/uncaught_errors.dart';
import 'frameworks/platform/app_config.dart';
import 'frameworks/platform/console_logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const logger = ConsoleLogger();
  logUncaughtErrors(logger);
  runApp(
    AppLauncher(
      logger: logger,
      compose: () => AppComposition(
        config: AppConfig.fromEnvironment(),
        drivers: AppDrivers(logger: logger),
      ),
    ),
  );
}
