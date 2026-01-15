import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../globals_variables.dart';
import '../fonts/google_fonts_utils.dart';
import '../space_widget_utils.dart';
import 'appTextButton_form.dart';
import 'textForm_form.dart';

class MailForm extends StatefulWidget {
  const MailForm({
    super.key,
    required this.mailController,
    required this.otpMailController,
    required this.isLargeScreen,
    required this.hasError,
    this.onOtpVerified,
  });

  final TextEditingController mailController;
  final TextEditingController otpMailController;
  final bool isLargeScreen;
  final bool hasError;
  final VoidCallback? onOtpVerified;

  @override
  State<MailForm> createState() => _MailFormState();
}

class _MailFormState extends State<MailForm> {
  bool otpMailSent = false;
  bool otpVerified = false;
  bool isSendingOtp = false;
  bool isVerifyingOtp = false;
  bool otpInputComplete = false;

  int otpRemainingSeconds = 0;

  String? otpErrorText;

  Timer? otpTimer;

  DateTime? _lastSnackTime;

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String selectedDomain = 'gmail.com';

  @override
  void dispose() {
    otpTimer?.cancel();
    super.dispose();
  }

  // ---------------- EMAIL UPDATE ----------------
  void _updateEmail() {
    final text = widget.mailController.text;

    // If user already typed '@', don't fight them
    if (text.contains('@')) return;

    final local = text.isEmpty ? '' : text;
    final updated = '$local@$selectedDomain';

    // Only update if value is actually different
    if (widget.mailController.text != updated) {
      widget.mailController.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: local.length),
      );
    }
  }

  // ---------------- SNACKBAR (ANTI-SPAM) ----------------
  void _showSnack(String message) {
    final now = DateTime.now();
    if (_lastSnackTime != null &&
        now.difference(_lastSnackTime!).inSeconds < 5) {
      return;
    }
    _lastSnackTime = now;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------- SEND OTP ----------------
  Future<void> _sendMailOtp() async {
    if (otpRemainingSeconds > 0) {
      _showSnack('Please wait until OTP expires');
      return;
    }

    if (!RegExp(
      r'^[^@]+@[^@]+\.[^@]+',
    ).hasMatch(widget.mailController.text.trim())) {
      _showSnack('Enter a valid email before requesting OTP');
      return;
    }

    if (widget.mailController.text.isEmpty) {
      _showSnack('Please enter a valid email');
      return;
    }

    setState(() {
      isSendingOtp = true;
      otpVerified = false;
      otpInputComplete = false;
    });

    try {
      final response = await http.post(
        Uri.parse('$webUri/owner/send-email-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': widget.mailController.text.trim()}),
      );

      if (response.statusCode == 200) {
        setState(() {
          otpMailSent = true;
          otpRemainingSeconds = 300; // 5 minutes
        });
        _startOtpTimer();
      } else {
        _showSnack('Failed to send OTP');
      }
    } catch (_) {
      _showSnack('Network error. Try again');
    } finally {
      setState(() => isSendingOtp = false);
    }
  }

  Future<void> _verifyOtp(String otp) async {
    if (isVerifyingOtp) return;

    setState(() {
      isVerifyingOtp = true;
      otpErrorText = null;
    });

    try {
      final response = await http.post(
        Uri.parse('$webUri/owner/verify-email-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': widget.mailController.text.trim(),
          'otp': otp,
        }),
      );

      if (response.statusCode == 200) {
        setState(() {
          otpVerified = true;
          otpErrorText = null;
          otpTimer?.cancel();
        });

        widget.onOtpVerified?.call();
      } else {
        setState(() {
          otpVerified = false;
          otpErrorText = 'Incorrect OTP';
        });
      }
    } catch (_) {
      setState(() {
        otpVerified = false;
        otpErrorText = 'OTP verification failed';
      });
    } finally {
      setState(() => isVerifyingOtp = false);
    }
  }

  // ---------------- TIMER ----------------
  void _startOtpTimer() {
    otpTimer?.cancel();
    otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (otpRemainingSeconds <= 0) {
        timer.cancel();
      } else {
        setState(() => otpRemainingSeconds--);
      }
    });
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// EMAIL FIELD
        textFormField(
          widget.mailController,
          prefixIcon: const Icon(Icons.email_rounded),
          autovalidateMode: AutovalidateMode.disabled,
          hintText: 'companyMail@$selectedDomain',
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your email';
            }
            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
              return 'Enter a valid email';
            }
            return null;
          },
          suffixIcon: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedDomain,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedDomain = value;
                    _updateEmail();
                  });
                }
              },
              items: mailDomains
                  .map((d) => DropdownMenuItem(value: d, child: Text('@$d')))
                  .toList(),
            ),
          ),
          keyboardType: TextInputType.emailAddress,
          onTap: _updateEmail,
        ),

        sizedBoxH15(),

        /// OTP LABEL
        Row(
          children: [
            googleInterText(
              'Email OTP',
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ],
        ),
        const SizedBox(height: 4),

        /// OTP FIELD + BUTTON
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: textFormField(
                widget.otpMailController,
                prefixIcon: Image.asset('assets/icon/mail_otp.png', scale: 19),
                hintText: 'Eg: 865227',
                maxLength: 6,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autovalidateMode: AutovalidateMode.disabled,
                (value) {
                  if (otpErrorText != null) {
                    return otpErrorText;
                  }
                  return null;
                },
                onChanged: (value) {
                  if (value.length == 6) {
                    _verifyOtp(value);
                  } else {
                    setState(() {
                      otpErrorText = null;
                      otpVerified = false;
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Column(
              children: [
                SizedBox(
                  height: widget.isLargeScreen
                      ? (widget.hasError ? 8 : 2)
                      : (widget.hasError ? 14 : 8),
                ),
                AppTextButton(
                  onPressed: (otpRemainingSeconds > 0 || isSendingOtp)
                      ? null
                      : _sendMailOtp,
                  buttonText: isSendingOtp
                      ? 'Sending...'
                      : otpRemainingSeconds > 0
                      ? 'Sent'
                      : 'OTP',
                  buttonWidth: 90,
                  buttonHeight: 45,
                  horizontalPadding: 0,
                  verticalPadding: 0,
                ),
              ],
            ),
          ],
        ),

        /// STATUS MESSAGE
        const SizedBox(height: 6),
        if (otpVerified)
          googleInterText(
            'Email verified successfully',
            fontSize: 10,
            color: Colors.green,
          )
        else if (otpMailSent)
          googleInterText(
            'OTP sent. Expires in ${otpRemainingSeconds}s',
            fontSize: 10,
          ),
      ],
    );
  }
}
