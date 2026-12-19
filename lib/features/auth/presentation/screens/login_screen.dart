import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../providers/auth_controller.dart';
import '../auth_validators.dart';
import '../widgets/auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _mode = AuthLoginMode.mobile;
  var _countryCode = '+91';
  var _submitted = false;

  @override
  void dispose() {
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isValid {
    final passwordOk = _passwordController.text.isNotEmpty;
    if (_mode == AuthLoginMode.mobile) {
      return AuthValidators.isMobile(_mobileController.text) && passwordOk;
    }
    return AuthValidators.isEmail(_emailController.text) && passwordOk;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _goBack(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => _goBack(context),
          ),
          title: Text(l10n.login),
        ),
        body: SafeArea(
          child: GestureDetector(
            onTap: FocusScope.of(context).unfocus,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                AuthHeader(
                  title: l10n.login,
                  subtitle: l10n.japTrackConnect,
                  showMark: false,
                ),
                const SizedBox(height: 18),
                SegmentedButton<AuthLoginMode>(
                  segments: [
                    ButtonSegment(
                      value: AuthLoginMode.mobile,
                      label: Text(l10n.mobile),
                    ),
                    ButtonSegment(
                      value: AuthLoginMode.email,
                      label: Text(l10n.emailAddress),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (value) {
                    ref.read(authControllerProvider.notifier).clearMessages();
                    setState(() => _mode = value.first);
                  },
                ),
                const SizedBox(height: 18),
                if (_mode == AuthLoginMode.mobile)
                  MobileNumberField(
                    countryCode: _countryCode,
                    mobileController: _mobileController,
                    onCountryCodeChanged: (value) =>
                        setState(() => _countryCode = value),
                    onChanged: (_) => setState(() {}),
                    errorText:
                        _submitted &&
                            !AuthValidators.isMobile(_mobileController.text)
                        ? l10n.invalidMobile
                        : null,
                  )
                else
                  AuthTextField(
                    controller: _emailController,
                    label: l10n.emailAddress,
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    errorText:
                        _submitted &&
                            !AuthValidators.isEmail(_emailController.text)
                        ? l10n.invalidEmail
                        : null,
                  ),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _passwordController,
                  label: l10n.password,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  errorText: _submitted && _passwordController.text.isEmpty
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      ref.read(authControllerProvider.notifier).clearMessages();
                      context.go('/auth/forgot-password');
                    },
                    child: Text(l10n.forgotPassword),
                  ),
                ),
                AuthMessage(errorCode: authState.errorCode),
                if (authState.errorCode == 'emailConfirmationRequired') ...[
                  FilledButton.tonalIcon(
                    onPressed: authState.isLoading
                        ? null
                        : () async {
                            final ctrl = ref.read(
                              authControllerProvider.notifier,
                            );
                            await ctrl.resendOtp(isSignup: true);
                            if (context.mounted) {
                              context.go('/auth/otp?purpose=signup');
                            }
                          },
                    icon: const Icon(Icons.mark_email_read_outlined),
                    label: Text(l10n.verifyCode),
                  ),
                  const SizedBox(height: 12),
                ],
                LoadingButton(
                  label: l10n.login,
                  isLoading: authState.isLoading,
                  onPressed: _isValid
                      ? _submit
                      : () => setState(() => _submitted = true),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    ref.read(authControllerProvider.notifier).clearMessages();
                    context.go('/auth/register');
                  },
                  child: Text(l10n.createAccount),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goBack(BuildContext context) {
    ref.read(authControllerProvider.notifier).clearMessages();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth');
    }
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final controller = ref.read(authControllerProvider.notifier);
    final ok = _mode == AuthLoginMode.mobile
        ? await controller.signInWithMobile(
            countryCode: _countryCode,
            mobile: _mobileController.text,
            password: _passwordController.text,
          )
        : await controller.signInWithEmail(
            email: _emailController.text,
            password: _passwordController.text,
          );
    if (ok && mounted) {
      context.go('/auth/success');
    }
  }
}

enum AuthLoginMode { mobile, email }
