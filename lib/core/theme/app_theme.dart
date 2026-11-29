import 'package:flutter/material.dart';

import '../brand/brand.dart';
import 'knect_tokens.dart';

/// Knect Material theme.
///
/// Style rules: flat surfaces separated by tone instead of outlines, soft
/// filled inputs, one filled primary action per view, pill-shaped selection
/// controls, and 24 dp-rounded dialogs and sheets.
abstract final class AppTheme {
  static const _lightSurface = Color(0xFFF6F7F9);
  static const _darkSurface = Color(0xFF141619);

  static ThemeData get light => _build(
        ColorScheme.fromSeed(
          seedColor: BrandColors.primaryViolet,
          brightness: Brightness.light,
          surface: _lightSurface,
        ).copyWith(
          // #583CCD keeps white button text above 4.5:1; #7D5CF5 does not.
          primary: BrandColors.secondaryViolet,
          onPrimary: Colors.white,
          primaryContainer: BrandColors.offWhite,
          onPrimaryContainer: BrandColors.deepViolet,
          secondaryContainer: BrandColors.offWhite,
          onSecondaryContainer: BrandColors.deepViolet,
          onSurface: const Color(0xFF20242A),
          onSurfaceVariant: const Color(0xFF616A76),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFFAFBFC),
          surfaceContainer: const Color(0xFFF1F3F5),
          surfaceContainerHigh: const Color(0xFFEAEDF1),
          surfaceContainerHighest: const Color(0xFFE1E5EA),
          outlineVariant: const Color(0xFFDCE1E7),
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
          primaryContainer: const Color(0xFF2A1F5C),
          onSurface: const Color(0xFFEFF1F4),
          onSurfaceVariant: const Color(0xFFADB5C1),
          onPrimaryContainer: BrandColors.offWhite,
          secondaryContainer: const Color(0xFF2A1F5C),
          onSecondaryContainer: BrandColors.offWhite,
          surfaceContainerLowest: const Color(0xFF1C1F24),
          surfaceContainerLow: const Color(0xFF20242A),
          surfaceContainer: const Color(0xFF272B32),
          surfaceContainerHigh: const Color(0xFF30353D),
          surfaceContainerHighest: const Color(0xFF3A404A),
          outlineVariant: const Color(0xFF414852),
        ),
      );

  static ThemeData _build(ColorScheme colors) {
    final field = BorderRadius.circular(KnectRadius.field);
    final control = BorderRadius.circular(KnectRadius.control);
    final light = colors.brightness == Brightness.light;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: field,
          borderSide: BorderSide(color: color, width: width),
        );
    const font = KnectTypography.fontFamily;
    final textTheme = KnectTypography.textTheme.apply(
      fontFamily: font,
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: font,
      textTheme: textTheme,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: font,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        hoverColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(color: colors.onSurfaceVariant),
        floatingLabelStyle:
            WidgetStateTextStyle.resolveWith((states) => TextStyle(
                color: states.contains(WidgetState.error)
                    ? colors.error
                    : states.contains(WidgetState.focused)
                        ? colors.primary
                        : colors.onSurfaceVariant)),
        hintStyle: TextStyle(color: colors.onSurfaceVariant),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        border: border(colors.outlineVariant),
        enabledBorder: border(colors.outlineVariant),
        focusedBorder: border(colors.primary, 1.5),
        errorBorder: border(colors.error),
        focusedErrorBorder: border(colors.error, 1.5),
        disabledBorder: border(colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          elevation: 0,
          textStyle: const TextStyle(
              fontFamily: font, fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: colors.onSurface,
          side: BorderSide(color: colors.outlineVariant),
          backgroundColor: colors.surfaceContainerLowest,
          textStyle: const TextStyle(
              fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
            fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: control),
      )),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        extendedTextStyle: const TextStyle(
            fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.card)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
          side: const WidgetStatePropertyAll(BorderSide.none),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KnectRadius.pill))),
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? colors.primary
                  : colors.surfaceContainerHigh),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? colors.onPrimary
                  : colors.onSurfaceVariant),
          textStyle: const WidgetStatePropertyAll(TextStyle(
              fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600)),
        ),
        selectedIcon: const SizedBox.shrink(),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.card),
          // Light mode separates cards from the tinted page by tone; dark
          // mode needs a hairline because the tones sit closer together.
          side: light
              ? BorderSide.none
              : BorderSide(color: colors.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.sheet)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor:
            light ? BrandColors.ink : colors.surfaceContainerHighest,
        contentTextStyle: TextStyle(
            fontFamily: font,
            fontSize: 14,
            color: light ? Colors.white : colors.onSurface),
        actionTextColor: light ? BrandColors.softLilac : colors.primary,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.control)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: colors.outlineVariant,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(KnectRadius.sheet))),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.sheet)),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.sheet)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.pill)),
        side: BorderSide.none,
        backgroundColor: colors.surfaceContainerHigh,
        selectedColor: colors.primary,
        secondarySelectedColor: colors.primary,
        checkmarkColor: colors.onPrimary,
        labelStyle:
            TextStyle(fontFamily: font, color: colors.onSurface, fontSize: 13),
        secondaryLabelStyle:
            TextStyle(fontFamily: font, color: colors.onPrimary, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      ),
      dividerTheme: DividerThemeData(
          color: colors.outlineVariant, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        iconColor: colors.onSurfaceVariant,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle:
            textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.primary,
        unselectedLabelColor: colors.onSurfaceVariant,
        indicatorColor: colors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: colors.outlineVariant,
        labelStyle: const TextStyle(
            fontFamily: font, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
            fontFamily: font, fontSize: 14, fontWeight: FontWeight.w500),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHigh,
        circularTrackColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnectRadius.pill)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.onSurfaceVariant)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontFamily: font,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.onSurfaceVariant)),
      ),
    );
  }
}
