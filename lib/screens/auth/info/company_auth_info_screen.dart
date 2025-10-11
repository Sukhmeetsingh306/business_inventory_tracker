import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:go_router/go_router.dart';

import '../../../utils/code/icons_code.dart';
import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/fonts/text_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/routes/navigation_routes.dart';
import '../../../utils/space_widget_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../../utils/validation/termsAndConditions_core.dart';

class CompanyAuthInfoScreen extends StatefulWidget {
  const CompanyAuthInfoScreen({
    super.key,
    required this.email,
    required this.password,
  });
  final String email;
  final String password;

  static const String routeName = '/registration/company-info';
  static const String routePath = '/registration/company-info';

  @override
  State<CompanyAuthInfoScreen> createState() => _CompanyAuthInfoScreenState();
}

class _CompanyAuthInfoScreenState extends State<CompanyAuthInfoScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpPhoneController = TextEditingController();

  int descriptionCharCount = 0;
  bool hasError = false;
  bool otpPhoneSent = false;

  void _sendPhoneOTP() {
    if (_phoneController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please enter a valid Number')));
      return;
    }

    setState(() {
      otpPhoneSent = true;
    });
  }

  Widget companyDetail(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          shieldIcon(),
          googleInterText(
            'Create Company Account',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          SizedBox(height: 4),
          googleInterText(
            'Enter Company Details',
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
                textFieldHighLight('Company Name'),
                textFormField(
                  _companyController,
                  prefixIcon: Icon(Icons.business_rounded),
                  hintText: 'Eg: ABC Pvt Ltd',
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                sizedBoxH15(),
                textFieldHighLight('Company Description'),
                textFormField(
                  _descriptionController,
                  prefixIcon: Icon(Icons.description_rounded),
                  hintText: 'Description',
                  (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Description is required';
                    } else if (value.length < 50) {
                      return 'Minimum 50 characters required';
                    } else if (value.length > 200) {
                      return 'Maximum 200 characters allowed';
                    }
                    return null;
                  },
                  minLines: 2,
                  maxLines: 10,
                  maxLength: 200,
                  keyboardType: TextInputType.multiline,
                  onChanged: (value) {
                    setState(() {
                      descriptionCharCount = value.length;
                    });
                  },
                ),
                textFieldHighLight('Company Business Number'),
                FormField<PhoneNumber>(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (phone) {
                    if (_phoneController.text.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    return null;
                  },
                  builder: (state) {
                    return phoneNumber(
                      _phoneController,
                      prefixIcon: Icon(Icons.phone_rounded),
                      '1234567890',
                      errorText: state.errorText,
                      onChanged: (phone) {
                        state.didChange(phone);
                      },
                    );
                  },
                ),
                textFieldHighLight('Business Number OTP'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start, // important!
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          textFormField(
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            _otpPhoneController,
                            prefixIcon: Image.asset(
                              'assets/icon/number_otp.png',
                              scale: 19,
                            ),
                            hintText: 'Eg: 12345',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a valid OTP';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 10),
                    Column(
                      children: [
                        isLargeScreen
                            ? SizedBox(height: hasError ? 8 : 2)
                            : SizedBox(height: hasError ? 14 : 8),
                        AppTextButton(
                          onPressed: _sendPhoneOTP,
                          buttonText: 'OTP',
                          buttonWidth: 75,
                          buttonHeight: 45,
                          horizontalPadding: 0,
                          verticalPadding: 0,
                        ),
                      ],
                    ),
                  ],
                ),
                if (otpPhoneSent)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: googleInterText(
                      'OTP has been sent to your Business Number',
                      fontSize: 10,
                    ),
                  ),
                sizedBoxH15(),
              ],
            ),
          ),
          sizedBoxH20(),
          Column(
            children: [
              Center(child: TermsAndConditionsText()),
              sizedBoxH15(),
              AppTextButton(
                buttonText: 'Create Account',
                onPressed: () async {
                  isLargeScreenWeb
                      ? GoRouter.of(context).go(
                          '/registration/company-info/bank-tax-info',
                          extra: {
                            'companyName': _companyController.text,
                            'companyDescription': _descriptionController.text,
                            'companyPhone': _phoneController.text,
                          },
                        )
                      : GoRouter.of(context).push(
                          '/registration/company-info/bank-tax-info',
                          extra: {
                            'companyName': _companyController.text,
                            'companyDescription': _descriptionController.text,
                            'companyPhone': _phoneController.text,
                          },
                        );
                  //if (_formKey.currentState!.validate()) {
                  // if (isSeller) {
                  //   Navigator.pushNamed(context, '/sellerPage');
                  // } else {
                  //   Navigator.pushReplacementNamed(context, '/loginPage');
                  // }
                  //}
                },
              ),
            ],
          ),
          sizedBoxH10(),
          Column(
            children: [
              InkWell(
                onTap: () async {
                  if (Navigator.of(context).canPop()) {
                    pop(context);
                  } else {
                    context.go('/registration');
                  }
                },
                child: Center(
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      children: [
                        textSpan('Preview Details?', fontSize: 14),
                        textSpan(
                          ' Preview',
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
                      child: pageCode(
                        isLargeScreen,
                        isLargeScreenWeb,
                        companyDetail(isLargeScreen, isLargeScreenWeb),
                      ),
                    )
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        child: SingleChildScrollView(
                          child: pageCode(
                            isLargeScreen,
                            isLargeScreenWeb,
                            companyDetail(isLargeScreen, isLargeScreenWeb),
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
