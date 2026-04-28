import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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
  final TextEditingController _phone2Controller = TextEditingController();
  //final TextEditingController _otpPhoneController = TextEditingController();

  int descriptionCharCount = 0;
  bool hasError = false;
  bool otpPhoneSent = false;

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

  // void _sendPhoneOTP() {
  //   if (_phoneController.text.isEmpty) {
  //     ScaffoldMessenger.of(
  //       context,
  //     ).showSnackBar(SnackBar(content: Text('Please enter a valid Number')));
  //     return;
  //   }

  //   setState(() {
  //     otpPhoneSent = true;
  //   });
  // }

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
          'Enter Company Details',
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        sizedBoxH15(),
      ],
    );
  }

  Widget form(bool isLargeScreen, bool isLargeScreenWeb) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          sizedBoxH10(),
          textFieldHighLight('Company Name'),
          textFormField(
            _companyController,
            prefixIcon: Icon(Icons.business_rounded),
            hintText: 'Eg: ABC Pvt Ltd',
            autovalidateMode: AutovalidateMode.disabled,
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your name';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          Text(
            'Company Description (Deals in...)',
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.getFont(
              'Inter',
              color: ColorTheme.color.blackColor,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
              fontSize: 15,
            ),
          ),
          textFormField(
            _descriptionController,
            prefixIcon: Icon(Icons.description_rounded),
            hintText: 'Description',
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Description is required';
              } else if (value.length < 5) {
                return 'Minimum 10 characters required';
              } else if (value.length > 100) {
                return 'Maximum 100 characters allowed';
              }
              return null;
            },
            minLines: 2,
            maxLines: 5,
            maxLength: 100,
            keyboardType: TextInputType.multiline,
            onChanged: (value) {
              setState(() {
                descriptionCharCount = value.length;
              });
            },
          ),
          textFieldHighLight('Company Number (Primary)'),
          FormField<PhoneNumber>(
            autovalidateMode: AutovalidateMode.disabled,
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

          // textFieldHighLight('Number OTP'),
          // Row(
          //   crossAxisAlignment: CrossAxisAlignment.start, // important!
          //   children: [
          //     Expanded(
          //       child: Column(
          //         children: [
          //           textFormField(
          //             autovalidateMode:
          //                 AutovalidateMode.onUserInteraction,
          //             _otpPhoneController,
          //             prefixIcon: Image.asset(
          //               'assets/icon/number_otp.png',
          //               scale: 19,
          //             ),
          //             hintText: 'Eg: 12345',
          //             keyboardType: TextInputType.number,
          //             inputFormatters: [
          //               FilteringTextInputFormatter.digitsOnly,
          //             ],
          //             (value) {
          //               if (value == null || value.isEmpty) {
          //                 return 'Please enter a valid OTP';
          //               }
          //               return null;
          //             },
          //           ),
          //         ],
          //       ),
          //     ),
          //     SizedBox(width: 10),
          //     Column(
          //       children: [
          //         isLargeScreen
          //             ? SizedBox(height: hasError ? 8 : 2)
          //             : SizedBox(height: hasError ? 14 : 8),
          //         AppTextButton(
          //           onPressed: _sendPhoneOTP,
          //           buttonText: 'OTP',
          //           buttonWidth: 75,
          //           buttonHeight: 45,
          //           horizontalPadding: 0,
          //           verticalPadding: 0,
          //         ),
          //       ],
          //     ),
          //   ],
          // ),
          // if (otpPhoneSent)
          //   Padding(
          //     padding: const EdgeInsets.only(top: 4.0),
          //     child: googleInterText(
          //       'OTP has been sent to your Business Number',
          //       fontSize: 10,
          //     ),
          //   ),
          sizedBoxH15(),
          Text(
            'Secondary Company Number (Optional)',
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.getFont(
              'Inter',
              color: ColorTheme.color.blackColor,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
              fontSize: 15,
            ),
          ),
          FormField<PhoneNumber>(
            autovalidateMode: AutovalidateMode.disabled,
            validator: (phone) {
              return null;
            },
            builder: (state) {
              return phoneNumber(
                _phone2Controller,
                prefixIcon: const Icon(Icons.phone_rounded),
                '1234567890',
                errorText: state.errorText,
                onChanged: (phone) {
                  state.didChange(phone);
                },
              );
            },
          ),
          Center(child: TermsAndConditionsText()),
          sizedBoxH15(),
          AppTextButton(
            buttonText: 'Create Account',
            onPressed: () {
              if (!_formKey.currentState!.validate()) {
                return;
              }

              if (widget.email.isEmpty || widget.password.isEmpty) {
                return;
              }

              List<String> companyNumbers = [
                '+91${_phoneController.text.trim()}',
              ]; // Add +91 prefix
              if (_phone2Controller.text.isNotEmpty) {
                companyNumbers.add(
                  '+91${_phone2Controller.text.trim()}',
                ); // Add +91 prefix
              }

              final companyName = _companyController.text.trim();
              final companyDescription = _descriptionController.text.trim();

              final extraParams = {
                'email': widget.email,
                'password': widget.password,
                'companyName': companyName,
                'companyDescription': companyDescription,
                'companyNumber': companyNumbers,
              };

              if (isLargeScreenWeb) {
                GoRouter.of(context).go(
                  '/registration/company-info/bank-tax-info',
                  extra: extraParams,
                );
              } else {
                GoRouter.of(context).push(
                  '/registration/company-info/bank-tax-info',
                  extra: extraParams,
                );
              }
            },
          ),
          sizedBoxH10(),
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
    );
  }

  Widget companyDetailWeb(bool isLargeScreen, bool isLargeScreenWeb) {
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
            dividerVertical(),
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

  Widget companyDetail(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          info(),
          form(isLargeScreen, isLargeScreenWeb),
          sizedBoxH20(),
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
                          child: Column(
                            children: [
                              pageCode(
                                isLargeScreen,
                                isLargeScreenWeb,
                                companyDetailWeb(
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
