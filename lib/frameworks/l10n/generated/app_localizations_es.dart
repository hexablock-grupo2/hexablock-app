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
  String get welcomeSubtitle =>
      'Cuatro juegos de puzles hexagonales en un mismo tablero.';

  @override
  String get welcomeStart => 'Entrar a jugar';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonLoading => 'Cargando';

  @override
  String get homeSettingsTooltip => 'Ajustes';

  @override
  String get homeLeaderboardTooltip => 'Clasificación';

  @override
  String get homeAccountTooltip => 'Cuenta';

  @override
  String get homeEmpty => 'No hay juegos disponibles.';

  @override
  String get homePlay => 'Jugar';

  @override
  String get homeContinue => 'Continuar';

  @override
  String get homeNewGame => 'Nueva partida';

  @override
  String get homeStartNew => 'Empezar de nuevo';

  @override
  String get homeSavedUnreadable => 'No se pudo leer la partida guardada.';

  @override
  String get homeSyncing => 'Sincronizando el progreso';

  @override
  String get replaceSavedTitle => '¿Reemplazar la partida guardada?';

  @override
  String get replaceSavedBody =>
      'Empezar una partida nueva borra la que guardaste.';

  @override
  String get replaceSavedConfirm => 'Reemplazar';

  @override
  String get variantHexaLinesTitle => 'HEXA LINES';

  @override
  String get variantHexaLinesHint =>
      'Coloca piezas y completa líneas en 3 ejes';

  @override
  String get variantHexaFitTitle => 'HEXA FIT';

  @override
  String get variantHexaFitHint =>
      'Encaja todas las piezas en la figura cerrada';

  @override
  String get variantHexaSortTitle => 'HEXA SORT';

  @override
  String get variantHexaSortHint =>
      'Apila fichas y fusiona pilas del mismo color';

  @override
  String get variantHexaMergeTitle => 'HEXA MERGE';

  @override
  String get variantHexaMergeHint =>
      'Desliza en 6 direcciones y fusiona números iguales';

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
  String levelSelectProgressNoStars(int completed, int total) {
    return '$completed/$total COMPLETADOS';
  }

  @override
  String levelTileLabel(int number) {
    return 'Nivel $number';
  }

  @override
  String levelTileLabelStars(int number, int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrellas',
      one: '1 estrella',
      zero: 'sin estrellas',
    );
    return 'Nivel $number, $_temp0';
  }

  @override
  String levelLockedLabel(int number) {
    return 'Nivel $number bloqueado';
  }

  @override
  String get levelLoadError => 'No se pudieron cargar los niveles.';

  @override
  String get levelSelectEmpty => 'Todavía no hay niveles.';

  @override
  String get statScore => 'PUNTOS';

  @override
  String get statMoves => 'MOVIMIENTOS';

  @override
  String get statTime => 'TIEMPO';

  @override
  String get statPieces => 'PIEZAS';

  @override
  String get statGoals => 'METAS';

  @override
  String get statStreak => 'RACHA';

  @override
  String get trayPieces => 'PIEZAS';

  @override
  String get trayNextStack => 'SIGUIENTE PILA';

  @override
  String messagePointsGained(int points) {
    return '+$points PUNTOS';
  }

  @override
  String get gameUndo => 'Deshacer';

  @override
  String get gameRedo => 'Rehacer';

  @override
  String get gamePause => 'Pausa';

  @override
  String get gameRotateClockwise => 'Girar en sentido horario';

  @override
  String get gameRotateCounterclockwise => 'Girar en sentido antihorario';

  @override
  String gameTrayPieceLabel(int number) {
    return 'Pieza $number';
  }

  @override
  String get gameBoardLabel => 'Tablero de juego';

  @override
  String get gameLoadError => 'No se pudo cargar la partida.';

  @override
  String get gameMoveRejected => 'Ese movimiento no está permitido.';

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
  String resultStarsLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrellas',
      one: '1 estrella',
      zero: 'Sin estrellas',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsLanguageSection => 'IDIOMA';

  @override
  String get settingsLanguageSystem => 'Automático';

  @override
  String get languageEs => 'Español';

  @override
  String get languageEn => 'English';

  @override
  String get settingsAudioSection => 'SONIDO';

  @override
  String get settingsMuteSound => 'Silenciar efectos de sonido';

  @override
  String get settingsMuteMusic => 'Silenciar música';

  @override
  String get settingsSoundVolume => 'Volumen de los sonidos';

  @override
  String get settingsMusicVolume => 'Volumen de la música';

  @override
  String get settingsMusicTrack => 'Música de fondo';

  @override
  String get musicTrackGuitar => 'Guitarra';

  @override
  String get musicTrackUkulele => 'Ukelele';

  @override
  String get musicTrackPiano => 'Piano';

  @override
  String get settingsThemeSection => 'TEMA';

  @override
  String themeName(String theme) {
    String _temp0 = intl.Intl.selectLogic(theme, {
      'default': 'Modo oscuro',
      'light': 'Modo claro',
      'paper': 'Papel',
      'neon': 'Neón',
      'candy': 'Caramelo',
      'pixel': 'Píxel',
      'other': '$theme',
    });
    return '$_temp0';
  }

  @override
  String themeUnlockedAlert(String theme) {
    return '¡Tema desbloqueado: $theme! Ya puedes elegirlo en Ajustes.';
  }

  @override
  String themeUnlockLevels(String game, int current, int target) {
    return '$game: $current/$target niveles';
  }

  @override
  String themeUnlockScore(String game, int current, int target) {
    return '$game: $current/$target pts';
  }

  @override
  String themeLockedTooltip(String theme) {
    return '$theme (bloqueado)';
  }

  @override
  String get settingsResetProgress => 'Borrar el progreso de este dispositivo';

  @override
  String get settingsResetNote =>
      'Si has iniciado sesión, la próxima sincronización recupera el progreso de tu cuenta.';

  @override
  String get settingsResetButton => 'Borrar';

  @override
  String settingsResetGameLabel(String game) {
    return 'Borrar el progreso de $game';
  }

  @override
  String settingsResetConfirmTitle(String game) {
    return '¿Borrar $game?';
  }

  @override
  String settingsResetConfirmBody(String game) {
    return 'Esto borra tu progreso en $game en este dispositivo. Si has iniciado sesión, la próxima sincronización recupera el progreso de tu cuenta.';
  }

  @override
  String get settingsResetDone => 'Progreso borrado.';

  @override
  String get settingsOfflineNote =>
      'Esta versión no usa servidor: tu progreso se queda en este dispositivo.';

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
  String get authSubmitLogin => 'Iniciar sesión';

  @override
  String get authSubmitRegister => 'Crear cuenta';

  @override
  String get authSignedIn => 'Has iniciado sesión.';

  @override
  String get authLogout => 'Cerrar sesión';

  @override
  String get authLogoutNote =>
      'Al cerrar sesión, tu progreso se queda en este dispositivo.';

  @override
  String get authInvalidCredentials => 'Correo o contraseña incorrectos.';

  @override
  String get authEmailTaken => 'Ese correo ya está registrado.';

  @override
  String get authUsernameTaken => 'Ese nombre de usuario ya está en uso.';

  @override
  String get authInvalidData =>
      'El servidor no aceptó estos datos. Revisa los campos.';

  @override
  String get errorRequired => 'Este campo es obligatorio';

  @override
  String get errorInvalidEmail => 'Introduce un correo válido';

  @override
  String errorUsernameLength(int min, int max) {
    return 'Usa de $min a $max caracteres';
  }

  @override
  String get errorUsernameCharacters => 'Solo letras, números, _ y -';

  @override
  String errorPasswordLength(int min, int max) {
    return 'Usa de $min a $max bytes (las letras con tilde cuentan como 2)';
  }

  @override
  String get errorNetwork => 'Sin conexión. Inténtalo de nuevo.';

  @override
  String get errorOffline => 'Esta versión no tiene servidor.';

  @override
  String get errorSessionExpired => 'Tu sesión caducó. Inicia sesión de nuevo.';

  @override
  String get errorStorage =>
      'El dispositivo no pudo guardar los datos. Libera espacio e inténtalo de nuevo.';

  @override
  String get errorUnreadable => 'No se pudieron leer los datos guardados.';

  @override
  String get errorNoSavedGame => 'No hay ninguna partida guardada.';

  @override
  String get errorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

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
  String get leaderboardEmpty => 'Todavía no hay puntuaciones.';

  @override
  String leaderboardPoints(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString pts';
  }

  @override
  String leaderboardStars(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString ★';
  }

  @override
  String get rejectPieceDoesNotFit => 'Esa pieza no cabe ahí.';

  @override
  String get rejectPieceUnavailable => 'Esa pieza no está disponible.';

  @override
  String get rejectPieceAlreadyPlaced => 'Esa pieza ya está en el tablero.';

  @override
  String get rejectPieceNotPlaced => 'Esa pieza no está en el tablero.';

  @override
  String get rejectCellOutsideBoard => 'Esa casilla está fuera del tablero.';

  @override
  String get rejectCellNotEmpty => 'Esa casilla ya está ocupada.';

  @override
  String get rejectNothingMoves => 'Nada se mueve en esa dirección.';

  @override
  String get rejectNothingToUndo => 'No hay nada que deshacer.';

  @override
  String get rejectNothingToRedo => 'No hay nada que rehacer.';

  @override
  String get rejectNoUndosLeft =>
      'No puedes deshacer más jugadas en esta partida.';

  @override
  String get rejectGamePaused => 'La partida está en pausa.';

  @override
  String get rejectGameFinished => 'La partida ha terminado.';

  @override
  String gameBoardSummary(int filled, int total) {
    return '$filled de $total casillas ocupadas';
  }
}
