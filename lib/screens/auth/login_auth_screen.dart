import 'package:business_inventory_app/api/controllers/login_controllers_api.dart'
    show BusinessLoginController;
import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../api/model/login_model_api.dart';
import '../session/user_session.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/code/icons_code.dart';
import '../../utils/code/upper_part_code.dart';
import '../../utils/fonts/text_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../../utils/validation/password_validations.dart';

class LoginAuthScreen extends StatefulWidget {
  const LoginAuthScreen({super.key, this.user});
  final LoginModelApi? user;

  static String routeName = '/login-user';
  static String routePath = '/login-user';

  @override
  State<LoginAuthScreen> createState() => _LoginAuthScreenState();
}

class _LoginAuthScreenState extends State<LoginAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _mailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final BusinessLoginController _loginUserControllers =
      BusinessLoginController();

  bool _obscureText = true;
  bool hasMinLength = false;
  bool _isLoading = false;

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String selectedDomain = 'gmail.com';

  void _updateMail() {
    final text = _mailController.text;

    // Always keep only the part before '@'
    final local = text.split('@').first;

    final updated = local.isEmpty ? '' : '$local@$selectedDomain';

    _mailController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: local.length),
    );
  }

  @override
  void initState() {
    super.initState();

    if (UserSession.instance.value == null && widget.user != null) {
      UserSession.instance.value = widget.user;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      precacheImage(
        const AssetImage('assets/images/background_image.jpg'),
        context,
      );
    });
  }

  Form form() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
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
          textFormField(
            _mailController,
            prefixIcon: const Icon(Icons.email_rounded),
            autovalidateMode: AutovalidateMode.disabled,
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
                items: mailDomains.map((domain) {
                  return DropdownMenuItem<String>(
                    value: domain,
                    child: Text(
                      "@$domain",
                      style: const TextStyle(fontSize: 14),
                    ),
                  );
                }).toList(),
              ),
            ),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onChanged: (_) => _updateMail(),
          ),
          SizedBox(height: 15),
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
        ],
      ),
    );
  }

  Widget columnButton(bool isLargeScreenWeb) {
    return Column(
      children: [
        sizedBoxH10(),
        PasswordValidations(hasMinLength: hasMinLength),
        sizedBoxH10(),
        Align(
          alignment: Alignment.topRight,
          child: GestureDetector(
            onTap: () {
              // materialRouteNavigator(
              //   context,
              //   ForgetPasswordScreen(),
              // );
            },
            child: GestureDetector(
              onTap: () {
                isLargeScreenWeb
                    ? context.go('/forgot-password')
                    : context.push('/forgot-password');
              },
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: [
                    textSpan(
                      'Forget Password?',
                      fontSize: 14,
                      color: ColorTheme.color.warehouseBackgroundColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        sizedBoxH10(),
        AppTextButton(
          buttonText: _isLoading ? 'Logging in...' : 'Login',
          onPressed: _isLoading
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) {
                    //   print("⚠️ Form validation failed");
                    return;
                  }

                  setState(() => _isLoading = true);
                  try {
                    if (_formKey.currentState!.validate()) {
                      bool loginSuccess = await _loginUserControllers.loginUser(
                        context: context,
                        email: _mailController.text.trim(),
                        password: _passwordController.text.trim(),
                      );

                      if (loginSuccess) {
                        if (!mounted) return;

                        final pref = await SharedPreferences.getInstance();
                        final userJson = pref.getString('user');

                        if (userJson != null) {
                          final user = LoginModelApi.fromLogin(
                            jsonDecode(userJson),
                          );
                          UserSession.instance.setUser(user);

                          context.go('/dashboard', extra: user);
                        }
                      }
                    }
                  } catch (e) {
                    //    print("❌ Error during login: $e");
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
        ),

        sizedBoxH15(),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: GestureDetector(
                onTap: () {
                  isLargeScreenWeb
                      ? context.go('/registration')
                      : context.push('/registration');
                },
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    children: [
                      textSpan('Don\'t Have An Account?', fontSize: 14),
                      textSpan(
                        ' Create Account',
                        fontSize: 14,
                        color: ColorTheme.color.warehouseBackgroundColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(),
          ],
        ),
      ],
    );
  }

  Widget loginDetailWeb(bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // LEFT SIDE – 40%
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  shieldIcon(size: 30),
                  googleInterText(
                    'Login to your account',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  const SizedBox(height: 4),
                  googleInterText(
                    'Access your DashBoard',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ],
              ),
            ),

            // FULL HEIGHT DIVIDER
            Container(
              width: 1,
              color: Colors.grey[300],
              margin: const EdgeInsets.symmetric(horizontal: 24),
            ),

            // RIGHT SIDE – 60%
            Expanded(
              flex: 6,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  form(),
                  const SizedBox(height: 12),
                  columnButton(isLargeScreenWeb),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget loginDetails(bool isLargeScreenWeb) {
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
            'Login to your account',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          SizedBox(height: 4),
          googleInterText(
            'Access your DashBoard',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          sizedBoxH15(),
          form(),
          columnButton(isLargeScreenWeb),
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
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: MediaQuery.of(context).size.height,
                            maxWidth:
                                1100, // optional: keeps web UI centered & clean
                          ),
                          child: pageCode(
                            isLargeScreen,
                            isLargeScreenWeb,
                            loginDetailWeb(isLargeScreenWeb),
                          ),
                        ),
                      ),
                    )
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                          ),
                          child: pageCode(
                            isLargeScreen,
                            isLargeScreenWeb,
                            loginDetails(isLargeScreenWeb),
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
