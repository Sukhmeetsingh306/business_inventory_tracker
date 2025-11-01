import 'package:business_inventory_app/api/controllers/login_controllers_api.dart';
import 'package:business_inventory_app/utils/code/icons_code.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';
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

enum SingingCharacter { proprietorship, partnership }

class BankTaxInfoScreen extends StatefulWidget {
  const BankTaxInfoScreen({
    super.key,
    required this.companyName,
    required this.companyDescription,
    required this.companyPhone,
    required this.email,
    required this.password,
  });

  final String email;
  final String password;
  final String companyName;
  final String companyDescription;
  final String companyPhone;

  static const String routeName = '/registration/company-info/bank-tax-info';
  static const String routePath = '/registration/company-info/bank-tax-info';

  @override
  State<BankTaxInfoScreen> createState() => _BankTaxInfoScreenState();
}

class _BankTaxInfoScreenState extends State<BankTaxInfoScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _bankAccountController = TextEditingController();
  final TextEditingController _ifsCodeController = TextEditingController();
  final TextEditingController _gstNumberController = TextEditingController();

  final BusinessLoginController _loginController = BusinessLoginController();

  SingingCharacter? _character = SingingCharacter.proprietorship;

  bool _isLoading = false;

  //String? _selectedType;

  Widget bankTaxDetail(bool isLargeScreen, bool isLargeScreenWeb) {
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
            'Bank & Tax Details',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          sizedBoxH15(),
          Form(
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
                  (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your bank account number';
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
                        selectedColor:
                            ColorTheme.color.warehouseBackgroundColor,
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
                  hintText: 'Enter your tax identification number (optional)',
                  prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
                  (value) {
                    // No validation error if empty, only check if non-empty and invalid
                    if (value != null && value.isNotEmpty) {
                      // Add GST format validation here if needed
                      // e.g., regex checks if GST number pattern matches
                      // if (!isValidGST(value)) return 'Invalid GST number format';
                    }
                    return null;
                  },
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
                          : () async {
                              if (_formKey.currentState!.validate()) {
                                if (widget.companyName.isEmpty ||
                                    widget.companyDescription.isEmpty ||
                                    widget.companyPhone.isEmpty) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Some fields are missing from previous step.",
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }

                                print(widget.email);
                                print(widget.password);
                                print(widget.companyName);
                                print(widget.companyDescription);
                                print(widget.companyPhone);
                                print(_bankNameController.text.trim());
                                print(_bankAccountController.text.trim());
                                print(_ifsCodeController.text.trim());
                                print(
                                  _gstNumberController.text.trim().isEmpty
                                      ? null
                                      : _gstNumberController.text.trim(),
                                );

                                // Call your registerUser method with collected data
                                await _loginController.registerUser(
                                  context: context,
                                  email: widget.email,
                                  password: widget.password,
                                  companyName: widget.companyName,
                                  companyDescription: widget.companyDescription,
                                  companyNumber: widget.companyPhone,
                                  bankName: _bankNameController.text.trim(),
                                  bankAccountNumber: _bankAccountController.text
                                      .trim(),
                                  ifsCode: _ifsCodeController.text.trim(),
                                  companyType: _character
                                      .toString()
                                      .split('.')
                                      .last
                                      .toLowerCase(),
                                  gstNumber: _gstNumberController.text.trim(),
                                  address: '',
                                );

                                if (mounted) {
                                  setState(() {
                                    _formKey.currentState!.reset();
                                  });

                                  context.go('/login-user');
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
                                color:
                                    ColorTheme.color.warehouseBackgroundColor,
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
                        bankTaxDetail(isLargeScreen, isLargeScreenWeb),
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
