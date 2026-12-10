import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/presentation/login/login_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

class _Setup {
  _Setup({bool loggedIn = false})
    : login = StubCommand<Login, void>.success(null),
      register = StubCommand<RegisterUser, void>.success(null),
      sync = StubCommand<SyncProgress, void>.success(null),
      logout = StubCommand<Logout, void>.success(null),
      status = StubQuery<GetAuthStatus, bool>.success(loggedIn) {
    viewModel = LoginViewModel(
      login: login,
      register: register,
      syncProgress: sync,
      logout: logout,
      getAuthStatus: status,
    );
  }

  final StubCommand<Login, void> login;
  final StubCommand<RegisterUser, void> register;
  final StubCommand<SyncProgress, void> sync;
  final StubCommand<Logout, void> logout;
  final StubQuery<GetAuthStatus, bool> status;
  late final LoginViewModel viewModel;
  int signedIn = 0;

  Widget screen() =>
      LoginScreen(viewModel: viewModel, onSignedIn: () => signedIn++);
}

const _email = ValueKey('auth-email');
const _username = ValueKey('auth-username');
const _password = ValueKey('auth-password');
const _submit = ValueKey('auth-submit');
const _logout = ValueKey('auth-logout');

Future<void> _type(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
}

Future<void> _tapSubmit(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(_submit));
  await tester.tap(find.byKey(_submit));
  await tester.pumpAndSettle();
}

Future<void> _showRegister(
  WidgetTester tester, {
  String label = 'Register',
}) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _fillLogin(WidgetTester tester) async {
  await _type(tester, _email, ' ana@hexablock.dev ');
  await _type(tester, _password, 'secret-123');
}

