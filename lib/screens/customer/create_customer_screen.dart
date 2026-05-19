import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/model/customer_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/smart_email_field.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class CreateCustomerScreen extends StatefulWidget {
  final LoginModelApi user;
  const CreateCustomerScreen({super.key, required this.user});

  static String routeName(String companyName) =>
      '/$companyName/customers/add-customer';
  static String routePath(String companyName) =>
      '/$companyName/customers/add-customer';

  @override
  State<CreateCustomerScreen> createState() => _CreateCustomerScreenState();
}

class _CreateCustomerScreenState extends State<CreateCustomerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final CustomerControllersApi _customerControllerApi =
      CustomerControllersApi();
  // Controllers
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final TextEditingController _mailController = TextEditingController();
  final TextEditingController _customerAddressController =
      TextEditingController();
  final TextEditingController _customerGSTINController =
      TextEditingController();
  final TextEditingController _panController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  bool _isCreatingSale = false;
  bool _isLoading = false;

  Future<void> _createCustomer() async {
    if (_isCreatingSale) return;

    final name = _customerNameController.text.trim();
    final phone = _customerPhoneController.text.trim();

    // 🔴 Basic validation
    if (name.isEmpty || phone.isEmpty) {
      showAppSnackBar(context, "Name and phone are required");
      return;
    }

    setState(() => _isCreatingSale = true);

    try {
      final customer = CustomerModelApi(
        id: "",
        name: name,
        phone: phone,
        email: _mailController.text.trim().isEmpty
            ? null
            : _mailController.text.trim(),
        panNumber: _panController.text.trim().isEmpty
            ? null
            : _panController.text.trim().toUpperCase(),
        gstNumber: _customerGSTINController.text.trim().isEmpty
            ? null
            : _customerGSTINController.text.trim().toUpperCase(),
        address: _customerAddressController.text.trim().isEmpty
            ? null
            : _customerAddressController.text.trim(),
        addressComponents: {
          "street": _streetController.text.trim(),
          "city": _cityController.text.trim(),
          "state": _stateController.text.trim(),
          "postalCode": _postalCodeController.text.trim(),
          "country": _countryController.text.trim(),
        },
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      final result = await _customerControllerApi.createCustomer(
        context: context,
        customer: customer,
        webUri: webUri,
      );

      if (result != null) {
        if (mounted) {
          showAppSnackBar(
            context,
            "Customer created successfully",
            backgroundColor: Colors.green,
          );

          Navigator.pop(context, result); // ✅ return created customer
          if (Navigator.canPop(context)) {
            Navigator.pop(context, result);
          } else {
            _clearForm();
            showAppSnackBar(
              context,
              "Customer created successfully",
              backgroundColor: Colors.green,
            );
          }
        }
      }
    } catch (e) {
      debugPrint("Create customer error: $e");

      if (mounted) {
        showAppSnackBar(context, "Failed to create customer");
      }
    } finally {
      if (mounted) {
        setState(() => _isCreatingSale = false);
      }
    }
  }

  void _clearForm() {
    setState(() {
      _customerNameController.clear();
      _customerPhoneController.clear();
      _mailController.clear();
      _customerAddressController.clear();
      _customerGSTINController.clear();
      _panController.clear();
      _notesController.clear();

      _streetController.clear();
      _cityController.clear();
      _stateController.clear();
      _postalCodeController.clear();
      _countryController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : Scaffold(
            backgroundColor: const Color(0xFFF3F4F6),
            appBar: AppBar(
              backgroundColor: ColorTheme.color.warehouseBackgroundColor,
              title: googleInterText(
                "Create Customer",
                color: ColorTheme.color.textWhiteColor,
                fontWeight: FontWeight.w700,
                fontSize: 24,
              ),
              iconTheme: const IconThemeData(color: Colors.white),
              elevation: 6,
              centerTitle: true,
            ),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        ColorTheme.color.warehouseBackgroundColor.withAlpha(
                          700,
                        ),
                        ColorTheme.color.warehouseBackgroundColor.withAlpha(
                          200,
                        ),
                        ColorTheme.color.warehouseBackgroundColor,
                        Color(0xFF2575FC),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      Center(
                        child: googleInterText(
                          widget.user.companyName,
                          fontSize: 24,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: googleInterText(
                            'Create New Customer',
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Card(
                          color: const Color.fromARGB(231, 255, 255, 255),
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Form(
                              key: _formKey,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final bool isLargeScreen =
                                      constraints.maxWidth > 970;

                                  return isLargeScreen
                                      ? _buildDesktop()
                                      : _buildMobile();
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
  }

  Column left() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        textFieldHighLight('Customer Name'),
        textFormField(
          _customerNameController,
          prefixIcon: Icon(Icons.person),
          hintText: 'Customer Name',
          (value) {
            if (value == null || value.isEmpty) {
              return 'Customer name is required';
            }
            return null;
          },
        ),
        sizedBoxH15(),
        textFieldHighLight('Phone Number'),
        textFormField(
          _customerPhoneController,
          prefixIcon: Icon(Icons.phone),
          hintText: '9876543210',
          keyboardType: TextInputType.phone,
          maxLength: 10,
          (value) {
            if (value == null || value.isEmpty) {
              return 'Phone number is required';
            }
            if (value.length != 10) {
              return 'Phone number must be exactly 10 digits';
            }
            if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
              return 'Phone number must contain only digits';
            }
            if (!value.startsWith(RegExp(r'[6-9]'))) {
              return 'Phone number must start with 6, 7, 8, or 9';
            }
            return null;
          },
          //   Add prefix text
          prefixText: '+91 ',
        ),

        sizedBoxH15(),
        textFieldHighLight('Customer Email (Optional)'),
        SmartEmailField(
          controller: _mailController,
          hintText: 'Customer@gmail.com',
          domains: const [
            'gmail.com',
            'yahoo.com',
            'icloud.com',
            'outlook.com',
          ],
        ),
        sizedBoxH15(),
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
      ],
    );
  }

  Column right() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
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
        textFormField(
          _countryController,
          hintText: 'Enter country',
          prefixIcon: const Icon(Icons.public),
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter country';
            }
            return null;
          },
        ),
        sizedBoxH15(),
        textFieldHighLight('GST IN (Optional)'),
        textFormField(
          _customerGSTINController,
          prefixIcon: Icon(Icons.credit_card),
          inputFormatters: [UpperCaseTextFormatter()],
          hintText: 'GST IN',
          maxLength: 15,
          (value) {
            final v = value?.trim().toUpperCase() ?? '';
            if (v.isEmpty) return null;
            if (v.length != 15) {
              return 'GST number must be exactly 15 characters';
            }
            return null;
          },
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
            if (v.isEmpty) {
              return null;
            }
            if (v.length != 10) {
              return 'PAN must be 10 characters';
            }
            return null;
          },
          hintText: 'Enter your PAN number',
          maxLength: 10,
          prefixIcon: const Icon(Icons.card_membership),
          inputFormatters: [UpperCaseTextFormatter()],
        ),
        sizedBoxH15(),

        Divider(thickness: 2),

        textFieldHighLight('Notes'),
        textFormField(
          _notesController,
          prefixIcon: Icon(Icons.note),
          hintText: 'Notes (Optional)',
          minLines: 2,
          maxLines: 4,
          (value) => null,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: AppTextButton(
                buttonText: 'Clear',
                onPressed: _clearForm,
                gradientColors: ColorTheme.color.cancelButtonColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppTextButton(
                buttonText: _isCreatingSale ? 'Creating...' : 'Customer',
                onPressed: _isCreatingSale ? null : _createCustomer,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktop() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: left()),
        Container(
          width: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: Colors.transparent,
        ),
        Expanded(flex: 5, child: right()),
      ],
    );
  }

  Widget _buildMobile() {
    return Column(children: [left(), right()]);
  }
}
