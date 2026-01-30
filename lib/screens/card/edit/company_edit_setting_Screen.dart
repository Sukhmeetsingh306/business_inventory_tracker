import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/space_widget_utils.dart' show sizedBoxH20;
import '../../../utils/theme/color/color_theme.dart';

class EditCompanyDetailsScreen extends StatefulWidget {
  final LoginModelApi user;

  static String routeName(String companyName) =>
      '/$companyName/settings/company-detail/edit';

  const EditCompanyDetailsScreen({super.key, required this.user});

  @override
  State<EditCompanyDetailsScreen> createState() =>
      _EditCompanyDetailsScreenState();
}

class _EditCompanyDetailsScreenState extends State<EditCompanyDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  /// Controllers
  late TextEditingController companyNameController;
  late TextEditingController descriptionController;
  late TextEditingController phone1Controller;
  late TextEditingController phone2Controller;

  late TextEditingController streetController;
  late TextEditingController cityController;
  late TextEditingController stateController;
  late TextEditingController pincodeController;
  late TextEditingController countryController;

  int descriptionCount = 0;

  final BusinessLoginController _controller = BusinessLoginController();

  @override
  void initState() {
    super.initState();

    final numbers = widget.user.companyNumber;
    final addressParts = (widget.user.address ?? '').split(',');

    companyNameController = TextEditingController(
      text: widget.user.companyName,
    );

    descriptionController = TextEditingController(
      text: widget.user.companyDescription,
    );
    descriptionCount = descriptionController.text.length;

    phone1Controller = TextEditingController(
      text: numbers.isNotEmpty ? numbers[0].replaceAll('+91', '') : '',
    );

    phone2Controller = TextEditingController(
      text: numbers.length > 1 ? numbers[1].replaceAll('+91', '') : '',
    );

    streetController = TextEditingController(
      text: addressParts.isNotEmpty ? addressParts[0] : '',
    );
    cityController = TextEditingController(
      text: addressParts.length > 1 ? addressParts[1] : '',
    );
    stateController = TextEditingController(
      text: addressParts.length > 2 ? addressParts[2] : '',
    );
    pincodeController = TextEditingController(
      text: addressParts.length > 3 ? addressParts[3] : '',
    );
    countryController = TextEditingController(
      text: addressParts.length > 4 ? addressParts[4] : 'India',
    );
  }

  @override
  void dispose() {
    companyNameController.dispose();
    descriptionController.dispose();
    phone1Controller.dispose();
    phone2Controller.dispose();
    streetController.dispose();
    cityController.dispose();
    stateController.dispose();
    pincodeController.dispose();
    countryController.dispose();
    super.dispose();
  }

  String _buildAddress() {
    return [
      streetController.text.trim(),
      cityController.text.trim(),
      stateController.text.trim(),
      pincodeController.text.trim(),
      countryController.text.trim(),
    ].where((e) => e.isNotEmpty).join(', ');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final numbers = <String>[
      '+91${phone1Controller.text.trim()}',
      if (phone2Controller.text.trim().isNotEmpty)
        '+91${phone2Controller.text.trim()}',
    ];

    final success = await _controller.updateUserProfile(
      context: context,
      updatedFields: {
        "companyName": companyNameController.text.trim(),
        "companyDescription": descriptionController.text.trim(),
        "companyNumber": numbers,
        "address": _buildAddress(),
      },
    );

    if (success && mounted) context.pop();
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Edit Company",
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        centerTitle: true,
        foregroundColor: Colors.white,
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: Colors.white),
            )
          else
            TextButton(
              onPressed: _save,
              child: googleInterText(
                "UPDATE",
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            bool isLargeScreen = constraints.maxWidth > 900;
            if (isLargeScreen) {
              return _buildWeb(context, isLargeScreen, widget.user);
            } else {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _sectionCard(isLargeScreen),
                  const SizedBox(height: 24),
                  buttonWithIcon(
                    'Save Changes',
                    const Icon(Icons.save, color: Colors.white),
                    onPressed: _saving ? null : _save,
                  ),
                  sizedBoxH20(),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  Widget _leftPart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        googleInterText(
          'Company Information',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: ColorTheme.color.warehouseBackgroundColor,
        ),
        const SizedBox(height: 20),

        _field("Company Name *", companyNameController),

        const SizedBox(height: 16),
        _descriptionField(),

        const SizedBox(height: 16),
        _phoneField("Primary Contact *", phone1Controller),

        const SizedBox(height: 16),
        _phoneField("Secondary Contact (Optional)", phone2Controller),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _rightPart() {
    return Column(
      children: [
        googleInterText("Address", fontWeight: FontWeight.w600),

        const SizedBox(height: 12),
        _field("Street", streetController),
        const SizedBox(height: 12),
        _field("City", cityController),
        const SizedBox(height: 12),
        _field("State", stateController),
        const SizedBox(height: 12),
        _field(
          "Pincode",
          pincodeController,
          keyboardType: TextInputType.number,
          maxLength: 7,
        ),
        const SizedBox(height: 12),
        _field("Country", countryController),
      ],
    );
  }

  Widget _buildMobile(BuildContext context, bool isLargeScreen) {
    return Column(children: [_leftPart(), _rightPart()]);
  }

  Widget _buildWeb(
    BuildContext context,
    bool isLargeScreen,
    LoginModelApi? user,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: buildHeroSection(user, isLargeScreen: isLargeScreen),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 8),
              child: Column(
                children: [
                  _buildMobile(context, isLargeScreen),
                  SizedBox(height: 36),
                  buttonWithIcon(
                    'Save Changes',
                    const Icon(Icons.save, color: Colors.white),
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard(bool isLargeScreen) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: _buildMobile(context, isLargeScreen),
      ),
    );
  }

  Widget _descriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          "Description *",
          descriptionController,
          maxLines: 3,
          maxLength: 100,
          onChanged: (v) => setState(() => descriptionCount = v.length),
        ),
        // Align(
        //   alignment: Alignment.centerRight,
        //   child: Text(
        //     "$descriptionCount / 100",
        //     style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        //   ),
        // ),
      ],
    );
  }

  Widget _phoneField(String label, TextEditingController controller) {
    return _field(
      label,
      controller,
      keyboardType: TextInputType.phone,
      maxLength: 10,
      prefixText: '+91 ',
      validator: (v) {
        if (label.contains('*') && (v == null || v.length != 10)) {
          return "Enter valid 10-digit number";
        }
        return null;
      },
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
    Function(String)? onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator:
          validator ??
          (v) => label.contains('*') && (v == null || v.isEmpty)
              ? '$label required'
              : null,
    );
  }
}
