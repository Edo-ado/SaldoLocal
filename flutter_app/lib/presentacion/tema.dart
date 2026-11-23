import 'package:flutter/material.dart';

/// Paleta de la primera versión de Saldo Local (WebView).
const moradoSaldo = Color(0xFF6639BD);
const fondoSaldo = Color(0xFFF8F6FC);
const lineaSaldo = Color(0xFFE6DFEF);
const apagadoSaldo = Color(0xFF706781);
const rosaSaldo = Color(0xFFB62C53);
const mentaSaldo = Color(0xFF087464);
const tintaSaldo = Color(0xFF29213C);

ThemeData temaSaldo() {
  final colores =
      ColorScheme.fromSeed(
        seedColor: moradoSaldo,
        brightness: Brightness.light,
      ).copyWith(
        primary: moradoSaldo,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFECE2FF),
        onPrimaryContainer: const Color(0xFF532B91),
        secondaryContainer: const Color(0xFFD4F5EB),
        onSecondaryContainer: mentaSaldo,
        tertiaryContainer: const Color(0xFFFFE1E8),
        onTertiaryContainer: rosaSaldo,
        surface: Colors.white,
        onSurface: tintaSaldo,
        onSurfaceVariant: apagadoSaldo,
        outline: const Color(0xFFD8CFE4),
        outlineVariant: lineaSaldo,
        error: rosaSaldo,
        errorContainer: const Color(0xFFFFE3EA),
        onErrorContainer: rosaSaldo,
      );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    scaffoldBackgroundColor: fondoSaldo,
    fontFamily: 'Roboto',
  );
  final campo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFD8CFE4)),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.white,
      foregroundColor: tintaSaldo,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: const Border(bottom: BorderSide(color: lineaSaldo)),
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: tintaSaldo,
        fontWeight: FontWeight.w800,
        fontSize: 18,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: const Color(0xFFEEE2FF),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: estados.contains(WidgetState.selected)
              ? moradoSaldo
              : apagadoSaldo,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: campo,
      enabledBorder: campo,
      focusedBorder: campo.copyWith(
        borderSide: const BorderSide(color: moradoSaldo, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFFFFDFF),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: lineaSaldo),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 46),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF532B91),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF532B91),
        side: const BorderSide(color: lineaSaldo),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
  );
}

Duration duracionInterfaz(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 240);
