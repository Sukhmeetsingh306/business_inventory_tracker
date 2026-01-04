import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:go_router/go_router.dart';

import '../../../globals_variables.dart';
import '../../../utils/code/icons_code.dart';
import '../../../utils/code/text_code.dart';
import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/fonts/text_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/space_widget_utils.dart';
import '../../../utils/theme/color/color_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  static const String routeName = '/forgot-password';
  static String routePath = '/forgot-password';

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final otpController = TextEditingController();

  bool otpSent = false;
  bool otpVerified = false;
  bool loading = false;

  // Timer like MailForm
  int otpRemainingSeconds = 0;

  String? otpErrorText;

  Timer? otpTimer;

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String selectedDomain = 'gmail.com';

  void _updateMail() {
    String mail = emailController.text.split('@')[0];
    emailController.text = '$mail@$selectedDomain';
    emailController.selection = TextSelection.fromPosition(
      TextPosition(offset: mail.length),
    );
  }

  // Animated OTP field
  late AnimationController _otpAnimController;
  late Animation<double> _otpFadeAnimation;
  late Animation<Offset> _otpSlideAnimation;

  DateTime? _lastSnackTime;

  @override
  void initState() {
    super.initState();

    _otpAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _otpFadeAnimation = CurvedAnimation(
      parent: _otpAnimController,
      curve: Curves.easeInOut,
    );

    _otpSlideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.1), end: Offset.zero).animate(
          CurvedAnimation(parent: _otpAnimController, curve: Curves.easeOut),
        );
  }

  @override
  void dispose() {
    otpTimer?.cancel();
    emailController.dispose();
    otpController.dispose();
    _otpAnimController.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    final now = DateTime.now();
    if (_lastSnackTime != null &&
        now.difference(_lastSnackTime!).inSeconds < 2) {
      return;
    }
    _lastSnackTime = now;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _startOtpTimer() {
    otpTimer?.cancel();
    otpRemainingSeconds = 300; // 5 min
    otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (otpRemainingSeconds <= 0) {
        timer.cancel();
        setState(() {});
      } else {
        setState(() => otpRemainingSeconds--);
      }
    });
  }

  Future<void> sendOtp() async {
    if (loading) return;

    if (emailController.text.trim().isEmpty) {
      _showSnack('Please enter registered email');
      return;
    }

    setState(() => loading = true);

    final response = await http.post(
      Uri.parse('$webUri/owner/forgot-password/send-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': emailController.text.trim()}),
    );

    setState(() => loading = false);

    if (response.statusCode == 200) {
      setState(() {
        otpSent = true;
        otpVerified = false;
        otpErrorText = null;
      });

      _startOtpTimer(); // ✅ REQUIRED
      _showSnack('OTP sent successfully');
    } else {
      _showSnack('Failed to send OTP');
    }
  }

  Future<void> verifyOtp() async {
    if (loading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      loading = true;
      otpErrorText = null;
    });

    final response = await http.post(
      Uri.parse('$webUri/owner/forgot-password/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': emailController.text.trim(),
        'otp': otpController.text.trim(),
      }),
    );

    setState(() => loading = false);

    if (response.statusCode == 200) {
      setState(() => otpVerified = true);

      context.push('/reset-password', extra: emailController.text.trim());
    } else {
      setState(() {
        otpVerified = false;
        otpErrorText = 'Incorrect OTP';
      });
    }
  }

  Widget _forgotCard(bool isLargeScreen, bool isLargeScreenWeb) {
    bool isOtpInactive = loading || otpRemainingSeconds > 0;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top icon / logo if you have something like shieldIcon(), else remove
          shieldIcon(),
          googleInterText(
            'Forgot Password',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 4),
          googleInterText(
            'Reset your account password',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          sizedBoxH15(),
          Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                sizedBoxH10(),
                textFieldHighLight('Registered Email'),
                const SizedBox(height: 4),
                textFormField(
                  emailController,
                  prefixIcon: Icon(Icons.email_rounded),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  hintText: 'companyMail@$selectedDomain',
                  (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your mail';
                    } else if (!RegExp(
                      r"^[a-zA-Z0-9+_.-]+@[a-zA-Z0-9.-]+$",
                    ).hasMatch(value)) {
                      return 'Please enter a valid mail';
                    }
                    return null;
                  },
                  suffixIcon: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedDomain,
                      alignment: Alignment.centerRight,
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            selectedDomain = newValue;
                            _updateMail();
                          });
                        }
                      },
                      items: mailDomains.map<DropdownMenuItem<String>>((
                        String domain,
                      ) {
                        return DropdownMenuItem<String>(
                          value: domain,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "@$domain",
                                style: TextStyle(fontSize: 14),
                              ), // Smaller dropdown icon
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: [AutofillHints.email],
                  onChanged: (value) {
                    _updateMail();
                  },
                ),

                sizedBoxH15(),

                // OTP LABEL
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

                // Animated OTP field row
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, -0.1),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: otpSent
                      ? Row(
                          key: const ValueKey('otp-row'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: textFormField(
                                otpController,
                                prefixIcon: const Icon(Icons.lock),
                                hintText: 'Eg: 865227',
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                autovalidateMode: AutovalidateMode.disabled,
                                (value) {
                                  if (otpErrorText != null) {
                                    return otpErrorText;
                                  }
                                  if (value == null || value.isEmpty) {
                                    return 'Enter OTP';
                                  }
                                  if (value.length != 6) {
                                    return 'OTP must be 6 digits';
                                  }
                                  return null;
                                },
                                onChanged: (_) {
                                  if (otpErrorText != null) {
                                    setState(() => otpErrorText = null);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              children: [
                                SizedBox(
                                  height: isLargeScreen
                                      ? 2
                                      : 8, // align with text field error height
                                ),
                                SizedBox(
                                  width: 90,
                                  height: 45,
                                  child: isOtpInactive
                                      ? OutlinedButton(
                                          onPressed: null, // inactive
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(
                                              color: ColorTheme
                                                  .color
                                                  .warehouseBackgroundColor,
                                              width: 1.4,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            backgroundColor: Colors.white,
                                          ),
                                          child: Text(
                                            loading ? 'Sending...' : 'Sent',
                                            style: GoogleFonts.getFont(
                                              'Inter',
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16,
                                              color: ColorTheme
                                                  .color
                                                  .warehouseBackgroundColor,
                                            ),
                                          ),
                                        )
                                      : AppTextButton(
                                          onPressed: sendOtp,
                                          buttonText: 'OTP',
                                          buttonWidth: 90,
                                          buttonHeight: 45,
                                          horizontalPadding: 0,
                                          verticalPadding: 0,
                                        ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : const SizedBox.shrink(key: ValueKey('empty-otp-row')),
                ),

                const SizedBox(height: 6),

                // Status text
                if (otpVerified)
                  googleInterText(
                    'Email verified successfully',
                    fontSize: 10,
                    color: Colors.green,
                  )
                else if (otpSent)
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isOtpInactive ? 0.75 : 1,
                    child: googleInterText(
                      otpRemainingSeconds > 0
                          ? 'OTP sent. Expires in ${otpRemainingSeconds}s'
                          : 'OTP expired. Tap Resend.',
                      fontSize: 10,
                    ),
                  ),

                sizedBoxH20(),

                AppTextButton(
                  buttonText: loading
                      ? 'Please wait...'
                      : otpSent
                      ? 'Verify OTP'
                      : 'Send OTP',
                  onPressed: loading
                      ? null
                      : () {
                          if (!_formKey.currentState!.validate()) return;

                          otpSent ? verifyOtp() : sendOtp();
                        },
                ),

                sizedBoxH15(),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      context.go('/login-user');
                    },
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        children: [
                          textSpan('Remember password?', fontSize: 14),
                          textSpan(
                            ' Login',
                            fontSize: 14,
                            color: ColorTheme.color.warehouseBackgroundColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                sizedBoxH5(),
                const Divider(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/background_image.jpg', fit: BoxFit.cover),
          Container(
            color: ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              bool isLargeScreen = constraints.maxWidth > 900;
              bool isLargeScreenWeb = constraints.maxWidth > 450;

              return isLargeScreen
                  ? Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: pageCode(
                          isLargeScreen,
                          isLargeScreenWeb,
                          _forgotCard(isLargeScreen, isLargeScreenWeb),
                        ),
                      ),
                    )
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(30, 15, 30, 0),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                          ),
                          child: pageCode(
                            isLargeScreen,
                            isLargeScreenWeb,
                            _forgotCard(isLargeScreen, isLargeScreenWeb),
                          ),
                        ),
                      ),
                    );
            },
          ),
        ],
      ),
    );
  }
}
