import 'package:flutter/material.dart';

/// Warna di luar [ColorScheme]: arah mutasi, panel gelap, dan lencana kategori.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.incoming,
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.greenBean,
    required this.onGreenBean,
    required this.roastedBean,
    required this.onRoastedBean,
  });

  static const _light = AppColors(
    incoming: Color(0xFF3E6B34),
    hero: Color(0xFF3F2A1F),
    onHero: Color(0xFFFBF3EA),
    onHeroMuted: Color(0xFFD9C4B2),
    greenBean: Color(0xFFE6EBDD),
    onGreenBean: Color(0xFF47572F),
    roastedBean: Color(0xFFF4E3D3),
    onRoastedBean: Color(0xFF8A4A1A),
  );

  static const _dark = AppColors(
    incoming: Color(0xFFA9D697),
    hero: Color(0xFF3D2B1F),
    onHero: Color(0xFFFBF3EA),
    onHeroMuted: Color(0xFFD9C4B2),
    greenBean: Color(0xFF2C3524),
    onGreenBean: Color(0xFFC5D6A8),
    roastedBean: Color(0xFF43301F),
    onRoastedBean: Color(0xFFF0C49A),
  );

  final Color incoming;
  final Color hero;
  final Color onHero;
  final Color onHeroMuted;
  final Color greenBean;
  final Color onGreenBean;
  final Color roastedBean;
  final Color onRoastedBean;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

abstract final class AppTheme {
  static const radius = 20.0;

  static final light = _build(
    const ColorScheme.light(
      primary: Color(0xFF9A5520),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFF4E3D3),
      onPrimaryContainer: Color(0xFF3F2A1F),
      secondary: Color(0xFF6F4E37),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFF4E3D3),
      onSecondaryContainer: Color(0xFF3F2A1F),
      tertiaryContainer: Color(0xFFFBE7B5),
      onTertiaryContainer: Color(0xFF4A3500),
      error: Color(0xFFA33A24),
      onError: Color(0xFFFFFFFF),
      surface: Color(0xFFF7F4F0),
      onSurface: Color(0xFF2B1E17),
      onSurfaceVariant: Color(0xFF6B5A50),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFFFFFFF),
      surfaceContainerHigh: Color(0xFFFFFDFB),
      surfaceContainerHighest: Color(0xFFEFE8E0),
      outline: Color(0xFF8C7A6E),
      outlineVariant: Color(0xFFE4DAD0),
      inverseSurface: Color(0xFF3F2A1F),
      onInverseSurface: Color(0xFFFBF3EA),
      inversePrimary: Color(0xFFF0B785),
    ),
    AppColors._light,
  );

  static final dark = _build(
    const ColorScheme.dark(
      primary: Color(0xFFE8A66B),
      onPrimary: Color(0xFF3A1E08),
      primaryContainer: Color(0xFF4A3424),
      onPrimaryContainer: Color(0xFFF7DFCB),
      secondary: Color(0xFFD9C4B2),
      onSecondary: Color(0xFF2B1E17),
      secondaryContainer: Color(0xFF4A3424),
      onSecondaryContainer: Color(0xFFF7DFCB),
      tertiaryContainer: Color(0xFF4F3D0E),
      onTertiaryContainer: Color(0xFFFBE7B5),
      error: Color(0xFFF2937A),
      onError: Color(0xFF3F0D02),
      surface: Color(0xFF17120F),
      onSurface: Color(0xFFF3E9DF),
      onSurfaceVariant: Color(0xFFC2B0A1),
      surfaceContainerLowest: Color(0xFF231C17),
      surfaceContainerLow: Color(0xFF231C17),
      surfaceContainer: Color(0xFF231C17),
      surfaceContainerHigh: Color(0xFF2C231D),
      surfaceContainerHighest: Color(0xFF382E27),
      outline: Color(0xFF9C8A7C),
      outlineVariant: Color(0xFF3D332C),
      inverseSurface: Color(0xFFF3E9DF),
      onInverseSurface: Color(0xFF2B1E17),
      inversePrimary: Color(0xFF9A5520),
    ),
    AppColors._dark,
  );

  static ThemeData _build(ColorScheme scheme, AppColors colors) {
    final base = ThemeData(colorScheme: scheme, fontFamily: 'PlusJakartaSans');
    final text = base.textTheme;
    final card = scheme.surfaceContainerLowest;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const buttonText = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      extensions: [colors],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: shape,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.titleMedium?.copyWith(
          fontFamily: 'PlusJakartaSans',
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: text.bodySmall?.copyWith(
          fontFamily: 'PlusJakartaSans',
          color: scheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: field(scheme.outlineVariant),
        enabledBorder: field(scheme.outlineVariant),
        disabledBorder: field(scheme.outlineVariant),
        focusedBorder: field(scheme.primary, 2),
        errorBorder: field(scheme.error),
        focusedErrorBorder: field(scheme.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: card,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
        extendedTextStyle: buttonText,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: shape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
      ),
    );
  }
}
