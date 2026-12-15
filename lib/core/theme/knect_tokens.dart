import 'package:flutter/material.dart';

/// Exact palette from Knect.html CSS variables and component tokens.
abstract final class KnectColors {
  // Core palette
  static const primary = Color(0xFF5545DB); // --p
  static const strongPrimary = Color(0xFF5545DB);
  static const lightPurple = Color(0xFF7C6DF7);
  static const lilac = Color(0xFFDFDCFF);
  static const lilacSurface = Color(0xFFEEEBFF);
  static const topLavender = Color(0xFFEFEFFF);

  static const background = Color(0xFFF6F7FC); // --bg
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF171D39);
  static const textSecondary = Color(0xFF626D84); // --m
  static const mutedText = Color(0xFF566078); // AA >= 4.5 on #EEEBFF
  static const border = Color(0xFFEBEDF5); // --l
  static const fieldBorder = Color(0xFFDEE1EF);
  static const tabsTrack = Color(0xFFE6E8F3);
  static const tabsInactiveText = Color(0xFF59627D);
  static const dragHandle = Color(0xFFD7DAEA);
  static const barTrack = Color(0xFFE8E9F6);
  static const avatarBg = Color(0xFFDFDCFF);
  static const avatarFg = Color(0xFF4635BF);
  static const badgeRed = Color(0xFFDF3759);
  static const mintDot = Color(0xFF79FFC5);
  static const toastBg = Color(0xFF191E3C);

  // Semantic tint pairs (matching Knect.html `colors` array)
  static const purpleFg = Color(0xFF5744D6);
  static const purpleBg = Color(0xFFEEEBFF);

  static const success = Color(0xFF087A68);
  static const successSurface = Color(0xFFDEF7EF);

  static const warning = Color(0xFFAB5A09);
  static const warningSurface = Color(0xFFFFF0D9);

  static const blueFg = Color(0xFF2864C9);
  static const blueBg = Color(0xFFE4EFFF);

  static const danger = Color(0xFFC43957);
  static const dangerSurface = Color(0xFFFFE7EE);

  static const slateFg = Color(0xFF52607C);
  static const slateBg = Color(0xFFEDF0F7);

  static const cameraBackdrop = Color(0xFF111827);

  /// Soft card elevation shadow from Knect.html (.card).
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x06253560),
      blurRadius: 12,
      offset: Offset(0, 3),
    ),
    BoxShadow(
      color: Color(0x08161F40),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  /// Elevated auth card shadow from Knect.html (.auth-card).
  static const List<BoxShadow> authCardShadow = [
    BoxShadow(
      color: Color(0x121D2552),
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
    BoxShadow(
      color: Color(0x08161F40),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  /// Bottom navigation / footer bar shadow from Knect.html (nav, .foot).
  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x081C2943),
      blurRadius: 20,
      offset: Offset(0, -3),
    ),
  ];
}

enum KnectTint {
  purple(KnectColors.purpleFg, KnectColors.purpleBg),
  green(KnectColors.success, KnectColors.successSurface),
  amber(KnectColors.warning, KnectColors.warningSurface),
  blue(KnectColors.blueFg, KnectColors.blueBg),
  rose(KnectColors.danger, KnectColors.dangerSurface),
  slate(KnectColors.slateFg, KnectColors.slateBg);

  const KnectTint(this.foreground, this.background);
  final Color foreground;
  final Color background;

  static KnectTint byIndex(int index) =>
      KnectTint.values[index % KnectTint.values.length];
}

abstract final class KnectSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 19.0; // exact Knect.html main horizontal padding (19px)
  static const xxl = 24.0;
  static const section = 30.0;
  static const page = EdgeInsets.fromLTRB(xl, 20, xl, section);
  static const card = EdgeInsets.all(17); // exact .pad (17px)
  static const fieldGap = 17.0;
}

abstract final class KnectRadius {
  static const field = 14.0; // .field
  static const control = 15.0; // .btn, .tabs
  static const heroButton = 13.0; // .hero .btn
  static const tabItem = 12.0; // .tabs .on, nav div
  static const card = 21.0; // .card, .hero
  static const authCard = 24.0; // .auth-card
  static const sheet = 28.0; // .sheet
  static const pill = 30.0; // .chip
}

abstract final class KnectTypography {
  static const fontFamily = 'DMSans';
  static const textTheme = TextTheme(
    headlineLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 30,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.15,
      height: 1.2,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 28, // h1
      fontWeight: FontWeight.w700,
      letterSpacing: -1.15,
      height: 1.2,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 21, // h2
      fontWeight: FontWeight.w700,
      letterSpacing: -0.65,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18, // .top
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 17, // h3
      fontWeight: FontWeight.w700,
      letterSpacing: -0.45,
      height: 1.35,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      height: 1.4,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.45,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14, // body
      fontWeight: FontWeight.w400,
      height: 1.45,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12, // small
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.4,
    ),
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15, // .btn
      fontWeight: FontWeight.w700,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13, // label, a, .tabs button
      fontWeight: FontWeight.w700,
      height: 1.3,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 11, // .chip, nav button
      fontWeight: FontWeight.w700,
    ),
  );
}
