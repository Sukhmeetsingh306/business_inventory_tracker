import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../utils/code/icons_code.dart';
import '../../utils/code/upper_part_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/fonts/text_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/mail_form.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../../utils/validation/password_validations.dart';
import '../../utils/validation/termsAndConditions_core.dart';

class RegisterAuthScreen extends StatefulWidget {
  const RegisterAuthScreen({super.key});

  static const String routeName = '/registration';
  static const String routePath = '/registration';

  @override
  State<RegisterAuthScreen> createState() => _RegisterAuthScreenState();
}

class _RegisterAuthScreenState extends State<RegisterAuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _mailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpMailController = TextEditingController();

  bool _obscureText = true;
  bool _confirmObscureText = true;
  bool hasMinLength = false;
  bool otpSent = false;
  bool otpMailSent = false;
  bool hasError = false;
  bool emailOtpVerified = false;

  final passwordFocusNode = FocusNode();
  final passwordConfirmationFocusNode = FocusNode();

  String? fullPhoneNumber;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      precacheImage(
        const AssetImage('assets/images/background_image.jpg'),
        context,
      );
    });
  }

  Widget info() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        shieldIcon(),
        googleInterText(
          'Create Company Account',
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 4),
        googleInterText(
          'Create your DashBoard',
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        sizedBoxH15(),
      ],
    );
  }

  Form form(bool isLargeScreen, bool isLargeScreenWeb) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          sizedBoxH10(),
          textFieldHighLight('Email Address'),
          SizedBox(height: 4),
          MailForm(
            mailController: _mailController,
            otpMailController: _otpMailController,
            isLargeScreen: isLargeScreen,
            hasError: hasError,
            onOtpVerified: () {
              setState(() => emailOtpVerified = true);
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Password'),
          SizedBox(height: 4),
          textFormField(
            _passwordController,
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a password';
              }

              if (value.length < 8) {
                return 'Password must be at least 8 characters long';
              }

              if (!RegExp(r'[A-Z]').hasMatch(value)) {
                return 'Add at least one uppercase letter';
              }

              if (!RegExp(r'[a-z]').hasMatch(value)) {
                return 'Add at least one lowercase letter';
              }

              if (!RegExp(r'\d').hasMatch(value)) {
                return 'Add at least one number';
              }

              // Symbols + currency signs (no letters, no digits, no emoji)
              final symbolRegex = RegExp(r'[!-/:-@[-`{-~₹$€£¥₩₺₦₱฿₪₫]');

              if (!symbolRegex.hasMatch(value)) {
                return 'Add at least one special symbol';
              }

              return null;
            },
            prefixIcon: Image.asset('assets/icon/lock.png', scale: 26),
            autovalidateMode: AutovalidateMode.disabled,
            hintText: 'ABc123@345',
            suffixIcon: IconButton(
              icon: Icon(
                _obscureText ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _obscureText = !_obscureText;
                });
              },
            ),
            obscureText: _obscureText,
          ),

          sizedBoxH15(),
          textFieldHighLight('Confirm Password'),
          SizedBox(height: 4),
          textFormField(
            _confirmPasswordController,
            prefixIcon: Image.asset('assets/icon/lock.png', scale: 26),
            autovalidateMode: AutovalidateMode.disabled,
            hintText: 'ABc123@345',
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a password';
              }

              if (value.length < 8) {
                return 'Password must be at least 8 characters long';
              }

              if (!RegExp(r'[A-Z]').hasMatch(value)) {
                return 'Add at least one uppercase letter';
              }

              if (!RegExp(r'[a-z]').hasMatch(value)) {
                return 'Add at least one lowercase letter';
              }

              if (!RegExp(r'\d').hasMatch(value)) {
                return 'Add at least one number';
              }

              // Symbols + currency signs (no letters, no digits, no emoji)
              final symbolRegex = RegExp(r'[!-/:-@[-`{-~₹$€£¥₩₺₦₱฿₪₫]');

              if (!symbolRegex.hasMatch(value)) {
                return 'Add at least one special symbol';
              }

              return null;
            },
            suffixIcon: IconButton(
              icon: Icon(
                _confirmObscureText ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _confirmObscureText = !_confirmObscureText;
                });
              },
            ),
            obscureText: _confirmObscureText,
          ),
          sizedBoxH15(),
          PasswordValidations(hasMinLength: hasMinLength),
          sizedBoxH15(),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 20,
                // hasError ? 20 : MediaQuery.of(context).size.height * .11,
              ),
              Column(
                children: [
                  Center(child: TermsAndConditionsText()),
                  sizedBoxH15(),
                  AppTextButton(
                    buttonText: "Create Account",
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) {
                        setState(() => hasError = true);
                        return;
                      }

                      if (!emailOtpVerified) {
                        showAppSnackBar(
                          context,
                          'Please verify your email OTP before continuing',
                          backgroundColor: Colors.greenAccent,
                        );
                        return;
                      }

                      setState(() => hasError = false);

                      final email = _mailController.text.trim();
                      final password = _passwordController.text.trim();

                      final routeParams = {
                        'email': email,
                        'password': password,
                      };

                      print("Email: $email");
                      print("Password: $password");

                      // ✅ SINGLE SOURCE OF NAVIGATION (CORRECT)
                      if (isLargeScreenWeb) {
                        GoRouter.of(
                          context,
                        ).go('/registration/company-info', extra: routeParams);
                      } else {
                        GoRouter.of(context).push(
                          '/registration/company-info',
                          extra: routeParams,
                        );
                      }
                    },
                  ),
                ],
              ),
              sizedBoxH8(),
              Column(
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        context.go('/login-user');
                      },
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          children: [
                            textSpan('Already have an account?', fontSize: 14),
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
                  Divider(),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget registerCodeWeb(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(flex: 4, child: info()),
            Container(
              width: 1,
              color: Colors.grey[300],
              margin: const EdgeInsets.symmetric(horizontal: 24),
            ),
            Expanded(
              flex: 6,
              child: SingleChildScrollView(
                child: form(isLargeScreen, isLargeScreenWeb),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget registerCode(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [info(), form(isLargeScreen, isLargeScreenWeb)],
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
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: MediaQuery.of(context).size.height,
                            maxWidth:
                                1100, // optional: keeps web UI centered & clean
                          ),
                          child: Column(
                            children: [
                              pageCode(
                                isLargeScreen,
                                isLargeScreenWeb,
                                registerCodeWeb(
                                  isLargeScreen,
                                  isLargeScreenWeb,
                                ),
                              ),
                              sizedBoxH20(),
                            ],
                          ),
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
                            registerCode(isLargeScreen, isLargeScreenWeb),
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
