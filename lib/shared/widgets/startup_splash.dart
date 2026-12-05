import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'brand_light.dart';

class StartupSplash extends StatefulWidget {
  const StartupSplash(
      {required this.initialize, required this.child, super.key});
  final Future<void> Function() initialize;
  final Widget child;
  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800));
  bool _started = false;
  bool _finished = false;
  bool _reduced = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _reduced = MediaQuery.disableAnimationsOf(context);
      if (!_reduced) unawaited(_animation.forward());
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    try {
      // Session readiness controls startup; the visual never adds a delay.
      await widget.initialize().timeout(const Duration(seconds: 6));
    } catch (_) {
      // Authentication handles its own errors after the splash is released.
    }
    if (mounted) setState(() => _finished = true);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: _reduced ? 0 : 180),
      child: _finished
          ? KeyedSubtree(key: const ValueKey('ready'), child: widget.child)
          : AnnotatedRegion<SystemUiOverlayStyle>(
              key: const ValueKey('splash'),
              value: (dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                      statusBarColor: Colors.transparent,
                      systemNavigationBarColor: dark
                          ? const Color(0xFF1C1F24)
                          : const Color(0xFFFAFAFD)),
              child: Scaffold(
                  body: AnimatedBuilder(
                      animation: _animation,
                      builder: (_, __) => SplashArtwork(
                          milliseconds:
                              _reduced ? 2000 : _animation.value * 2000,
                          dark: dark)))),
    );
  }
}

class SplashArtwork extends StatelessWidget {
  const SplashArtwork(
      {required this.milliseconds, required this.dark, super.key});
  final double milliseconds;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final progress = (milliseconds / 2000).clamp(0.0, 1.0);
    return BrandLight(
        progress: progress,
        child: SafeArea(
            child: Stack(children: [
          Center(
              child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Opacity(
                      opacity: .55 + .45 * Curves.easeOut.transform(progress),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const KnectWordmark(size: 64),
                        const SizedBox(height: 12),
                        Text('Your workspace, connected.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'Newsreader',
                                fontSize: 18,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -0.2,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ])))),
          Positioned(
              bottom: 48,
              left: 0,
              right: 0,
              child: Center(
                  child: Semantics(
                      label: 'Memuat Knect',
                      liveRegion: true,
                      child: SizedBox(
                          width: 48,
                          height: 3,
                          child: LinearProgressIndicator(
                              value: MediaQuery.disableAnimationsOf(context)
                                  ? 1
                                  : null,
                              borderRadius: BorderRadius.circular(3)))))),
        ])));
  }
}
