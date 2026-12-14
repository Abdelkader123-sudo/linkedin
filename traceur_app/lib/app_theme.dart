import 'package:flutter/material.dart';

import 'theme_controller.dart';

@immutable
class FermePalette extends ThemeExtension<FermePalette> {
  const FermePalette({
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.primary,
    required this.primaryDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.error,
    required this.warning,
  });

  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color primary;
  final Color primaryDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color error;
  final Color warning;

  static const clair = FermePalette(
    background: Color(0xFFF3F0E8),
    surface: Color(0xFFFFFEFB),
    surfaceSecondary: Color(0xFFF6F9F6),
    primary: Color(0xFF16845A),
    primaryDark: Color(0xFF145A3A),
    textPrimary: Color(0xFF244536),
    textSecondary: Color(0xFF718096),
    border: Color(0xFFE2EBE5),
    error: Color(0xFFD94B50),
    warning: Color(0xFFA8792E),
  );

  static const sombre = FermePalette(
    background: Color(0xFF142B23),
    surface: Color(0xFF1D382D),
    surfaceSecondary: Color(0xFF29483A),
    primary: Color(0xFF38B982),
    primaryDark: Color(0xFF205A42),
    textPrimary: Color(0xFFE8F0E9),
    textSecondary: Color(0xFFA9BDB0),
    border: Color(0xFF385647),
    error: Color(0xFFE56B6F),
    warning: Color(0xFFE7B85C),
  );

  static FermePalette of(BuildContext context) {
    final extension = Theme.of(context).extension<FermePalette>();
    if (extension != null) return extension;
    return Theme.of(context).brightness == Brightness.dark ? sombre : clair;
  }

  @override
  FermePalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSecondary,
    Color? primary,
    Color? primaryDark,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? error,
    Color? warning,
  }) {
    return FermePalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      error: error ?? this.error,
      warning: warning ?? this.warning,
    );
  }

  @override
  FermePalette lerp(covariant FermePalette? other, double t) {
    if (other == null) return this;
    return FermePalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSecondary: Color.lerp(
        surfaceSecondary,
        other.surfaceSecondary,
        t,
      )!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

abstract final class FermeTheme {
  static Color adapte({required Color clair, required Color sombre}) =>
      appThemeController.value == ThemeMode.dark ? sombre : clair;

  static final ThemeData clair = ThemeData(
    colorSchemeSeed: Colors.green,
    brightness: Brightness.light,
    scaffoldBackgroundColor: FermePalette.clair.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFF3F0E8),
      surfaceTintColor: Colors.transparent,
    ),
    useMaterial3: true,
  ).copyWith(extensions: const [FermePalette.clair]);

  static final ThemeData sombre = _themeSombre();

  static ThemeData _themeSombre() {
    const palette = FermePalette.sombre;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: palette.primary,
          onPrimary: palette.background,
          primaryContainer: palette.primaryDark,
          onPrimaryContainer: palette.textPrimary,
          secondary: palette.primary,
          onSecondary: palette.background,
          secondaryContainer: palette.surfaceSecondary,
          onSecondaryContainer: palette.textPrimary,
          surface: palette.surface,
          onSurface: palette.textPrimary,
          surfaceContainerHighest: palette.surfaceSecondary,
          onSurfaceVariant: palette.textSecondary,
          outline: palette.border,
          outlineVariant: palette.border,
          error: palette.error,
          onError: palette.background,
        );

    return ThemeData(
      colorScheme: scheme,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.surface,
      cardColor: palette.surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF142B23),
        foregroundColor: Color(0xFFE8F0E9),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF1D382D),
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Color(0xFF1D382D),
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF1D382D),
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Color(0xFF1D382D),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Color(0xFF1D382D),
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceSecondary,
        hintStyle: const TextStyle(color: Color(0xFFA9BDB0)),
        labelStyle: const TextStyle(color: Color(0xFFA9BDB0)),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF385647)),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF38B982), width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE56B6F)),
          borderRadius: BorderRadius.circular(14),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE56B6F), width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF385647)),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF29483A),
        contentTextStyle: TextStyle(color: Color(0xFFE8F0E9)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF38B982),
        foregroundColor: Color(0xFF142B23),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFF142B23),
        indicatorColor: Color(0xFF29483A),
        iconTheme: WidgetStatePropertyAll(
          IconThemeData(color: Color(0xFFA9BDB0)),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: Color(0xFFA9BDB0)),
        ),
      ),
      useMaterial3: true,
    ).copyWith(extensions: const [palette]);
  }
}
