import 'package:material_ui/material_ui.dart';

abstract final class CakarGeometry {
  static const pagePadding = 16.0;
  static const cardPadding = 16.0;
  static const cardRadius = 16.0;
  static const controlRadius = 12.0;
  static const minimumTouchTarget = 48.0;
}

abstract final class CakarTheme {
  static InputDecoration amountDecoration(BuildContext context) =>
      InputDecoration(
        fillColor: Theme.of(context).colorScheme.surfaceContainer,
        floatingLabelAlignment: FloatingLabelAlignment.center,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: Theme.of(context).textTheme.bodyLarge,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 24,
        ),
      );

  static TextStyle amountEntry(BuildContext context) =>
      Theme.of(context).textTheme.displaySmall!
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static final light = _theme(
    brightness: Brightness.light,
    background: const Color(0xFFF7FAF9),
    scheme: const ColorScheme.light(
      primary: Color(0xFF222B2A),
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFF08745C),
      onSecondary: Color(0xFFFFFFFF),
      tertiary: Color(0xFF43D1AC),
      onTertiary: Color(0xFF162D2A),
      surface: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFECF7F3),
      onSurface: Color(0xFF162D2A),
      onSurfaceVariant: Color(0xFF526662),
      outline: Color(0xFF526662),
      outlineVariant: Color(0xFFDCE8E4),
      error: Color(0xFFB83F44),
      onError: Color(0xFFFFFFFF),
    ),
  );

  static final dark = _theme(
    brightness: Brightness.dark,
    background: const Color(0xFF111B1A),
    scheme: const ColorScheme.dark(
      primary: Color(0xFF43D1AC),
      onPrimary: Color(0xFF162D2A),
      secondary: Color(0xFF43D1AC),
      onSecondary: Color(0xFF162D2A),
      tertiary: Color(0xFF43D1AC),
      onTertiary: Color(0xFF162D2A),
      surface: Color(0xFF222B2A),
      surfaceContainer: Color(0xFF193933),
      onSurface: Color(0xFFECF7F3),
      onSurfaceVariant: Color(0xFFB7C9C3),
      outline: Color(0xFFB7C9C3),
      outlineVariant: Color(0xFF3A4C48),
      error: Color(0xFFFFB1B2),
      onError: Color(0xFF162D2A),
    ),
  );

  static ThemeData _theme({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
  }) {
    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(CakarGeometry.controlRadius),
      ),
    );
    final base = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'Inter',
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    return base.copyWith(
      textTheme: base.textTheme
          .copyWith(
            displaySmall: _heading(32, 40),
            headlineSmall: _heading(24, 32),
            titleLarge: _heading(20, 28),
            titleMedium: _heading(16, 24),
            bodyLarge: _body(16, 24),
            bodyMedium: _body(14, 20),
            bodySmall: _body(12, 16),
            labelLarge: _body(14, 20, bold: true),
          )
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
      dividerTheme: DividerThemeData(
        thickness: 1,
        space: 1,
        color: scheme.outlineVariant,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.secondary,
        titleTextStyle: _body(
          14,
          20,
          bold: true,
        ).copyWith(color: scheme.onSurface),
        subtitleTextStyle: _body(
          12,
          16,
        ).copyWith(color: scheme.onSurfaceVariant),
        horizontalTitleGap: 12,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.tertiary,
        foregroundColor: scheme.onTertiary,
        elevation: 1,
        shape: controlShape,
        extendedTextStyle: _body(14, 20, bold: true),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.surface,
        selectedColor: scheme.surfaceContainer,
        labelStyle: _body(12, 16, bold: true).copyWith(color: scheme.onSurface),
        side: BorderSide(color: scheme.outlineVariant),
        shape: controlShape,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(CakarGeometry.cardRadius),
          ),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: _heading(24, 32).copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.square(CakarGeometry.minimumTouchTarget),
          shape: controlShape,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.tertiary,
          foregroundColor: scheme.onTertiary,
          textStyle: _body(14, 20, bold: true),
          minimumSize: const Size.square(CakarGeometry.minimumTouchTarget),
          shape: controlShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CakarGeometry.controlRadius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: CakarGeometry.minimumTouchTarget,
          minHeight: CakarGeometry.minimumTouchTarget,
        ),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(CakarGeometry.controlRadius),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.secondary, width: 2),
          borderRadius: const BorderRadius.all(
            Radius.circular(CakarGeometry.controlRadius),
          ),
        ),
      ),
    );
  }

  static TextStyle _heading(double size, double line) => TextStyle(
    fontFamily: 'Manrope',
    fontWeight: FontWeight.w700,
    fontVariations: const [FontVariation('wght', 700)],
    fontSize: size,
    height: line / size,
  );

  static TextStyle _body(double size, double line, {bool bold = false}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontVariations: bold ? const [FontVariation('wght', 700)] : null,
        fontSize: size,
        height: line / size,
      );
}
