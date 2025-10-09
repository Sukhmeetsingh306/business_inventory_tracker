import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../utils/fonts/text_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/theme/color/color_theme.dart';
import '../../utils/validation/password_validations.dart';

class LoginAuthScreen extends StatefulWidget {
  const LoginAuthScreen({super.key});

  static String routeName = '/login-user';
  static String routePath = '/login-user';

  @override
  State<LoginAuthScreen> createState() => _LoginAuthScreenState();
}

class _LoginAuthScreenState extends State<LoginAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _mailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  //final LoginUserControllers _loginUserControllers = LoginUserControllers();

  bool _obscureText = true;
  bool hasMinLength = false;

  final List<String> mailDomains = [
    'gmail.com',
    'yahoo.com',
    'icloud.com',
    'outlook.com',
  ];
  String selectedDomain = 'gmail.com';

  void _updateMail() {
    String mail = _mailController.text.split('@')[0];
    _mailController.text = '$mail@$selectedDomain';
    _mailController.selection = TextSelection.fromPosition(
      TextPosition(offset: mail.length),
    );
  }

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
        loginDetails(isLargeScreenWeb),
      ],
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
          Form(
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
              ],
            ),
          ),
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
          sizedBoxH10(),
          AppTextButton(
            buttonText: "Login ",
            onPressed: () async {
              //context.go('/sellerLoginPage');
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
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
