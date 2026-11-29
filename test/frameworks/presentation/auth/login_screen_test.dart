import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/auth/login_view_model.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_auth_gateway.dart';
import 'package:hexablock_app/frameworks/presentation/auth/login_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

Future<LoginViewModel> _pumpAuth(
  WidgetTester tester, {
  void Function(String username)? onAuthenticated,
}) async {
  final viewModel = LoginViewModel(gateway: const FakeAuthGateway());
  await pumpScreen(
    tester,
    LoginScreen(
      viewModel: viewModel,
      onAuthenticated: onAuthenticated ?? (_) {},
    ),
  );
  return viewModel;
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('auth-submit')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should_show_field_errors_when_empty_form_is_sent', (
    tester,
  ) async {
    // Arrange
    await _pumpAuth(tester);

    // Act
    await _submit(tester);

    // Assert
    expect(find.text('Este campo es obligatorio'), findsNWidgets(2));
  });

  testWidgets('should_ask_for_username_when_register_mode_is_chosen', (
    tester,
  ) async {
    // Arrange
    await _pumpAuth(tester);

    // Act
    await tester.tap(find.text('Registrarse'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(const ValueKey('auth-username')), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
  });

  testWidgets('should_report_user_when_sign_in_succeeds', (tester) async {
    // Arrange
    String? signedIn;
    await _pumpAuth(tester, onAuthenticated: (user) => signedIn = user);
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'ana@hexablock.dev',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'secret-123',
    );

    // Act
    await _submit(tester);

    // Assert
    expect(signedIn, 'ana');
  });

  testWidgets('should_show_server_error_when_password_is_wrong', (
    tester,
  ) async {
    // Arrange
    await _pumpAuth(tester);
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'ana@hexablock.dev',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      FakeAuthGateway.wrongPassword,
    );

    // Act
    await _submit(tester);

    // Assert
    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });
}
