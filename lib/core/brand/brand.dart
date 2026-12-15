import 'package:flutter/painting.dart';

/// Customer-facing Knect brand.
abstract final class Brand {
  static const name = 'Knect';
}

/// Knect palette aligned with Knect.html design system.
abstract final class BrandColors {
  static const primaryViolet = Color(0xFF5545DB);
  static const secondaryViolet = Color(0xFF5343D8);
  static const deepViolet = Color(0xFF31239E);
  static const darkPurple = Color(0xFF1E1150);
  static const darkestPurple = Color(0xFF130A35);

  static const ink = Color(0xFF171D39);
  static const softLilac = Color(0xFF7C6DF7);
  static const lightLilac = Color(0xFFDFDCFF);
  static const offWhite = Color(0xFFEEEBFF);
  static const mintAccent = Color(0xFF79FFC5);

  /// Full-bleed splash gradient from Knect.html (.splash-v2).
  static const brandGradient = LinearGradient(
    begin: Alignment(-0.4, -1.0),
    end: Alignment(0.55, 1.0),
    colors: [Color(0xFF31239E), Color(0xFF5343D8), Color(0xFF7C6DF7)],
    stops: [0.0, 0.52, 1.0],
  );
}
