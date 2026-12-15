import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/brand_light.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_sky_hero_card.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../application/auth_cubit.dart';
import '../application/login_cubit.dart';
import '../data/auth_repository.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(
        context.read<AuthRepository>(),
        context.read<AuthCubit>(),
      ),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().submit(
          email: _email.text,
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: KnectPageBackground(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Curved animated sky hero header (.auth-hero.hero-shift)
                KnectSkyHeroCard(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(32),
                  ),
                  showShadow: false,
                  padding: EdgeInsets.fromLTRB(24, topInset + 36, 24, 66),
                  builder: (context, accentColor, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const KnectWordmark(
                        size: 32,
                        color: Colors.white,
                        dotColor: KnectColors.mintDot,
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'Welcome back',
                        style: TextStyle(
                          fontFamily: KnectTypography.fontFamily,
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.1,
                          height: 1.15,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in to your Knect workspace.',
                        style: TextStyle(
                          fontFamily: KnectTypography.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xE0EEF0FF),
                        ),
                      ),
                    ],
                  ),
                ),
                // Floating white auth-card pulled up over curved hero (-36px)
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: const _LoginCard(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard();

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_LoginViewState>()!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final sessionExpired = context.select(
      (AuthCubit cubit) => cubit.state.sessionExpired,
    );

    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, login) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(KnectRadius.authCard),
                border: light
                    ? null
                    : Border.all(color: colors.outlineVariant),
                boxShadow: light ? KnectColors.authCardShadow : null,
              ),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: login.error != null
                          ? _Banner(
                              icon: Icons.error_outline,
                              message: login.error!,
                              tone: _BannerTone.error,
                            )
                          : sessionExpired
                              ? const _Banner(
                                  icon: Icons.schedule,
                                  message:
                                      'Your session has ended. Sign in again to continue.',
                                  tone: _BannerTone.info,
                                )
                              : const SizedBox(width: double.infinity),
                    ),
                    Text(
                      'Work email',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      key: const Key('login.email'),
                      controller: state._email,
                      enabled: !login.submitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) => context.read<LoginCubit>().clearError(),
                      onSubmitted: (_) => state._passwordFocus.requestFocus(),
                      decoration: const InputDecoration(
                        hintText: 'name@company.co.id',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(12),
                          child: KnectDuoIcon(KnectDuoIconName.mail, size: 24),
                        ),
                        prefixIconConstraints:
                            BoxConstraints(minWidth: 48, minHeight: 48),
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      'Password',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 7),
                    StatefulBuilder(
                      builder: (context, setLocal) => TextField(
                        key: const Key('login.password'),
                        controller: state._password,
                        focusNode: state._passwordFocus,
                        enabled: !login.submitting,
                        obscureText: state._obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onChanged: (_) =>
                            context.read<LoginCubit>().clearError(),
                        onSubmitted: (_) => state._submit(),
                        decoration: InputDecoration(
                          hintText: 'Enter password',
                          prefixIcon: const Padding(
                            padding: EdgeInsets.all(12),
                            child: KnectDuoIcon(
                              KnectDuoIconName.lockKeyhole,
                              size: 24,
                            ),
                          ),
                          prefixIconConstraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          suffixIcon: IconButton(
                            tooltip: state._obscure
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              state._obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                            ),
                            onPressed: () => setLocal(
                                () => state._obscure = !state._obscure),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: login.submitting
                            ? null
                            : () => context.push(AppRoutes.forgotPassword),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6),
                          minimumSize: const Size(44, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(KnectRadius.control),
                        boxShadow: light
                            ? const [
                                BoxShadow(
                                  color: Color(0x3B5545DB),
                                  blurRadius: 20,
                                  offset: Offset(0, 8),
                                ),
                              ]
                            : null,
                      ),
                      child: FilledButton(
                        key: const Key('login.submit'),
                        onPressed: login.submitting ? null : state._submit,
                        child: login.submitting
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colors.onPrimary
                                          .withValues(alpha: 0.75),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text('Signing in…'),
                                ],
                              )
                            : const Text('Sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Need help signing in?\nContact your HR administrator.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                height: 1.6,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _BannerTone { info, error }

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final _BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final error = tone == _BannerTone.error;
    final dark = theme.brightness == Brightness.dark;
    final foreground = error
        ? (dark ? colors.error : KnectColors.danger)
        : colors.primary;
    final background = error
        ? (dark ? colors.error.withValues(alpha: 0.14) : KnectColors.dangerSurface)
        : colors.primaryContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(KnectRadius.field),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: foreground),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: KnectTypography.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: foreground,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
