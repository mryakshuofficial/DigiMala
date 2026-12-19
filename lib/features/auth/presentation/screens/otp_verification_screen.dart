import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../providers/auth_controller.dart';
import '../widgets/auth_widgets.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    required this.changeRoute,
    this.purpose = 'recovery',
    super.key,
  });

  final String changeRoute;
  final String purpose;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _otpController = TextEditingController();
  Timer? _timer;
  var _seconds = 60;
  var _submitted = false;

  bool get _isSignup => widget.purpose == 'signup';

  bool get _isValidOtpLength =>
      _otpController.text.length >= 4 && _otpController.text.length <= 8;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  String _subtitleForPurpose(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    if (_isSignup) {
      return switch (lang) {
        'gu' => 'ખાતું કન્ફર્મ કરવા તમારા ઈમેલમાં આવેલ OTP કોડ દાખલ કરો.',
        'hi' => 'खाता कन्फर्म करने के लिए अपने ईमेल में आया OTP कोड दर्ज करें।',
        _ => 'Enter the verification OTP code sent to your email.',
      };
    }
    return switch (lang) {
      'gu' => 'તમારા ઈમેલમાં આવેલ OTP કોડ (4–8 અંક) દાખલ કરો.',
      'hi' => 'अपने ईमेल में आया OTP कोड (4–8 अंक) दर्ज करें।',
      _ => context.l10n.enterSixDigit,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);
    final backRoute = widget.changeRoute;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          ref.read(authControllerProvider.notifier).clearMessages();
          context.go(backRoute);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              ref.read(authControllerProvider.notifier).clearMessages();
              context.go(backRoute);
            },
          ),
          title: Text(l10n.verifyCode),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              AuthHeader(
                title: l10n.verifyCode,
                subtitle: _subtitleForPurpose(context),
                showMark: false,
              ),
              const SizedBox(height: 18),
              OtpInput(
                controller: _otpController,
                onChanged: (_) => setState(() {}),
                errorText: _submitted && !_isValidOtpLength
                    ? l10n.enterSixDigit
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: _seconds == 0 ? _resend : null,
                    child: Text(
                      _seconds == 0 ? l10n.resend : '${l10n.resend} $_seconds',
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      ref.read(authControllerProvider.notifier).clearMessages();
                      context.go(widget.changeRoute);
                    },
                    child: Text(
                      widget.changeRoute.contains('forgot')
                          ? l10n.changeNumber
                          : l10n.changeEmail,
                    ),
                  ),
                ],
              ),
              AuthMessage(
                errorCode: authState.errorCode,
                successCode: authState.successCode,
              ),
              LoadingButton(
                label: l10n.verifyCode,
                isLoading: authState.isLoading,
                onPressed: _isValidOtpLength
                    ? _verify
                    : () => setState(() => _submitted = true),
              ),
              if (_isSignup) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    ref.read(authControllerProvider.notifier).clearMessages();
                    context.go('/auth/login');
                  },
                  child: Text(l10n.login),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _verify() async {
    setState(() => _submitted = true);
    final controller = ref.read(authControllerProvider.notifier);
    if (_isSignup) {
      final ok = await controller.verifySignupOtp(_otpController.text);
      if (ok && mounted) {
        context.go('/auth/success');
      }
      return;
    }
    final ok = await controller.verifyOtp(_otpController.text);
    if (ok && mounted) {
      context.go('/auth/new-password');
    }
  }

  Future<void> _resend() async {
    await ref
        .read(authControllerProvider.notifier)
        .resendOtp(isSignup: _isSignup);
    if (mounted) {
      _startCountdown();
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_seconds <= 1) {
        timer.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds--);
      }
    });
  }
}
