import 'package:flutter/material.dart';
import '../../../core/theme/knect_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/knect_bottom_sheet.dart';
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
    return PopScope(
        canPop: !required,
        child: BlocConsumer<PasswordCubit, PasswordState>(
          listener: (context, state) {
            if (state.complete && !widget.resetRequest) {
              context.read<AuthCubit>().passwordChanged();
              if (!required) context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password changed.')));
            }
          },
          builder: (context, state) => Scaffold(
            appBar: AppBar(
                title: Text(widget.resetRequest
                    ? 'Forgot password'
                    : 'Change password'),
                automaticallyImplyLeading: !required,
                actions: [
                  if (required)
                    TextButton(
                        onPressed: state.busy
                            ? null
                            : context.read<AuthCubit>().signOut,
                        child: const Text('Sign out'))
                ]),
            body: ListView(padding: KnectSpacing.page, children: [
              if (state.complete && widget.resetRequest) ...[
                const SizedBox(height: 24),
                Text(
                  'Check your email',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontFamily: 'Newsreader',
                        fontSize: 26,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.3,
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                    'If your account can be reset, you will receive a link. If no email arrives, contact HR.'),
                const SizedBox(height: 24),
                FilledButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('Back to sign in')),
              ] else ...[
                if (required)
                  const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text('Set a new password to continue.')),
                Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(children: [
                          if (widget.resetRequest)
                            TextField(
                                key: const Key('password.email'),
                                controller: _email,
                                enabled: !state.busy,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                    labelText: 'Work email'),
                                onSubmitted: (_) => _submit())
                          else ...[
                            TextField(
                                key: const Key('password.current'),
                                controller: _current,
                                enabled: !state.busy,
                                obscureText: true,
                                autofillHints: const [AutofillHints.password],
                                decoration: const InputDecoration(
                                    labelText: 'Current password')),
                            const SizedBox(height: KnectSpacing.fieldGap),
                            TextField(
                                key: const Key('password.new'),
                                controller: _password,
                                enabled: !state.busy,
                                obscureText: true,
                                autofillHints: const [
                                  AutofillHints.newPassword
                                ],
                                decoration: const InputDecoration(
                                    labelText: 'New password',
                                    helperText:
                                        'At least 10 characters, with letters and numbers.',
                                    helperMaxLines: 2)),
                            const SizedBox(height: KnectSpacing.fieldGap),
                            TextField(
                                key: const Key('password.confirmation'),
                                controller: _confirmation,
                                enabled: !state.busy,
                                obscureText: true,
                                autofillHints: const [
                                  AutofillHints.newPassword
                                ],
                                decoration: const InputDecoration(
                                    labelText: 'Confirm password'),
                                onSubmitted: (_) => _submit()),
                          ],
                        ]))),
                if (state.error != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Semantics(
                          liveRegion: true,
                          child: Text(state.error!,
                              style: TextStyle(
                                  color:
                                      Theme.of(context).colorScheme.error)))),
              ],
            ]),
            bottomNavigationBar: state.complete
                ? null
                : StickyBottomAction(
                    child: FilledButton(
                        key: const Key('password.submit'),
                        onPressed: state.busy ? null : _submit,
                        child: Text(state.busy
                            ? 'Saving…'
                            : widget.resetRequest
                                ? 'Send reset link'
                                : 'Change password'))),
          ),
        ));
  }
}
