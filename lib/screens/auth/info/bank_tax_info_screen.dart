import 'package:business_inventory_app/utils/code/icons_code.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/fonts/text_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/routes/navigation_routes.dart';
import '../../../utils/space_widget_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../../utils/validation/termsAndConditions_core.dart';
import 'company_address_info_screen.dart';

enum SingingCharacter { proprietorship, partnership }

class BankTaxInfoScreen extends StatefulWidget {
  const BankTaxInfoScreen({
    super.key,
    required this.companyName,
    required this.companyDescription,
    required this.companyNumber,
    required this.email,
    required this.password,
  });

  final String email;
  final String password;
  final String companyName;
  final String companyDescription;
  final List<String> companyNumber;

  static const String routeName = '/registration/company-info/bank-tax-info';
  static const String routePath = '/registration/company-info/bank-tax-info';

  @override
  State<BankTaxInfoScreen> createState() => _BankTaxInfoScreenState();
}

class _BankTaxInfoScreenState extends State<BankTaxInfoScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _bankAccountController = TextEditingController();
  final TextEditingController _bankBranchController = TextEditingController();
  final TextEditingController _ifsCodeController = TextEditingController();
  final TextEditingController _gstNumberController = TextEditingController();
  final TextEditingController _panController = TextEditingController();

  SingingCharacter? _character = SingingCharacter.proprietorship;

  bool _isLoading = false;

  //String? _selectedType;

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
          'Bank & Tax Details',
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
        children: [
          textFieldHighLight('Bank Name'),
          textFormField(
            _bankNameController,
            hintText: 'Enter your bank name',
            prefixIcon: Image.asset('assets/icon/bank.png', scale: 19),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your bank name';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Bank Account Number'),
          textFormField(
            _bankAccountController,
            hintText: 'Enter your bank account number',
            keyboardType: TextInputType.number,
            prefixIcon: Icon(Icons.account_balance),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your bank account number';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Bank Branch'),
          textFormField(
            _bankBranchController,
            hintText: 'Enter your bank branch',
            prefixIcon: Icon(Icons.location_city),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your bank branch';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('IFS Code'),
          textFormField(
            _ifsCodeController,
            hintText: 'IFCCo5985501',
            prefixIcon: Icon(Icons.code),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your IFC Code';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Company Type'),
          RadioGroup<SingingCharacter>(
            groupValue: _character,
            onChanged: (SingingCharacter? value) {
              setState(() {
                _character = value;
              });
            },
            child: Column(
              children: <Widget>[
                ListTile(
                  title: googleInterText("Proprietorship", fontSize: 15),
                  leading: Radio<SingingCharacter>(
                    value: SingingCharacter.proprietorship,
                    fillColor: WidgetStateColor.resolveWith((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.selected)) {
                        return ColorTheme.color.warehouseBackgroundColor;
                      } else {
                        return Colors.black;
                      }
                    }),
                  ),
                ),
                ListTile(
                  title: googleInterText("Partnership", fontSize: 15),
                  selectedColor: ColorTheme.color.warehouseBackgroundColor,
                  leading: Radio<SingingCharacter>(
                    value: SingingCharacter.partnership,
                    fillColor: WidgetStateColor.resolveWith((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.selected)) {
                        return ColorTheme.color.warehouseBackgroundColor;
                      } else {
                        return Colors.black;
                      }
                    }),
                  ),
                ),
              ],
            ),
          ),
          sizedBoxH15(),
          Row(
            children: [
              textFieldHighLight('PAN Number '),
              googleInterText(
                '(Optional)',
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ],
          ),
          textFormField(
            _panController,
            (value) {
              final v = value?.trim().toUpperCase() ?? '';

              // 1️⃣ Empty
              if (v.isEmpty) {
                return null;
              }

              // 2️⃣ Length
              if (v.length != 10) {
                return 'PAN must be 10 characters';
              }

              // 3️⃣ Format
              // final panRegex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
              // if (!panRegex.hasMatch(v)) {
              //   return 'Enter valid PAN (ABCDE1234F)';
              // }

              return null;
            },
            hintText: 'Enter your PAN number',
            maxLength: 10,
            prefixIcon: const Icon(Icons.card_membership),
            inputFormatters: [UpperCaseTextFormatter()],
          ),

          sizedBoxH15(),
          Row(
            children: [
              textFieldHighLight('GST Number '),
              googleInterText(
                '(Optional)',
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ],
          ),
          textFormField(
            _gstNumberController,
            (value) {
              final v = value?.trim().toUpperCase() ?? '';

              // ✅ Optional
              if (v.isEmpty) return null;

              if (v.length != 15) {
                return 'GST number must be exactly 15 characters';
              }

              return null;
            },
            hintText: 'Enter your tax identification number (optional)',
            prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
            maxLength: 15,
            inputFormatters: [UpperCaseTextFormatter()],
          ),

          sizedBoxH20(),
          Column(
            children: [
              Center(child: TermsAndConditionsText()),
              sizedBoxH15(),
              AppTextButton(
                buttonText: _isLoading ? 'Creating...' : 'Create Account',
                onPressed: _isLoading
                    ? null
                    : () {
                        if (_formKey.currentState!.validate()) {
                          // Validate previous step data
                          // if (widget.companyName.isEmpty ||
                          //     widget.companyDescription.isEmpty ||
                          //     widget.companyNumber.isEmpty) {
                          //   if (context.mounted) {
                          //     ScaffoldMessenger.of(context).showSnackBar(
                          //       const SnackBar(
                          //         content: Text(
                          //           "Some fields are missing from previous step.",
                          //         ),
                          //       ),
                          //     );
                          //   }
                          //   return;
                          // }

                          // Validate company type is selected
                          if (_character == null) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Please select a company type.",
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          // // Debug print all data being passed
                          // print('=== Navigating to Address Screen ===');
                          // print('Email: ${widget.email}');
                          // print('Password: ${widget.password}');
                          // print('Company Name: ${widget.companyName}');
                          // print(
                          //   'Company Description: ${widget.companyDescription}',
                          // );
                          // print('Company Phone: ${widget.companyPhone}');
                          // print(
                          //   'Bank Name: ${_bankNameController.text.trim()}',
                          // );
                          // print(
                          //   'Bank Account: ${_bankAccountController.text.trim()}',
                          // );
                          // print(
                          //   'IFS Code: ${_ifsCodeController.text.trim()}',
                          // );
                          // print(
                          //   'Company Type: ${_character.toString().split('.').last}',
                          // );
                          // print(
                          //   'GST Number: ${_gstNumberController.text.trim().isEmpty ? 'null' : _gstNumberController.text.trim()}',
                          // );
                          // print('===================================');

                          // Navigate to CompanyAddressScreen with all data
                          if (isLargeScreen) {
                            context.go(
                              CompanyAddressScreen.routePath,
                              extra: {
                                'email': widget.email,
                                'password': widget.password,
                                'companyName': widget.companyName,
                                'companyDescription': widget.companyDescription,
                                'companyNumber': widget.companyNumber,
                                'bankName': _bankNameController.text.trim(),
                                'bankAccountNumber': _bankAccountController.text
                                    .trim(),
                                'bankBranch': _bankBranchController.text,
                                'ifsCode': _ifsCodeController.text.trim(),
                                'companyType': _character
                                    .toString()
                                    .split('.')
                                    .last,
                                'gstNumber':
                                    _gstNumberController.text.trim().isEmpty
                                    ? null
                                    : _gstNumberController.text.trim(),
                                'panNumber': _panController.text.trim().isEmpty
                                    ? null
                                    : _panController.text.trim(),
                              },
                            );
                          } else {
                            context.push(
                              CompanyAddressScreen.routePath,
                              extra: {
                                'email': widget.email,
                                'password': widget.password,
                                'companyName': widget.companyName,
                                'companyDescription': widget.companyDescription,
                                'companyNumber': widget.companyNumber,
                                'bankName': _bankNameController.text.trim(),
                                'bankAccountNumber': _bankAccountController.text
                                    .trim(),
                                'bankBranch': _bankBranchController.text,
                                'ifsCode': _ifsCodeController.text.trim(),
                                'companyType': _character
                                    .toString()
                                    .split('.')
                                    .last,
                                'gstNumber':
                                    _gstNumberController.text.trim().isEmpty
                                    ? null
                                    : _gstNumberController.text.trim(),
                                'panNumber': _panController.text.trim().isEmpty
                                    ? null
                                    : _panController.text.trim(),
                              },
                            );
                          }
                        }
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

  Widget bankTaxDetailWeb(bool isLargeScreen, bool isLargeScreenWeb) {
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

  Widget bankTaxDetail(bool isLargeScreen, bool isLargeScreenWeb) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(children: [info(), form(isLargeScreen, isLargeScreenWeb)]),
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
                                bankTaxDetailWeb(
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
                            bankTaxDetail(isLargeScreen, isLargeScreenWeb),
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
