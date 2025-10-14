import 'package:business_inventory_app/utils/code/icons_code.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:flutter/material.dart';

import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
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
  });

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

  final TextEditingController _bankAccountController = TextEditingController();
  final TextEditingController _gstNumberController = TextEditingController();

  SingingCharacter? _character = SingingCharacter.proprietorship;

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
                  _bankAccountController,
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
                  _gstNumberController,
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
                        title: Text("Proprietorship"),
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
                        title: Text("Partnership"),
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
                      buttonText: 'Create Account',
                      onPressed: () async {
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
