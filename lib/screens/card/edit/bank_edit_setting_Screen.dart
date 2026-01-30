import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/space_widget_utils.dart' show sizedBoxH20;
import '../../../utils/theme/color/color_theme.dart';

class EditBankDetailsScreen extends StatefulWidget {
  final LoginModelApi user;

  static String routeName(String companyName) =>
      '/$companyName/settings/bank-detail/edit';

  const EditBankDetailsScreen({super.key, required this.user});

  @override
  State<EditBankDetailsScreen> createState() => _EditBankDetailsScreenState();
}

class _EditBankDetailsScreenState extends State<EditBankDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  /// Controllers
  late TextEditingController bankNameController;
  late TextEditingController accountNumberController;
  late TextEditingController branchController;
  late TextEditingController ifscController;

  final BusinessLoginController _controller = BusinessLoginController();

  @override
  void initState() {
    super.initState();

    bankNameController = TextEditingController(text: widget.user.bankName);
    accountNumberController = TextEditingController(
      text: widget.user.bankAccountNumber,
    );
    branchController = TextEditingController(text: widget.user.bankBranch);
    ifscController = TextEditingController(text: widget.user.ifsCode);
  }

  @override
  void dispose() {
    bankNameController.dispose();
    accountNumberController.dispose();
    branchController.dispose();
    ifscController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final success = await _controller.updateUserProfile(
      context: context,
      updatedFields: {
        "bankName": bankNameController.text.trim().toUpperCase(),
        "bankAccountNumber": accountNumberController.text.trim(),
        "bankBranch": branchController.text.trim().toUpperCase(),
        "ifsCode": ifscController.text.trim().toUpperCase(),
      },
    );

    if (success && mounted) context.pop();
    if (mounted) setState(() => _saving = false);
  }

  Widget _buildWeb(
    BuildContext context,
    bool isLargeScreen,
    LoginModelApi? user,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: buildHeroSection(user, isLargeScreen: isLargeScreen),
        ),
        const SizedBox(width: 16),
        Expanded(flex: 6, child: _sectionCard(isLargeScreen)),
      ],
    );
  }

  Widget _buildMobile(
    BuildContext context,
    bool isLargeScreen,
    LoginModelApi? user,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard(isLargeScreen),
        const SizedBox(height: 24),
        sizedBoxH20(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Edit Bank Details",
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            bool isLargeScreen = constraints.maxWidth > 900;
            if (isLargeScreen) {
              return _buildWeb(context, isLargeScreen, widget.user);
            } else {
              return _buildMobile(context, isLargeScreen, widget.user);
            }
          },
        ),
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          final isLargeScreen = constraints.maxWidth > 900;
          if (isLargeScreen) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.only(
              right: 16,
              left: 16,
              top: 4,
              bottom: 35,
            ),
            child: buttonWithIcon(
              'Save Changes',
              const Icon(Icons.save, color: Colors.white),
              onPressed: _saving ? null : _save,
            ),
          );
        },
      ),
    );
  }

  /// ---------------- SECTION CARD ----------------

  Widget _sectionCard(bool isLargeScreen) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                googleInterText(
                  'Bank Information',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
                const SizedBox(height: 20),

                _field(
                  "Bank Name *",
                  bankNameController,
                  inputFormatters: [UpperCaseTextFormatter()],
                ),

                const SizedBox(height: 16),
                _field(
                  "Account Number *",
                  accountNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 18,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return "Account number required";
                    }

                    if (v.length < 9) {
                      return "Account number must be at least 9 digits";
                    }

                    if (v.length > 18) {
                      return "Account number cannot exceed 18 digits";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),
                _field(
                  "Branch *",
                  branchController,
                  inputFormatters: [UpperCaseTextFormatter()],
                ),

                const SizedBox(height: 16),
                _field(
                  "IFSC Code *",
                  ifscController,
                  maxLength: 11,
                  inputFormatters: [UpperCaseTextFormatter()],
                  validator: (v) {
                    final value = v?.trim().toUpperCase() ?? '';

                    if (value.isEmpty) {
                      return "IFSC Code required";
                    }
                    if (value.length != 11) {
                      return "IFSC must be 11 characters";
                    }

                    final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
                    if (!ifscRegex.hasMatch(value)) {
                      return "Enter valid IFSC code";
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          isLargeScreen
              ? Padding(
                  padding: const EdgeInsets.only(
                    right: 16,
                    left: 16,
                    top: 4,
                    bottom: 35,
                  ),
                  child: buttonWithIcon(
                    'Save Changes',
                    const Icon(Icons.save, color: Colors.white),
                    onPressed: _saving ? null : _save,
                  ),
                )
              : const SizedBox.shrink(),
        ],
      ),
    );
  }

  /// ---------------- FIELD HELPER (SAME AS COMPANY) ----------------

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
    Function(String)? onChanged,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,

      maxLength: maxLength,
      keyboardType: keyboardType,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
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

/// ---------------- FORMATTER ----------------

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
