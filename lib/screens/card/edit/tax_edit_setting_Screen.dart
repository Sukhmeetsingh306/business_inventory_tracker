import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/space_widget_utils.dart' show sizedBoxH20;
import '../../../utils/theme/color/color_theme.dart';

class EditTaxDetailsScreen extends StatefulWidget {
  final LoginModelApi user;

  static String routeName(String companyName) =>
      '/$companyName/settings/tax-detail/edit';

  const EditTaxDetailsScreen({super.key, required this.user});

  @override
  State<EditTaxDetailsScreen> createState() => _EditTaxDetailsScreenState();
}

class _EditTaxDetailsScreenState extends State<EditTaxDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late TextEditingController panController;
  late TextEditingController gstController;

  final BusinessLoginController _controller = BusinessLoginController();

  @override
  void initState() {
    super.initState();
    panController = TextEditingController(text: widget.user.panNumber);
    gstController = TextEditingController(text: widget.user.gstNumber ?? '');
  }

  @override
  void dispose() {
    panController.dispose();
    gstController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final gstText = gstController.text.trim().toUpperCase();

      final Map<String, dynamic> updatedFields = {
        "panNumber": panController.text.trim().toUpperCase(),

        "gstNumber": gstText.isEmpty ? null : gstText,
      };

      final success = await _controller.updateUserProfile(
        context: context,
        updatedFields: updatedFields,
      );

      if (success && mounted) {
        context.pop();
      }
    } catch (e) {
      debugPrint("GST update error: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Edit Tax Details",
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        centerTitle: true,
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionCard(),
            const SizedBox(height: 24),
            buttonWithIcon(
              'Save Changes',
              const Icon(Icons.save, color: Colors.white),
              onPressed: _saving ? null : _save,
            ),
            sizedBoxH20(),
          ],
        ),
      ),
    );
  }

  /// ---------------- UI ----------------

  Widget _sectionCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Tax Information',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ColorTheme.color.warehouseBackgroundColor,
            ),
            const SizedBox(height: 20),
            _panField(),
            const SizedBox(height: 16),
            _gstField(),
          ],
        ),
      ),
    );
  }

  Widget _panField() {
    return TextFormField(
      controller: panController,
      maxLength: 10,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [UpperCaseTextFormatter()],
      decoration: _decoration('PAN Number *'),
      validator: (v) {
        final value = v?.trim().toUpperCase() ?? '';

        if (value.isEmpty) {
          return 'PAN is required';
        }

        if (value.length < 10) {
          return 'PAN must be 10 characters';
        }

        return null;
      },
    );
  }

  Widget _gstField() {
    return TextFormField(
      controller: gstController,
      maxLength: 15,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
        UpperCaseTextFormatter(),
      ],
      decoration: _decoration('GST Number (Optional)'),
      validator: (v) {
        final value = v?.trim() ?? '';
        if (value.isEmpty) return null;

        if (value.length != 15) {
          return 'GST number must be exactly 15 characters';
        }
        return null;
      },
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
