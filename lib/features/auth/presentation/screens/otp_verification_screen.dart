import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/services/auth_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  final bool isLoginFlow;

  const OtpVerificationScreen({super.key, this.isLoginFlow = false});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());

  int _resendCountdown = 45;
  Timer? _timer;
  bool _isVerifying = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Auto-fill demo OTP for fast testing
    final demoOtp = AuthService().pendingOtpCode;
    for (int i = 0; i < demoOtp.length && i < 6; i++) {
      _otpControllers[i].text = demoOtp[i];
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _resendCountdown = 45;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var c in _otpControllers) {
      c.dispose();
    }
    for (var f in _otpFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _handleVerify() async {
    final enteredOtp = _otpControllers.map((c) => c.text).join();
    if (enteredOtp.length < 6) {
      setState(() => _errorMessage = 'Please enter all 6 digits of the OTP.');
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    final success = await AuthService().verifyPhoneOtp(enteredOtp);

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (success) {
      final profile = AuthService().pendingProfile ?? AuthService().profile ?? UserProfile.defaultProfile();
      await AuthService().finalizeOnboarding(profile);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } else {
      setState(() => _errorMessage = 'Invalid OTP code. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingProfile = AuthService().pendingProfile;
    final phone = pendingProfile?.phone.isNotEmpty == true ? pendingProfile!.phone : 'your mobile number';

    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Step Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryPink(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mark_email_read_outlined, color: AppTheme.primaryPink(context), size: 16),
                    const SizedBox(width: 6),
                    Text(
                      widget.isLoginFlow ? 'Phone Authentication' : 'Step 1 of 3: Phone Verification',
                      style: GoogleFonts.urbanist(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryPink(context),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Verify Phone Number',
                style: GoogleFonts.urbanist(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textDark(context),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              RichText(
                text: TextSpan(
                  text: 'We sent a verification code to ',
                  style: GoogleFonts.urbanist(fontSize: 13.5, color: AppTheme.textMuted(context)),
                  children: [
                    TextSpan(
                      text: phone,
                      style: GoogleFonts.urbanist(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark(context),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // 6 OTP Box Inputs
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 46,
                    height: 54,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceWhite(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _otpControllers[index].text.isNotEmpty
                              ? AppTheme.primaryPink(context)
                              : const Color(0xFFE8D3DC),
                          width: 1.5,
                        ),
                        boxShadow: [AppTheme.shadowSoft(context)],
                      ),
                      child: Center(
                        child: TextField(
                          controller: _otpControllers[index],
                          focusNode: _otpFocusNodes[index],
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          maxLength: 1,
                          style: GoogleFonts.urbanist(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textDark(context),
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            border: InputBorder.none,
                          ),
                          onChanged: (value) {
                            if (value.isNotEmpty && index < 5) {
                              _otpFocusNodes[index + 1].requestFocus();
                            } else if (value.isEmpty && index > 0) {
                              _otpFocusNodes[index - 1].requestFocus();
                            }
                            if (_otpControllers.every((c) => c.text.isNotEmpty)) {
                              _handleVerify();
                            }
                          },
                        ),
                      ),
                    ),
                  );
                }),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: GoogleFonts.urbanist(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFD32F2F),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Resend Timer Row
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Didn't receive the code? ",
                      style: GoogleFonts.urbanist(
                        fontSize: 13,
                        color: AppTheme.textMuted(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    GestureDetector(
                      onTap: _resendCountdown == 0
                          ? () {
                              _startTimer();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Fresh OTP sent to $phone', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                                  backgroundColor: AppTheme.primaryPink(context),
                                ),
                              );
                            }
                          : null,
                      child: Text(
                        _resendCountdown > 0 ? 'Resend in ${_resendCountdown}s' : 'Resend OTP',
                        style: GoogleFonts.urbanist(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: _resendCountdown > 0 ? AppTheme.textMuted(context) : AppTheme.primaryPink(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _handleVerify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPink(context),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shadowColor: const Color(0x66E94B76),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Text(
                          widget.isLoginFlow ? 'Verify & Enter' : 'Verify & Continue',
                          style: GoogleFonts.urbanist(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
