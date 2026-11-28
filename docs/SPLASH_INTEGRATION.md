# Splash integration — 28 November 2026

Source files supplied in Downloads: knect_splash_screen_preview.html, knect_splash_screen_handoff.md and knect_flutter_splash_screen.dart. No production Lottie JSON or fallback PNG was included. The supplied Dart widget therefore cannot run as delivered. The application uses the supplied HTML's actual SVG vector paths and the same two-second animation timings in Flutter instead, without a WebView, remote scripts, fonts or added Lottie dependency.

Lockup: the symbol replaces the initial K, followed by nect. Stem, lower arm, upper ribbon and dot form, then shift left while letters appear at 95 ms intervals. All artwork is static from 1.75 to 2 seconds. Light/dark use the supplied background and wordmark colors. Reduced motion renders the final vector state for 550 ms. Native Android 12 splash uses the existing launcher icon and matching theme backgrounds.

The startup gate restores the stored session in parallel and then releases the existing router. The router still handles login, Home and mandatory password changes. Startup timeout is six seconds; stored-session lookup times out after four seconds to prevent a late restore overriding a new sign-in. No navigation callback trusts a stale boolean. Startup failure releases the screen and the existing auth router remains authoritative.

Validation: startup animation/session sequencing, reduced motion, failure and timeout widget tests; rendered intermediate/final frames inspected; full mobile regression and hosted debug APK build. Physical Android cold-start, native document picker, PDF viewer, GPS/camera and real-face acceptance remain unverified. The Desktop APK remains unchanged per the user's instruction.
