import 'dart:convert';
import 'package:business_inventory_app/utils/code/icons_code.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:go_router/go_router.dart';

import '../../../globals_variables.dart';
import '../../../utils/code/text_code.dart';
import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/fonts/text_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/space_widget_utils.dart';
import '../../../utils/theme/color/color_theme.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  const ResetPasswordScreen({super.key, required this.email});

  static const String routeName = '/reset-password';
  static String routePath = '/reset-password';

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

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

  @override
  void dispose() {
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> resetPassword() async {
    setState(() => loading = true);

    final response = await http.post(
      Uri.parse('$webUri/owner/forgot-password/reset'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': widget.email,
        'newPassword': passwordController.text.trim(),
      }),
    );

    setState(() => loading = false);

    if (response.statusCode == 200) {
      context.go('/login-user');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Password reset failed')));
    }
  }

  Widget info() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        shieldIcon(),
        googleInterText(
          'Reset Password',
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        const SizedBox(height: 4),
        googleInterText(
          'Set a new secure password',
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
          textFieldHighLight('New Password'),
          const SizedBox(height: 4),
          textFormField(
            passwordController,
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
              // Optional stronger validation similar to register screen. [web:41]
              final regex = RegExp(
                r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$',
              );
              if (!regex.hasMatch(value)) {
                return 'Include uppercase, lowercase, number, and special character';
              }
              return null;
            },
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            obscureText: _obscurePassword,
          ),

          sizedBoxH15(),

          textFieldHighLight('Confirm Password'),
          const SizedBox(height: 4),
          textFormField(
            confirmController,
            prefixIcon: Image.asset('assets/icon/lock.png', scale: 26),
            autovalidateMode: AutovalidateMode.disabled,
            hintText: 'ABc123@345',
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please confirm your password';
              }
              if (value != passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirm ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _obscureConfirm = !_obscureConfirm;
                });
              },
            ),
            obscureText: _obscureConfirm,
          ),

          sizedBoxH20(),

          AppTextButton(
            buttonText: loading ? 'Updating...' : 'Update Password',
            onPressed: loading
                ? null
                : () {
                    if (_formKey.currentState!.validate()) {
                      resetPassword();
                    }
                  },
          ),

          sizedBoxH15(),
          Center(
            child: GestureDetector(
              onTap: () => context.go('/login-user'),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: [
                    textSpan('Back to?', fontSize: 14),
                    textSpan(
                      ' Login Page',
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
    );
  }

  Widget _resetCardWeb(bool isLargeScreen, bool isLargeScreenWeb) {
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

  Widget _resetCard(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Optional: reuse same top icon style as register (e.g. shieldIcon())
          // shieldIcon(),
          info(),
          form(isLargeScreen, isLargeScreenWeb),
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
          // Same background style as RegisterAuthScreen / ForgotPasswordScreen. [web:56]
          Image.asset('assets/images/background_image.jpg', fit: BoxFit.cover),
          Container(
            color: ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final isLargeScreen = constraints.maxWidth > 900;
              final isLargeScreenWeb = constraints.maxWidth > 450;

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
                            _resetCardWeb(isLargeScreen, isLargeScreenWeb),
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
                            _resetCard(isLargeScreen, isLargeScreenWeb),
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
