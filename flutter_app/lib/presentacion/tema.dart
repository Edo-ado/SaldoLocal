import 'package:flutter/material.dart';

ThemeData temaSaldo() {
  const fondo = Color(0xFFF7F7FC);
  final colores =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF8D7BCC),
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF58448E),
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFECE4FF),
        onPrimaryContainer: const Color(0xFF332253),
        secondaryContainer: const Color(0xFFDDF4EA),
        onSecondaryContainer: const Color(0xFF24493F),
        tertiaryContainer: const Color(0xFFFFE7DB),
        onTertiaryContainer: const Color(0xFF683B2D),
        surface: Colors.white,
        onSurface: const Color(0xFF272339),
        onSurfaceVariant: const Color(0xFF5B556A),
        outlineVariant: const Color(0xFFD7D1E2),
        error: const Color(0xFFA42943),
        errorContainer: const Color(0xFFFFE3E8),
        onErrorContainer: const Color(0xFF75172E),
      );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    scaffoldBackgroundColor: fondo,
  );
  final campo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: colores.outlineVariant),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: fondo,
      foregroundColor: colores.onSurface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: colores.onSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: fondo,
      border: campo,
      enabledBorder: campo,
      focusedBorder: campo.copyWith(
        borderSide: BorderSide(color: colores.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colores.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    cardTheme: CardThemeData(
      color: colores.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

Duration duracionInterfaz(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 240);
