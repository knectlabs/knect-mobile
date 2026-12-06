# Knect startup splash

Updated 5 December 2026. StartupSplash restores the session and releases the
existing auth router without an artificial minimum delay. Timeout/failure releases
the screen; authentication remains authoritative. The finite 800ms light animation
and 180ms exit fade respect reduced motion. BrandLight renders the shared violet
light/grain behind the typographic wordmark and current English tagline.
Android native launch backgrounds match the theme. No WebView, network artwork or
Lottie dependency is used. Legacy assets/splash vector pieces were removed because
no runtime code references them. Tests cover session sequencing, prompt readiness,
reduced motion, errors and timeout. Real cold-start/performance/iOS acceptance must
be reported separately from widget checks and APK compilation.
