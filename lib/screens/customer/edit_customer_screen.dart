import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/customer_controllers_api.dart';
import '../../api/model/customer_model_api.dart';
import '../../api/model/login_model_api.dart';
import '../../globals_variables.dart';
import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/form/smart_email_field.dart';
import '../../utils/form/textForm_form.dart';
import '../../utils/routes/app_route_utils.dart';
import '../../utils/routes/navigation_helper.dart';
import '../../utils/space_widget_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class EditCustomerScreen extends StatefulWidget {
  final LoginModelApi user;
  final Map<String, dynamic> customer;

  const EditCustomerScreen({
    super.key,
    required this.user,
    required this.customer,
  });

  @override
  State<EditCustomerScreen> createState() => _EditCustomerScreenState();
}

class _EditCustomerScreenState extends State<EditCustomerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final CustomerControllersApi _api = CustomerControllersApi();

  // Controllers
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final TextEditingController _mailController = TextEditingController();
  final TextEditingController _customerGSTINController =
      TextEditingController();
  final TextEditingController _panController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    final c = widget.customer;

    // Pre-fill existing data
    _customerNameController.text = c["name"] ?? "";
    _customerPhoneController.text = c["phone"] ?? "";
    _mailController.text = c["email"] ?? "";
    _panController.text = c["panNumber"] ?? "";
    _customerGSTINController.text = c["gstNumber"] ?? "";
    _notesController.text = c["notes"] ?? "";

    // Safely extract address components if they exist
    final addressComp = c["addressComponents"] ?? {};
    _streetController.text = addressComp["street"] ?? "";
    _cityController.text = addressComp["city"] ?? "";
    _stateController.text = addressComp["state"] ?? "";
    _postalCodeController.text = addressComp["postalCode"] ?? "";
    _countryController.text = addressComp["country"] ?? "";
  }

  Future<void> _updateCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final updatedCustomer = CustomerModelApi(
        id: widget.customer["_id"],
        name: _customerNameController.text.trim(),
        phone: _customerPhoneController.text.trim(),
        email: _mailController.text.trim().isEmpty
            ? null
            : _mailController.text.trim(),
        panNumber: _panController.text.trim().isEmpty
            ? null
            : _panController.text.trim().toUpperCase(),
        gstNumber: _customerGSTINController.text.trim().isEmpty
            ? null
            : _customerGSTINController.text.trim().toUpperCase(),
        address:
            null, // Using addressComponents instead for structural consistency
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

      final result = await _api.updateCustomer(
        context: context,
        customerId: widget.customer["_id"],
        customer: updatedCustomer,
        webUri: webUri,
      );

      if (result != null && mounted) {
        if (Navigator.canPop(context)) {
          context.pop(true); // mobile case
        }
        showAppSnackBar(
          context,
          "Customer updated successfully",
          backgroundColor: Colors.green,
        );
      }
    } catch (e) {
      debugPrint("Update customer error: $e");
      if (mounted) {
        showAppSnackBar(context, "Failed to update customer");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return
    //  _isLoading
    //     ? const Scaffold(body: Center(child: CircularProgressIndicator()))
    //     :
    Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Edit Customer",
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
                  ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
                  ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
                  ColorTheme.color.warehouseBackgroundColor,
                  const Color(0xFF2575FC),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: const [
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
                      'Edit Customer Details',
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
          prefixIcon: const Icon(Icons.person),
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
          prefixIcon: const Icon(Icons.phone),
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
          prefixIcon: const Icon(Icons.credit_card),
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

        const Divider(thickness: 2),

        textFieldHighLight('Notes'),
        textFormField(
          _notesController,
          prefixIcon: const Icon(Icons.note),
          hintText: 'Notes (Optional)',
          minLines: 2,
          maxLines: 4,
          (value) => null,
        ),
        const SizedBox(height: 20),

        /// Action Buttons
        Row(
          children: [
            if (!NavigationHelper.isDesktopWeb(context))
              Expanded(
                child: AppTextButton(
                  buttonText: 'Cancel',
                  onPressed: () => Navigator.pop(context),
                  gradientColors: ColorTheme.color.cancelButtonColor,
                ),
              ),

            SizedBox(width: NavigationHelper.isDesktopWeb(context) ? 0 : 8),

            Expanded(
              child: AppTextButton(
                buttonText: _isLoading ? 'Updating...' : 'Update',
                onPressed: _isLoading ? null : _updateCustomer,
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

class EditCustomerLoaderScreen extends StatefulWidget {
  final String customerId;

  const EditCustomerLoaderScreen({super.key, required this.customerId});

  @override
  State<EditCustomerLoaderScreen> createState() =>
      _EditCustomerLoaderScreenState();
}

class _EditCustomerLoaderScreenState extends State<EditCustomerLoaderScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final customer = await _api.getCustomerById(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
      );

      final user = await loadUserFromPref();

      if (customer != null && user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EditCustomerScreen(user: user, customer: customer),
          ),
        );
      }
    } catch (e) {
      debugPrint("Loader error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
