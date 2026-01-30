import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/code/text_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/space_widget_utils.dart' show sizedBoxH20;
import '../../../utils/theme/color/color_theme.dart';
import '../user_setting_screen.dart';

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
      final panNumber = panController.text.trim().toUpperCase();

      final Map<String, dynamic> updatedFields = {
        "panNumber": panNumber.isEmpty ? null : panNumber,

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
        Expanded(flex: 6, child: _buildMobile(isLargeScreen)),
      ],
    );
  }

  Widget _buildMobile(bool isLargeScreen) {
    return Form(
      key: _formKey,
      child: isLargeScreen
          ? Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: _sectionCard(isLargeScreen),
                    ),
                  ),
                  isLargeScreen
                      ? Padding(
                          padding: const EdgeInsets.only(
                            right: 16,
                            left: 16,
                            top: 4,
                            bottom: 30,
                          ),
                          child: buttonWithIcon(
                            'Save Changes',
                            const Icon(Icons.save, color: Colors.white),
                            onPressed: _saving ? null : _save,
                          ),
                        )
                      : SizedBox(),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _sectionCard(isLargeScreen),
                ),
                const SizedBox(height: 24),
                sizedBoxH20(),
              ],
            ),
    );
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
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isLargeScreen = constraints.maxWidth > 900;
          if (isLargeScreen) {
            return _buildWeb(context, isLargeScreen, widget.user);
          } else {
            return _buildMobile(isLargeScreen);
          }
        },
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

  /// ---------------- UI ----------------

  Widget _sectionCard(bool isLargeScreen) {
    return Padding(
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
    );
  }

  Widget _panField() {
    return TextFormField(
      controller: panController,
      maxLength: 10,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
        UpperCaseTextFormatter(),
      ],
      decoration: _decoration('PAN Number (Optional)'),
      validator: (v) {
        final value = v?.trim().toUpperCase() ?? '';

        if (value.isEmpty) {
          return null;
        }

        if (value.length != 10) {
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
