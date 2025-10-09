import 'package:flutter/material.dart';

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
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();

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

  final passwordFocusNode = FocusNode();
  final passwordConfirmationFocusNode = FocusNode();

  String? fullPhoneNumber;

  Widget pageCode(bool isLargeScreen, bool isLargeScreenWeb) {
    return Column(
      children: [
        sizedBoxH15(),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.transparent.withAlpha(50),
            borderRadius: BorderRadius.circular(16), // rounded corners
            boxShadow: [
              BoxShadow(
                color: Colors.white.withAlpha(20),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Image.asset(
              'assets/icon/warehouse.png',
              color: Colors.white,
            ),
          ),
        ),
        sizedBoxH15(),
        googleInterTextWeight4Font16(
          'Inventory Management',
          color: ColorTheme.color.textWhiteColor,
          fontSize: 28,
          fontWeight: FontWeight.w600,
        ),
        sizedBoxH5(),
        googleInterTextWeight4Font16(
          'Manage your inventory efficiently',
          color: ColorTheme.color.textWhiteColor,
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        sizedBoxH15(),
        registerCode(isLargeScreen, isLargeScreenWeb),
      ],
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
        children: [
          Center(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(50),
              ),
              width: 45,
              height: 45,
              child: ShaderMask(
                shaderCallback: (Rect bounds) {
                  return const LinearGradient(
                    colors: [Color.fromARGB(255, 2, 70, 166), Colors.white],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: [0.5, 0.5],
                  ).createShader(bounds);
                },
                child: Icon(
                  Icons.shield_sharp,
                  size: 26,
                  color: Colors.white, // base color, masked by shader colors
                ),
              ),
            ),
          ),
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
          Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                sizedBoxH10(),
                Row(
                  children: [
                    googleInterText(
                      'Email Address',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    googleInterText(
                      'Email Otp',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
                SizedBox(height: 4),
                MailForm(
                  mailController: _mailController,
                  isLargeScreen: isLargeScreen,
                  hasError: hasError,
                  otpMailController: _otpMailController,
                ),
                sizedBoxH15(),
                Row(
                  children: [
                    googleInterText(
                      'Password',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
                SizedBox(height: 4),
                textFormField(
                  _passwordController,
                  prefixIcon: Image.asset('assets/icon/lock.png', scale: 26),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  hintText: 'ABc123@345',
                  (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters long';
                    }
                    RegExp regex = RegExp(
                      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$',
                    );
                    if (!regex.hasMatch(value)) {
                      return 'Password must contain at least one uppercase letter, one number, and one special character';
                    }
                    return null;
                  },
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
                Row(
                  children: [
                    googleInterText(
                      'Confirm Password',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
                SizedBox(height: 4),
                textFormField(
                  _confirmPasswordController,
                  prefixIcon: Image.asset('assets/icon/lock.png', scale: 26),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  hintText: 'ABc123@345',
                  (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters long';
                    }
                    RegExp regex = RegExp(
                      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$',
                    );
                    if (!regex.hasMatch(value)) {
                      return 'Password must contain at least one uppercase letter, one number, and one special character';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    icon: Icon(
                      _confirmObscureText
                          ? Icons.visibility_off
                          : Icons.visibility,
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
                          onPressed: () async {
                            if (_formKey.currentState!.validate()) {
                              // materialRouteNavigator(
                              //   context,
                              //   RegisterDetailAuthScreen(
                              //     email: _mailController.text,
                              //     password: _passwordController.text,
                              //   ),
                              // );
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
                              // context.go('/loginPage');
                            },
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                children: [
                                  textSpan(
                                    'Already have an account?',
                                    fontSize: 14,
                                  ),
                                  textSpan(
                                    ' Login',
                                    fontSize: 14,
                                    color: const Color.fromRGBO(
                                      36,
                                      124,
                                      255,
                                      1,
                                    ),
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
                  ? Center(child: pageCode(isLargeScreen, isLargeScreenWeb))
                  : SafeArea(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(30, 15, 30, 0),
                        child: SingleChildScrollView(
                          child: pageCode(isLargeScreen, isLargeScreenWeb),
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
