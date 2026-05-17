import 'package:business_inventory_app/api/controllers/login_controllers_api.dart';
import 'package:business_inventory_app/utils/code/icons_code.dart';
import 'package:business_inventory_app/utils/code/text_code.dart';
import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../utils/code/upper_part_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/fonts/text_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/form/textForm_form.dart';
import '../../../utils/routes/navigation_routes.dart';
import '../../../utils/space_widget_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../../utils/validation/termsAndConditions_core.dart';
import 'bank_tax_info_screen.dart';

enum AddressField { street, city, state, postalCode, country }

class CompanyAddressScreen extends StatefulWidget {
  const CompanyAddressScreen({
    super.key,
    required this.email,
    required this.password,
    required this.companyName,
    required this.companyDescription,
    required this.companyNumber,
    required this.bankName,
    required this.bankAccountNumber,
    required this.ifsCode,
    required this.companyType,
    this.panNumber,
    required this.bankBranch,
    this.gstNumber,
  });

  final String email;
  final String password;
  final String? panNumber;
  final String companyName;
  final String companyDescription;
  final List<String> companyNumber;
  final String bankName;
  final String bankAccountNumber;
  final String ifsCode;
  final String companyType;
  final String? gstNumber;
  final String bankBranch;

  static const String routeName = '/registration/company-info/address';
  static const String routePath = '/registration/company-info/address';

  @override
  State<CompanyAddressScreen> createState() => _CompanyAddressScreenState();
}

class _CompanyAddressScreenState extends State<CompanyAddressScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  final BusinessLoginController _loginController = BusinessLoginController();

  bool _isLoading = false;

  @override
  void dispose() {
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  String _buildFullAddress() {
    List<String> addressParts = [];

    Map<AddressField, TextEditingController> controllerMap = {
      AddressField.street: _streetController,
      AddressField.city: _cityController,
      AddressField.state: _stateController,
      AddressField.postalCode: _postalCodeController,
      AddressField.country: _countryController,
    };

    for (var field in AddressField.values) {
      switch (field) {
        case AddressField.street:
        case AddressField.city:
        case AddressField.state:
        case AddressField.postalCode:
        case AddressField.country:
          final text = controllerMap[field]!.text.trim();
          if (text.isNotEmpty) {
            addressParts.add(text);
          }
          break;
      }
    }

    return addressParts.join(', ');
  }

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
        const SizedBox(height: 4),
        googleInterText(
          'Company Address',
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
          textFieldHighLight('Street Address'),
          textFormField(
            _streetController,
            hintText: 'Enter street address',
            prefixIcon: const Icon(Icons.home_outlined),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter street address';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('City'),
          textFormField(
            _cityController,
            hintText: 'Enter city',
            prefixIcon: const Icon(Icons.location_city),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter city';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('State/Province'),
          textFormField(
            _stateController,
            hintText: 'Enter state or province',
            prefixIcon: const Icon(Icons.map_outlined),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter state/province';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Postal Code'),
          textFormField(
            _postalCodeController,
            hintText: 'Enter postal code',
            keyboardType: TextInputType.number,
            prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter postal code';
              }
              if (value.length < 5) {
                return 'Postal code must be at least 5 digits';
              }
              return null;
            },
          ),
          sizedBoxH15(),
          textFieldHighLight('Country'),

          FormField<String>(
            validator: (value) {
              if (_countryController.text.isEmpty) {
                return 'Please select country';
              }

              return null;
            },

            builder: (state) {
              return InkWell(
                onTap: () {
                  showCountryPicker(
                    context: context,

                    showPhoneCode: false,

                    countryListTheme: CountryListThemeData(
                      borderRadius: BorderRadius.circular(20),

                      inputDecoration: InputDecoration(
                        hintText: 'Search country',

                        prefixIcon: const Icon(Icons.search),

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    onSelect: (Country country) {
                      setState(() {
                        _countryController.text = country.name;
                      });

                      state.didChange(country.name);
                    },
                  );
                },

                child: InputDecorator(
                  decoration: InputDecoration(
                    hintText: 'Select country',

                    prefixIcon: const Icon(Icons.public),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),

                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),

                    errorText: state.errorText,

                    filled: true,
                    fillColor: Colors.transparent,

                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 16,
                    ),
                  ),

                  child: Text(
                    _countryController.text.isEmpty
                        ? 'Select country'
                        : _countryController.text,

                    style: GoogleFonts.getFont(
                      'Inter',
                      color: _countryController.text.isEmpty
                          ? Colors.grey
                          : Colors.black,

                      fontWeight: FontWeight.w400,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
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
                          setState(() {
                            _isLoading = true;
                          });

                          // Build complete address
                          String fullAddress = _buildFullAddress();
                          final addressComponents = {
                            'street': _streetController.text.trim(),
                            'city': _cityController.text.trim(),
                            'state': _stateController.text.trim(),
                            'postalCode': _postalCodeController.text.trim(),
                            'country': _countryController.text.trim().isEmpty
                                ? 'India'
                                : _countryController.text.trim(),
                          };

                          // print('=== Registration Data ===');
                          // print('Email: ${widget.email}');
                          // print('Password: ${widget.password}');
                          // print('Company Name: ${widget.companyName}');
                          // print(
                          //   'Description: ${widget.companyDescription}',
                          // );
                          // print('Phone: ${widget.companyPhone}');
                          // print('Bank Name: ${widget.bankName}');
                          // print('Account: ${widget.bankAccountNumber}');
                          // print('IFS Code: ${widget.ifsCode}');
                          // print('Company Type: ${widget.companyType}');
                          // print('GST: ${widget.gstNumber}');
                          // print('Full Address: $fullAddress');
                          // print('========================');

                          try {
                            // Call registerUser with all collected data
                            await _loginController.registerUser(
                              context: context,
                              email: widget.email,
                              password: widget.password,
                              companyName: widget.companyName,
                              companyDescription: widget.companyDescription,
                              companyNumber: widget.companyNumber,
                              bankName: widget.bankName,
                              bankAccountNumber: widget.bankAccountNumber,
                              ifsCode: widget.ifsCode,
                              companyType: widget.companyType,
                              gstNumber: widget.gstNumber ?? '',
                              address: fullAddress,
                              panNumber: widget.panNumber ?? '',
                              bankBranch: widget.bankBranch,
                              addressComponents: addressComponents,
                            );

                            if (mounted) {
                              setState(() {
                                _isLoading = false;
                              });

                              // Navigate to login after successful registration
                              context.go('/login-user');
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() {
                                _isLoading = false;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Registration failed: ${e.toString()}',
                                  ),
                                ),
                              );
                            }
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
                onTap: () {
                  if (Navigator.of(context).canPop()) {
                    pop(context);
                  } else {
                    context.go(BankTaxInfoScreen.routePath);
                  }
                },
                child: Center(
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      children: [
                        textSpan('Preview Details?', fontSize: 14),
                        textSpan(
                          ' Previous',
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
        ],
      ),
    );
  }

  Widget addressDetailFormWeb(bool isLargeScreen, bool isLargeScreenWeb) {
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

  Widget addressDetailForm(bool isLargeScreen, bool isLargeScreenWeb) {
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
                                addressDetailFormWeb(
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
                            addressDetailForm(isLargeScreen, isLargeScreenWeb),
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
