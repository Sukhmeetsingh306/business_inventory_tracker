import 'package:flutter/material.dart';
import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/theme/color/color_theme.dart';

class EditBankDetailsScreen extends StatefulWidget {
  final LoginModelApi user;

  const EditBankDetailsScreen({super.key, required this.user});

  @override
  State<EditBankDetailsScreen> createState() => _EditBankDetailsScreenState();
}

class _EditBankDetailsScreenState extends State<EditBankDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late TextEditingController bankName;
  late TextEditingController accountNumber;
  late TextEditingController branch;
  late TextEditingController ifsc;

  final controller = BusinessLoginController();

  @override
  void initState() {
    super.initState();
    bankName = TextEditingController(text: widget.user.bankName);
    accountNumber = TextEditingController(text: widget.user.bankAccountNumber);
    branch = TextEditingController(text: widget.user.bankBranch);
    ifsc = TextEditingController(text: widget.user.ifsCode);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    await controller.updateUserProfile(
      context: context,
      updatedFields: {
        "bankName": bankName.text.trim(),
        "bankAccountNumber": accountNumber.text.trim(),
        "bankBranch": branch.text.trim(),
        "ifsCode": ifsc.text.trim(),
      },
    );

    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: const Text('Edit Bank Details'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field('Bank Name', bankName),
            const SizedBox(height: 16),
            _field('Account Number', accountNumber),
            const SizedBox(height: 16),
            _field('Branch', branch),
            const SizedBox(height: 16),
            _field('IFSC Code', ifsc),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
    );
  }
}
