import 'package:flutter/material.dart';

import '../brand/brand.dart';
import 'knect_tokens.dart';

abstract final class AppTheme {
  static const _lightSurface = Color(0xFFF8F7FC);
  static const _darkSurface = Color(0xFF0F0B1E);

  static ThemeData get light => _build(
        ColorScheme.fromSeed(
          seedColor: BrandColors.primaryViolet,
          brightness: Brightness.light,
          surface: _lightSurface,
        ).copyWith(
          // #583CCD keeps white button text above 4.5:1; #7D5CF5 does not.
          primary: BrandColors.secondaryViolet,
          onPrimary: Colors.white,
          primaryContainer: BrandColors.lightLilac,
          onPrimaryContainer: BrandColors.darkPurple,
          onSurface: BrandColors.ink,
        ),
      );

  static ThemeData get dark => _build(
        ColorScheme.fromSeed(
          seedColor: BrandColors.primaryViolet,
          brightness: Brightness.dark,
          surface: _darkSurface,
        ).copyWith(
          primary: BrandColors.softLilac,
          onPrimary: BrandColors.darkPurple,
          primaryContainer: BrandColors.deepViolet,
          onPrimaryContainer: BrandColors.offWhite,
        ),
      );

  static ThemeData _build(ColorScheme colors) {
    final radius = BorderRadius.circular(KnectRadius.field);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: KnectTypography.fontFamily,
      textTheme: KnectTypography.textTheme.apply(
        fontFamily: KnectTypography.fontFamily,
        bodyColor: colors.onSurface,
        displayColor: colors.onSurface,
      ),
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: KnectTypography.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: colors.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(colors.outlineVariant),
        enabledBorder: border(colors.outlineVariant),
        focusedBorder: border(colors.primary, 2),
        errorBorder: border(colors.error),
        focusedErrorBorder: border(colors.error, 2),
        disabledBorder: border(colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.card),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
      )),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        showDragHandle: true,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(KnectRadius.sheet))),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
        labelStyle: TextStyle(color: colors.onSurface, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
          color: colors.outlineVariant, thickness: 1, space: 1),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: colors.surfaceContainerLowest,
        indicatorColor: colors.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontFamily: KnectTypography.fontFamily,
            fontSize: 12,
            color: colors.onSurface)),
      ),
    );
  }
}
