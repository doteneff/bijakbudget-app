import 'package:flutter/material.dart';

/// Ink on pale grey, with one iridescent gradient reserved for the budget and for "record".
/// Red is reserved for overspending and destructive actions.
extension MoneyColors on ColorScheme {
  bool get _light => brightness == Brightness.light;

  Color get income =>
      _light ? const Color(0xFF4A6CF0) : const Color(0xFF6E8BFF);
  Color get expense =>
      _light ? const Color(0xFFE0529C) : const Color(0xFFE565A8);

  Color get incomeTile =>
      _light ? const Color(0xFFDDE6FD) : const Color(0xFF222B47);
  Color get expenseTile =>
      _light ? const Color(0xFFF9DDEC) : const Color(0xFF41233A);

  /// Cards on the coloured page background.
  Color get pane => surfaceContainerLow.withValues(alpha: _light ? 0.78 : 0.72);

  /// Text on the gradient, in both themes.
  Color get auraInk => const Color(0xFF17121F);

  /// Base of the dark cards, dark in both themes.
  Color get dock => _light ? const Color(0xFF121116) : const Color(0xFF2A2831);

  Color category(String? icon) {
    final hue = _categoryHues[icon] ?? _categoryHues['other']!;
    return _light ? hue : Color.lerp(hue, Colors.white, 0.35)!;
  }
}

/// The unadjusted hue, for surfaces that carry white text in both themes.
Color assetHue(String icon) => _categoryHues[icon] ?? _categoryHues['other']!;

const _categoryHues = <String, Color>{
  'food': Color(0xFFD6497F),
  'transport': Color(0xFF3F63E0),
  'bills': Color(0xFFB0691A),
  'shopping': Color(0xFF8A56D6),
  'health': Color(0xFF16868A),
  'fun': Color(0xFFD0562B),
  'education': Color(0xFF4F8330),
  'home': Color(0xFF586A85),
  'salary': Color(0xFF4A6CF0),
  'other': Color(0xFF7A7285),
};

class AppTheme {
  AppTheme._();

  static final light = _build(const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF121116),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF121116),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE4DDFB),
    onSecondaryContainer: Color(0xFF2A1F52),
    error: Color(0xFFC0253C),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFF2F2F5),
    onSurface: Color(0xFF121116),
    onSurfaceVariant: Color(0xFF63616C),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainerHighest: Color(0xFFE5E4EA),
    outline: Color(0xFF8B8994),
    outlineVariant: Color(0xFFDDDCE3),
  ));

  static final dark = _build(const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF5F3FA),
    onPrimary: Color(0xFF121116),
    secondary: Color(0xFFF5F3FA),
    onSecondary: Color(0xFF121116),
    secondaryContainer: Color(0xFF37304F),
    onSecondaryContainer: Color(0xFFE4DDFB),
    error: Color(0xFFFF9AA5),
    onError: Color(0xFF4A0611),
    surface: Color(0xFF0E0D11),
    onSurface: Color(0xFFF5F3FA),
    onSurfaceVariant: Color(0xFFA9A6B3),
    surfaceContainerLow: Color(0xFF1B1A20),
    surfaceContainerHighest: Color(0xFF2C2A33),
    outline: Color(0xFF797683),
    outlineVariant: Color(0xFF33313B),
  ));

  static ThemeData _build(ColorScheme c) {
    const family = 'PlusJakartaSans';
    const radius = BorderRadius.all(Radius.circular(14));
    const buttonShape = StadiumBorder();
    const buttonSize = Size(64, 48);
    const buttonText = TextStyle(
        fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: color, width: width));

    return ThemeData(
      useMaterial3: true,
      fontFamily: family,
      // Material's default tracking is tuned for Roboto and reads loose in this typeface.
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 15, letterSpacing: -0.1),
        bodyMedium: TextStyle(fontSize: 13.5, letterSpacing: 0),
        bodySmall: TextStyle(letterSpacing: 0),
        labelLarge: TextStyle(letterSpacing: 0),
      ),
      colorScheme: c,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      }),
      scaffoldBackgroundColor: c.surface,
      iconTheme: IconThemeData(size: 21, color: c.onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 58,
        titleTextStyle: TextStyle(
            fontFamily: family,
            color: c.onSurface,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5),
      ),
      dividerTheme:
          DividerThemeData(color: c.outlineVariant, thickness: 1, space: 1),
      listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 20)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: border(Colors.transparent),
        enabledBorder: border(c.outlineVariant),
        disabledBorder: border(c.outlineVariant),
        focusedBorder: border(c.primary, 1.4),
        errorBorder: border(c.error),
        focusedErrorBorder: border(c.error, 1.4),
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              shape: buttonShape,
              minimumSize: buttonSize,
              textStyle: buttonText)),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              shape: buttonShape,
              minimumSize: buttonSize,
              textStyle: buttonText,
              backgroundColor: c.surfaceContainerLow,
              side: BorderSide(color: c.outlineVariant))),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              textStyle: buttonText.copyWith(fontSize: 13.5))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 0,
        shape: const CircleBorder(),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dialogTheme: DialogThemeData(
          backgroundColor: c.surfaceContainerLow,
          surfaceTintColor: Colors.transparent),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
