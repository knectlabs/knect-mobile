import 'package:flutter/material.dart';

import '../brand/brand.dart';
import 'knect_tokens.dart';

/// Knect Material theme matching Knect.html 100% visually in light mode
/// while keeping accessible dark mode support.
abstract final class AppTheme {
  static const _lightSurface = KnectColors.background; // #F6F7FC
  static const _darkSurface = Color(0xFF141620);

  static ThemeData get light => _build(
        ColorScheme.fromSeed(
          seedColor: KnectColors.primary,
          brightness: Brightness.light,
          surface: _lightSurface,
        ).copyWith(
          primary: KnectColors.primary, // #5545DB
          onPrimary: Colors.white,
          primaryContainer: KnectColors.lilacSurface, // #EEEBFF
          onPrimaryContainer: BrandColors.deepViolet,
          secondaryContainer: KnectColors.lilacSurface,
          onSecondaryContainer: BrandColors.deepViolet,
          onSurface: KnectColors.textPrimary, // #171D39
          onSurfaceVariant: KnectColors.textSecondary, // #626D84
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFFAFBFD),
          surfaceContainer: KnectColors.background,
          surfaceContainerHigh: KnectColors.tabsTrack, // #E6E8F3
          surfaceContainerHighest: KnectColors.barTrack, // #E8E9F6
          outlineVariant: KnectColors.border, // #EBEDF5
          outline: KnectColors.fieldBorder, // #DEE1EF
          error: KnectColors.danger,
          errorContainer: KnectColors.dangerSurface,
        ),
      );

  static ThemeData get dark => _build(
        ColorScheme.fromSeed(
          seedColor: KnectColors.primary,
          brightness: Brightness.dark,
          surface: _darkSurface,
        ).copyWith(
          primary: const Color(0xFF8B7DFF),
          onPrimary: const Color(0xFF191246),
          primaryContainer: const Color(0xFF2B235A),
          onSurface: const Color(0xFFF1F3FA),
          onSurfaceVariant: const Color(0xFFA7B0C4),
          onPrimaryContainer: KnectColors.lilacSurface,
          secondaryContainer: const Color(0xFF2B235A),
          onSecondaryContainer: KnectColors.lilacSurface,
          surfaceContainerLowest: const Color(0xFF1C1F2B),
          surfaceContainerLow: const Color(0xFF212533),
          surfaceContainer: const Color(0xFF272B3B),
          surfaceContainerHigh: const Color(0xFF30364A),
          surfaceContainerHighest: const Color(0xFF3B4259),
          outlineVariant: const Color(0xFF343B50),
          outline: const Color(0xFF3F4760),
          error: const Color(0xFFFF7A93),
          errorContainer: const Color(0xFF4B1D2A),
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
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: colors.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        hoverColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        labelStyle: TextStyle(
          fontFamily: font,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: colors.onSurfaceVariant,
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            fontFamily: font,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.error)
                ? colors.error
                : states.contains(WidgetState.focused)
                    ? colors.primary
                    : colors.onSurfaceVariant,
          ),
        ),
        hintStyle: TextStyle(
          fontFamily: font,
          fontSize: 14,
          color: colors.onSurfaceVariant,
        ),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        border: border(light ? KnectColors.fieldBorder : colors.outline),
        enabledBorder: border(light ? KnectColors.fieldBorder : colors.outline),
        focusedBorder: border(colors.primary, 1.5),
        errorBorder: border(colors.error),
        focusedErrorBorder: border(colors.error, 1.5),
        disabledBorder: border(
          (light ? KnectColors.fieldBorder : colors.outline)
              .withValues(alpha: 0.55),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: font,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          foregroundColor: colors.primary,
          side: BorderSide(color: light ? KnectColors.border : colors.outline),
          backgroundColor: colors.surfaceContainerLowest,
          textStyle: const TextStyle(
            fontFamily: font,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: colors.primary,
          textStyle: const TextStyle(
            fontFamily: font,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        extendedTextStyle: const TextStyle(
          fontFamily: font,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.control),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 42)),
          side: const WidgetStatePropertyAll(BorderSide.none),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KnectRadius.tabItem),
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surfaceContainerLowest
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.primary
                : (light
                    ? KnectColors.tabsInactiveText
                    : colors.onSurfaceVariant),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: font,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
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
          borderRadius: BorderRadius.circular(KnectRadius.authCard),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor:
            light ? KnectColors.toastBg : colors.surfaceContainerHighest,
        contentTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 14,
          color: light ? Colors.white : colors.onSurface,
        ),
        actionTextColor: light ? KnectColors.mintDot : colors.primary,
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.field),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: light ? KnectColors.background : colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: light ? KnectColors.dragHandle : colors.outlineVariant,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(KnectRadius.sheet),
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.sheet),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.sheet),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.pill),
        ),
        side: BorderSide.none,
        backgroundColor:
            light ? KnectColors.slateBg : colors.surfaceContainerHigh,
        selectedColor: light ? KnectColors.purpleBg : colors.primaryContainer,
        secondarySelectedColor:
            light ? KnectColors.purpleBg : colors.primaryContainer,
        checkmarkColor: colors.primary,
        labelStyle: TextStyle(
          fontFamily: font,
          color: light ? KnectColors.slateFg : colors.onSurface,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: font,
          color: colors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 14,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        iconColor: colors.onSurfaceVariant,
        titleTextStyle: textTheme.titleSmall?.copyWith(color: colors.onSurface),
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
          fontFamily: font,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: font,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor:
            light ? KnectColors.barTrack : colors.surfaceContainerHigh,
        circularTrackColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KnectRadius.tabItem),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: font,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
