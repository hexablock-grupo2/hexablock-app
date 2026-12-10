import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../app/hexablock_app.dart';
import '../l10n/error_texts.dart';
import '../l10n/generated/app_localizations.dart';
import '../navigation/hexablock_root.dart';
import '../presentation/widgets/async_states.dart';
import 'app_composition.dart';

/// Starts the app and shows it. While it starts there is a spinner, and when
/// it cannot start there is a message with a retry.
class AppLauncher extends StatefulWidget {
  const AppLauncher({super.key, required this.compose, required this.logger});

  final AppComposition Function() compose;
  final ILogger logger;

  @override
  State<AppLauncher> createState() => _AppLauncherState();
}

class _AppLauncherState extends State<AppLauncher> {
  /// The app, once it started.
  AppComposition? _app;

  /// Why the app could not start, if it could not.
  AppError? _failure;

  @override
  void initState() {
    super.initState();
    unawaited(_launch());
  }

  @override
  void dispose() {
    _app?.dispose();
    super.dispose();
  }

  Future<void> _launch() async {
    AppComposition? app;
    Result<void, AppError> started;
    try {
      app = widget.compose();
      started = await app.start();
    } on Object catch (error) {
      widget.logger.error(
        'The app threw ${error.runtimeType} while starting',
        AdapterErrors.unexpected,
      );
      started = const Failure(AdapterErrors.unexpected);
    }
    if (!mounted || !started.isSuccess) {
      app?.dispose();
      app = null;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _app = app;
      _failure = switch (started) {
        Failure(:final error) => error,
        Success() => null,
      };
    });
  }

  void _retry() {
    setState(() => _failure = null);
    unawaited(_launch());
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    if (app != null) {
      // The end of a tap: the first event of a touch that a browser accepts as
      // a reason to play sound.
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerUp: (_) => app.onTap(),
        child: HexaBlockRoot(dependencies: app.dependencies),
      );
    }
    final failure = _failure;
    return HexaBlockApp(
      home: Scaffold(
        body: failure == null
            ? const LoadingView()
            : Builder(
                builder: (context) => ErrorView(
                  message: errorText(AppLocalizations.of(context), failure),
                  onRetry: _retry,
                ),
              ),
      ),
    );
  }
}
