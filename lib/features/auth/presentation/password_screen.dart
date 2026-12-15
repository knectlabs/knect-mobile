import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../application/auth_cubit.dart';
import '../application/password_cubit.dart';
import '../data/auth_repository.dart';

class PasswordScreen extends StatelessWidget {
  const PasswordScreen({this.resetRequest = false, super.key});
  final bool resetRequest;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => PasswordCubit(context.read<AuthRepository>()),
        child: _PasswordForm(resetRequest: resetRequest),
      );
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({required this.resetRequest});
  final bool resetRequest;

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _email = TextEditingController();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    for (final controller in [_email, _current, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<PasswordCubit>();
    if (widget.resetRequest) {
      cubit.request(_email.text);
    } else {
      cubit.change(_current.text, _password.text, _confirmation.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final required = !widget.resetRequest &&
        context.select(
            (AuthCubit cubit) => cubit.state.user?.mustChangePassword == true);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final light = theme.brightness == Brightness.light;

    return PopScope(
      canPop: !required,
      child: BlocConsumer<PasswordCubit, PasswordState>(
        listener: (context, state) {
          if (state.complete && !widget.resetRequest) {
            context.read<AuthCubit>().passwordChanged();
            if (!required) context.pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Password changed.')),
            );
          }
        },
        builder: (context, state) => Scaffold(
          body: KnectPageBackground(
            child: SafeArea(
              child: Column(
                children: [
                  KnectTopBar(
                    title: widget.resetRequest
                        ? 'Forgot password'
                        : 'Change password',
                    showBack: !required,
                    trailing: required
                        ? TextButton(
                            onPressed: state.busy
                                ? null
                                : context.read<AuthCubit>().signOut,
                            child: const Text('Sign out'),
                          )
                        : null,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(19, 4, 19, 30),
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLowest,
                            borderRadius:
                                BorderRadius.circular(KnectRadius.authCard),
                            border: light
                                ? null
                                : Border.all(color: colors.outlineVariant),
                            boxShadow:
                                light ? KnectColors.authCardShadow : null,
                          ),
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                          child: state.complete && widget.resetRequest
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const _AuthIconRing(
                                      icon: KnectDuoIconName.check,
                                    ),
                                    Text(
                                      'Check your email',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.headlineSmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'If your account can be reset, you will receive a link. If no email arrives, contact HR.',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    FilledButton(
                                      onPressed: () =>
                                          context.go(AppRoutes.login),
                                      child: const Text('Back to sign in'),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _AuthIconRing(
                                      icon: widget.resetRequest
                                          ? KnectDuoIconName.mail
                                          : KnectDuoIconName.lockKeyhole,
                                    ),
                                    Text(
                                      widget.resetRequest
                                          ? 'Reset your password'
                                          : 'Update your password',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.headlineSmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      widget.resetRequest
                                          ? 'Enter your work email and we’ll send you a secure reset link.'
                                          : (required
                                              ? 'Set a new password to continue.'
                                              : 'Keep your workspace account secure with a strong password.'),
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    if (widget.resetRequest) ...[
                                      Text(
                                        'Work email',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(color: colors.onSurface),
                                      ),
                                      const SizedBox(height: 7),
                                      TextField(
                                        key: const Key('password.email'),
                                        controller: _email,
                                        enabled: !state.busy,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        autofillHints: const [
                                          AutofillHints.email,
                                        ],
                                        decoration: const InputDecoration(
                                          hintText: 'name@company.co.id',
                                          prefixIcon: Padding(
                                            padding: EdgeInsets.all(12),
                                            child: KnectDuoIcon(
                                              KnectDuoIconName.mail,
                                              size: 24,
                                            ),
                                          ),
                                          prefixIconConstraints: BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 48,
                                          ),
                                        ),
                                        onSubmitted: (_) => _submit(),
                                      ),
                                    ] else ...[
                                      _PasswordField(
                                        fieldKey: const Key('password.current'),
                                        label: 'Current password',
                                        controller: _current,
                                        enabled: !state.busy,
                                        obscure: _obscureCurrent,
                                        autofillHint: AutofillHints.password,
                                        onToggle: () => setState(() =>
                                            _obscureCurrent = !_obscureCurrent),
                                      ),
                                      const SizedBox(height: 16),
                                      _PasswordField(
                                        fieldKey: const Key('password.new'),
                                        label: 'New password',
                                        controller: _password,
                                        enabled: !state.busy,
                                        obscure: _obscureNew,
                                        autofillHint: AutofillHints.newPassword,
                                        onToggle: () => setState(
                                            () => _obscureNew = !_obscureNew),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Use at least 10 characters with letters and numbers.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      _PasswordField(
                                        fieldKey:
                                            const Key('password.confirmation'),
                                        label: 'Confirm new password',
                                        controller: _confirmation,
                                        enabled: !state.busy,
                                        obscure: _obscureConfirm,
                                        autofillHint: AutofillHints.newPassword,
                                        onToggle: () => setState(() =>
                                            _obscureConfirm = !_obscureConfirm),
                                        onSubmitted: (_) => _submit(),
                                      ),
                                    ],
                                    if (state.error != null) ...[
                                      const SizedBox(height: 14),
                                      Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          state.error!,
                                          style: TextStyle(
                                            color: colors.error,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 22),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          KnectRadius.control,
                                        ),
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
                                        key: const Key('password.submit'),
                                        onPressed: state.busy ? null : _submit,
                                        child: Text(
                                          state.busy
                                              ? 'Saving…'
                                              : widget.resetRequest
                                                  ? 'Send reset link'
                                                  : 'Change password',
                                        ),
                                      ),
                                    ),
                                    if (widget.resetRequest) ...[
                                      const SizedBox(height: 12),
                                      Center(
                                        child: TextButton(
                                          onPressed: () =>
                                              context.go(AppRoutes.login),
                                          child: const Text('Back to sign in'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthIconRing extends StatelessWidget {
  const _AuthIconRing({required this.icon});

  final KnectDuoIconName icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        width: 76,
        height: 76,
        margin: const EdgeInsets.only(top: 4, bottom: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF2B235A), Color(0xFF221C48)]
                : const [Color(0xFFF3F0FF), Color(0xFFE7E2FF)],
          ),
          boxShadow: dark
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x185545DB),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: KnectDuoIcon(icon, size: 40),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.obscure,
    required this.autofillHint,
    required this.onToggle,
    this.onSubmitted,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool obscure;
  final String autofillHint;
  final VoidCallback onToggle;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          key: fieldKey,
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          autofillHints: [autofillHint],
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            prefixIcon: const Padding(
              padding: EdgeInsets.all(12),
              child: KnectDuoIcon(KnectDuoIconName.lockKeyhole, size: 24),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 48, minHeight: 48),
            suffixIcon: IconButton(
              tooltip: obscure ? 'Show password' : 'Hide password',
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
              ),
              onPressed: onToggle,
            ),
          ),
        ),
      ],
    );
  }
}
