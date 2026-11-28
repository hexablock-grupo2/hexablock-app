// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'HexaBlock Suite';

  @override
  String get homeSettingsTooltip => 'Ajustes';

  @override
  String get variantHintLines => 'Coloca piezas y completa líneas en 3 ejes';

  @override
  String get variantHintFit => 'Encaja todas las piezas en la figura cerrada';

  @override
  String get variantHintSort => 'Apila fichas y fusiona pilas del mismo color';

  @override
  String get variantHintMerge =>
      'Desliza en 6 direcciones y fusiona números iguales';

  @override
  String get homeLoadError => 'No se pudieron cargar los juegos.';

  @override
  String get homeRetry => 'Reintentar';

  @override
  String get comingSoon => 'Próximamente';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsLanguageSection => 'IDIOMA';

  @override
  String get settingsLanguageSystem => 'Automático';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsAudioSection => 'SONIDO';

  @override
  String get settingsMuteSound => 'Silenciar efectos de sonido';

  @override
  String get settingsMuteMusic => 'Silenciar música';

  @override
  String levelSelectProgress(
    int completed,
    int total,
    int stars,
    int maxStars,
  ) {
    return '$completed/$total COMPLETADOS · ★ $stars/$maxStars';
  }

  @override
  String levelLockedLabel(int number) {
    return 'Nivel $number bloqueado';
  }

  @override
  String get levelLoadError => 'No se pudieron cargar los niveles.';

  @override
  String get hudScore => 'PUNTOS';

  @override
  String get hudBest => 'MEJOR';

  @override
  String get hudLevel => 'NIVEL';

  @override
  String get hudPieces => 'PIEZAS';

  @override
  String get hudGoals => 'META';

  @override
  String get hudMoves => 'MOVIMIENTOS';

  @override
  String get gameTrayPieces => 'PIEZAS';

  @override
  String get gameTrayNextStack => 'SIGUIENTE PILA';

  @override
  String get gameTrayNextTiles => 'NUEVA FICHA ALEATORIA';

  @override
  String gameMessagePoints(int points) {
    return '+$points PUNTOS';
  }

  @override
  String get gameMessageGoal => 'PILA COMPLETA · +1 META';

  @override
  String get gameUndo => 'Deshacer';

  @override
  String get gameRedo => 'Rehacer';

  @override
  String get gamePause => 'Pausa';

  @override
  String get pauseTitle => 'PAUSA';

  @override
  String get pauseResume => 'Continuar';

  @override
  String get pauseRestart => 'Reiniciar';

  @override
  String get pauseExit => 'Salir al menú';

  @override
  String get resultVictory => '¡VICTORIA!';

  @override
  String get resultDefeat => 'DERROTA';

  @override
  String get resultNextLevel => 'Siguiente nivel';

  @override
  String get resultNewGame => 'Nueva partida';

  @override
  String get resultRetry => 'Reintentar';

  @override
  String get resultHome => 'Volver al inicio';

  @override
  String get authTitle => 'Cuenta';

  @override
  String get authLogin => 'Iniciar sesión';

  @override
  String get authRegister => 'Registrarse';

  @override
  String get authEmail => 'Correo electrónico';

  @override
  String get authUsername => 'Nombre de usuario';

  @override
  String get authPassword => 'Contraseña';

  @override
  String get authSubmitLogin => 'Entrar';

  @override
  String get authSubmitRegister => 'Crear cuenta';

  @override
  String get errorRequired => 'Este campo es obligatorio';

  @override
  String get errorInvalidEmail => 'Introduce un correo válido';

  @override
  String errorUsernameLength(int min, int max) {
    return 'Usa entre $min y $max caracteres';
  }

  @override
  String get errorUsernameCharacters => 'Solo letras, números y _';

  @override
  String errorPasswordTooShort(int min) {
    return 'Mínimo $min caracteres';
  }

  @override
  String get authInvalidCredentials => 'Correo o contraseña incorrectos.';

  @override
  String get authEmailTaken => 'Ese correo ya está registrado.';

  @override
  String get authNetwork => 'Sin conexión. Inténtalo de nuevo.';

  @override
  String authWelcome(String username) {
    return '¡Hola, $username!';
  }

  @override
  String get leaderboardTitle => 'Clasificación';

  @override
  String get leaderboardOverall => 'General';

  @override
  String leaderboardLevel(int number) {
    return 'Nivel $number';
  }

  @override
  String get leaderboardLoadError => 'No se pudo cargar la clasificación.';

  @override
  String get leaderboardEmpty => 'Aún no hay puntuaciones.';
}
