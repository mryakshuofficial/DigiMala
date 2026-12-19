import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../domain/auth_models.dart';
import '../../providers/auth_controller.dart';
import '../auth_validators.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  var _mode = AuthIdentifierType.mobile;
  var _countryCode = '+91';
  var _submitted = false;

  @override
  void dispose() {
    _mobileController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          ref.read(authControllerProvider.notifier).clearMessages();
          context.go('/auth/login');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              ref.read(authControllerProvider.notifier).clearMessages();
              context.go('/auth/login');
            },
          ),
          title: Text(l10n.forgotPassword),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              AuthHeader(
                title: l10n.forgotPassword,
                subtitle: l10n.enterSixDigit,
                showMark: false,
              ),
              const SizedBox(height: 18),
              SegmentedButton<AuthIdentifierType>(
                segments: [
                  ButtonSegment(
                    value: AuthIdentifierType.mobile,
                    label: Text(l10n.mobile),
                  ),
                  ButtonSegment(
                    value: AuthIdentifierType.email,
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
              if (_mode == AuthIdentifierType.mobile)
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
                  onChanged: (_) => setState(() {}),
                  errorText:
                      _submitted &&
                          !AuthValidators.isEmail(_emailController.text)
                      ? l10n.invalidEmail
                      : null,
                ),
              const SizedBox(height: 18),
              AuthMessage(
                errorCode: authState.errorCode,
                successCode: authState.successCode,
              ),
              LoadingButton(
                label: _mode == AuthIdentifierType.mobile
                    ? l10n.sendOtp
                    : l10n.sendLink,
                isLoading: authState.isLoading,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send() async {
    setState(() => _submitted = true);
    final controller = ref.read(authControllerProvider.notifier);
    final ok = _mode == AuthIdentifierType.mobile
        ? AuthValidators.isMobile(_mobileController.text) &&
              await controller.sendOtp(
                type: AuthIdentifierType.mobile,
                identifier: '$_countryCode${_mobileController.text}',
              )
        : AuthValidators.isEmail(_emailController.text) &&
              await controller.sendPasswordResetEmail(_emailController.text);
    if (ok && mounted) {
      context.go('/auth/otp?type=${_mode.name}');
    }
  }
}