void main() {
  testWidgets('should_keep_the_button_free_when_android_shows_its_bar', (
    tester,
  ) async {
    // Arrange
    const size = Size(360, 400);
    showSystemBar(tester);
    await pumpScreen(tester, _Setup().screen(), size: size);

    // Act
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    // Assert
    final bottom = tester.getRect(find.byKey(_submit)).bottom;
    expect(bottom, lessThanOrEqualTo(size.height - systemBarHeight));
  });

  group('sign in', () {
    testWidgets('should_sign_in_and_sync_when_the_form_is_valid', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _fillLogin(tester);

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(setup.login.calls.single.email, 'ana@hexablock.dev');
      expect(setup.login.calls.single.password, 'secret-123');
      expect(setup.sync.calls, hasLength(1));
      expect(setup.signedIn, 1);
    });

    testWidgets('should_show_required_errors_when_the_form_is_empty', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('This field is required'), findsNWidgets(2));
      expect(setup.login.calls, isEmpty);
      expect(setup.signedIn, 0);
    });

    testWidgets('should_show_the_email_error_when_the_email_is_malformed', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _type(tester, _email, 'not-an-email');
      await _type(tester, _password, 'secret-123');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(setup.login.calls, isEmpty);
    });

    testWidgets('should_not_show_the_username_field_when_signing_in', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.byKey(_username), findsNothing);
    });

    testWidgets('should_stay_on_the_screen_when_the_server_refuses', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.login.handler = (_) async =>
          const Failure(AppError('invalid-credentials', 'Bad pair'));
      await pumpScreen(tester, setup.screen());
      await _fillLogin(tester);

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Wrong email or password.'), findsOneWidget);
      expect(setup.signedIn, 0);
    });
  });

  group('logged in', () {
    testWidgets('should_offer_log_out_instead_of_the_form_when_signed_in', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(loggedIn: true);

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.text('You are signed in.'), findsOneWidget);
      expect(find.byKey(_logout), findsOneWidget);
      expect(find.byKey(_email), findsNothing);
      expect(find.byKey(_submit), findsNothing);
    });

    testWidgets('should_show_the_form_when_nobody_is_signed_in', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.byKey(_email), findsOneWidget);
      expect(find.byKey(_logout), findsNothing);
    });

    testWidgets('should_wait_for_the_device_when_it_has_not_answered_yet', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(loggedIn: true);
      final gate = Completer<Result<bool, AppError>>();
      setup.status.handler = (_) => gate.future;

      // Act
      await pumpScreen(tester, setup.screen(), settle: false);

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(_email), findsNothing);
      expect(find.byKey(_logout), findsNothing);
      gate.complete(const Success(true));
      await tester.pumpAndSettle();
    });

    testWidgets('should_show_the_form_when_log_out_is_tapped', (tester) async {
      // Arrange
      final setup = _Setup(loggedIn: true);
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.byKey(_logout));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.logout.calls, hasLength(1));
      expect(find.byKey(_email), findsOneWidget);
      expect(find.byKey(_logout), findsNothing);
    });

    testWidgets('should_stay_on_the_account_when_log_out_fails', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(loggedIn: true);
      setup.logout.handler = (_) async =>
          const Failure(AppError.storageUnavailable());
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.byKey(_logout));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(_logout), findsOneWidget);
      expect(find.text('You are signed in.'), findsOneWidget);
      expect(find.textContaining('could not save'), findsOneWidget);
    });

    testWidgets('should_disable_the_button_when_a_log_out_is_running', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(loggedIn: true);
      final gate = Completer<Result<void, AppError>>();
      setup.logout.handler = (_) => gate.future;
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.byKey(_logout));
      await tester.pump();

      // Assert
      final button = tester.widget<FilledButton>(find.byKey(_logout));
      expect(button.onPressed, isNull);
      gate.complete(const Success(null));
      await tester.pumpAndSettle();
      expect(setup.logout.calls, hasLength(1));
    });

    testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(loggedIn: true);

      // Act
      await pumpScreen(tester, setup.screen(), locale: const Locale('es'));

      // Assert
      expect(find.text('Has iniciado sesión.'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });

    testWidgets('should_meet_the_touch_target_size_when_signed_in', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final setup = _Setup(loggedIn: true);

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  });

  group('register', () {
    testWidgets('should_show_the_username_field_when_register_is_chosen', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await _showRegister(tester);

      // Assert
      expect(find.byKey(_username), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('should_register_and_sign_in_when_the_form_is_valid', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _showRegister(tester);
      await _fillLogin(tester);
      await _type(tester, _username, 'ana_1');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(setup.register.calls.single.username, 'ana_1');
      expect(setup.register.calls.single.email, 'ana@hexablock.dev');
      expect(setup.login.calls, hasLength(1));
      expect(setup.signedIn, 1);
    });

    testWidgets('should_show_field_errors_when_username_and_password_are_bad', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _showRegister(tester);
      await _type(tester, _email, 'ana@hexablock.dev');
      await _type(tester, _username, 'a');
      await _type(tester, _password, 'short');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Use 3 to 20 characters'), findsOneWidget);
      expect(
        find.text('Use 8 to 72 bytes (accented letters count as 2)'),
        findsOneWidget,
      );
      expect(setup.register.calls, isEmpty);
    });

    testWidgets('should_show_the_character_error_when_username_has_spaces', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _showRegister(tester);
      await _fillLogin(tester);
      await _type(tester, _username, 'ana maria');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Only letters, numbers, _ and -'), findsOneWidget);
    });

    testWidgets('should_say_the_email_is_taken_when_the_server_says_so', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.register.handler = (_) async =>
          const Failure(AppError('email-taken', 'duplicate key value'));
      await pumpScreen(tester, setup.screen());
      await _showRegister(tester);
      await _fillLogin(tester);
      await _type(tester, _username, 'ana_1');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('That email is already registered.'), findsOneWidget);
      expect(find.textContaining('duplicate'), findsNothing);
      expect(setup.login.calls, isEmpty);
    });

    testWidgets('should_say_the_username_is_taken_when_the_server_says_so', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.register.handler = (_) async =>
          const Failure(AppError('username-taken', 'x'));
      await pumpScreen(tester, setup.screen());
      await _showRegister(tester);
      await _fillLogin(tester);
      await _type(tester, _username, 'ana_1');

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('That username is already taken.'), findsOneWidget);
    });
  });

  group('server errors', () {
    final cases = {
      'validation-failed':
          'The server did not accept these data. Check the fields.',
      'network-unavailable': 'No connection. Try again.',
      'offline': 'This build has no server.',
      'unauthenticated': 'Your session expired. Sign in again.',
    };
    for (final entry in cases.entries) {
      testWidgets('should_translate_${entry.key}_when_the_server_fails', (
        tester,
      ) async {
        // Arrange
        final setup = _Setup();
        setup.login.handler = (_) async =>
            Failure(AppError(entry.key, 'raw server text'));
        await pumpScreen(tester, setup.screen());
        await _fillLogin(tester);

        // Act
        await _tapSubmit(tester);

        // Assert
        expect(find.text(entry.value), findsOneWidget);
        expect(find.textContaining('raw server text'), findsNothing);
      });
    }

    testWidgets('should_hide_the_raw_message_when_the_code_is_unknown', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.login.handler = (_) async =>
          const Failure(AppError('internal', 'Database exploded at line 9'));
      await pumpScreen(tester, setup.screen());
      await _fillLogin(tester);

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(find.textContaining('Database'), findsNothing);
    });

    testWidgets('should_clear_the_failure_when_the_next_attempt_works', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.login.handler = (_) async =>
          const Failure(AppError('invalid-credentials', 'x'));
      await pumpScreen(tester, setup.screen());
      await _fillLogin(tester);
      await _tapSubmit(tester);
      setup.login.handler = (_) async => const Success(null);

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Wrong email or password.'), findsNothing);
      expect(setup.signedIn, 1);
    });
  });

  group('state', () {
    testWidgets('should_disable_the_button_when_a_request_is_running', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      final gate = Completer<Result<void, AppError>>();
      setup.login.handler = (_) => gate.future;
      await pumpScreen(tester, setup.screen());
      await _fillLogin(tester);

      // Act
      await tester.tap(find.byKey(_submit));
      await tester.pump();

      // Assert
      final button = tester.widget<FilledButton>(find.byKey(_submit));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete(const Success(null));
      await tester.pumpAndSettle();
      expect(setup.login.calls, hasLength(1));
    });

    testWidgets('should_hide_old_field_errors_when_the_mode_changes', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await _tapSubmit(tester);

      // Act
      await _showRegister(tester);

      // Assert
      expect(find.text('This field is required'), findsNothing);
    });
  });

  group('languages and layout', () {
    testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen(), locale: const Locale('es'));

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Cuenta'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Este campo es obligatorio'), findsNWidgets(2));
    });

    testWidgets('should_translate_server_errors_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.login.handler = (_) async =>
          const Failure(AppError('invalid-credentials', 'x'));
      await pumpScreen(tester, setup.screen(), locale: const Locale('es'));
      await _fillLogin(tester);

      // Act
      await _tapSubmit(tester);

      // Assert
      expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('es')]) {
      testWidgets(
        'should_not_overflow_when_every_error_is_shown_in_${locale.languageCode}',
        (tester) async {
          // Arrange
          final setup = _Setup();
          await pumpScreen(tester, setup.screen(), locale: locale);
          await _showRegister(
            tester,
            label: locale.languageCode == 'es' ? 'Registrarse' : 'Register',
          );
          await _type(tester, _email, 'x');
          await _type(tester, _username, 'a b');
          await _type(tester, _password, 'x');

          // Act
          await _tapSubmit(tester);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should_meet_the_touch_target_size_when_the_form_is_shown', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  });
}
