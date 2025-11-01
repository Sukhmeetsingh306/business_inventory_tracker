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
import '../../utils/routes/navigation_routes.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../../utils/validation/password_validations.dart';
import '../../utils/validation/termsAndConditions_core.dart';
import 'info/company_auth_info_screen.dart';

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

  final passwordFocusNode = FocusNode();
  final passwordConfirmationFocusNode = FocusNode();

  String? fullPhoneNumber;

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
          Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                sizedBoxH10(),
                textFieldHighLight('Email Address'),
                SizedBox(height: 4),
                MailForm(
                  mailController: _mailController,
                  isLargeScreen: isLargeScreen,
                  hasError: hasError,
                  otpMailController: _otpMailController,
                ),
                sizedBoxH15(),
                textFieldHighLight('Password'),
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
                textFieldHighLight('Confirm Password'),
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
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              setState(() {
                                hasError = false;
                              });

                              // Collect all form data
                              final email = _mailController.text.trim();
                              final password = _passwordController.text.trim();

                              // Add more form fields as per your controllers here...

                              // Print the details for debugging
                              // print("Email: $email");
                              // print("Password: $password");
                              // Print other fields similarly

                              // Navigate using GoRouter and pass the data using extra
                              final routeParams = {
                                'email': email,
                                'password': password,
                                // include all other required form data here
                              };

                              if (isLargeScreenWeb) {
                                GoRouter.of(context).go(
                                  '/registration/company-info',
                                  extra: routeParams,
                                );
                              } else {
                                GoRouter.of(context).push(
                                  '/registration/company-info',
                                  extra: routeParams,
                                );
                              }

                              // Optionally, you can also use materialRouteNavigator to push the next screen widget
                              // Pass the data to the next screen constructor if needed
                              materialRouteNavigator(
                                context,
                                CompanyAuthInfoScreen(
                                  email: email,
                                  password: password,
                                  // pass other data if your next screen expects them
                                ),
                              );
                            } else {
                              setState(() {
                                hasError = true;
                              });
                              // Show error UI or messages
                              return;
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
                                  textSpan(
                                    'Already have an account?',
                                    fontSize: 14,
                                  ),
                                  textSpan(
                                    ' Login',
                                    fontSize: 14,
                                    color: ColorTheme
                                        .color
                                        .warehouseBackgroundColor,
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
                  ? Center(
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
