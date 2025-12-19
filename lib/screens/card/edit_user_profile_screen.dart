import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/controllers/login_controllers_api.dart';
import '../../api/model/login_model_api.dart';

class EditUserProfileScreen extends StatefulWidget {
  final LoginModelApi user;
  const EditUserProfileScreen({super.key, required this.user});

  @override
  State<EditUserProfileScreen> createState() => _EditUserProfileScreenState();
}

class _EditUserProfileScreenState extends State<EditUserProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  late TextEditingController companyName;
  late TextEditingController companyDescription;
  late TextEditingController companyNumber;
  late TextEditingController address;
  late TextEditingController gstNumber;
  late TextEditingController panNumber;
  late TextEditingController bankName;
  late TextEditingController bankAccountNumber;
  late TextEditingController bankBranch;
  late TextEditingController ifsCode;

  final controller = BusinessLoginController();

  @override
  void initState() {
    super.initState();
    companyName = TextEditingController(text: widget.user.companyName);
    companyDescription = TextEditingController(
      text: widget.user.companyDescription,
    );
    companyNumber = TextEditingController(
      text: widget.user.companyNumber.join(", "),
    );
    address = TextEditingController(text: widget.user.address ?? "");
    gstNumber = TextEditingController(text: widget.user.gstNumber ?? "");
    panNumber = TextEditingController(text: widget.user.panNumber);
    bankName = TextEditingController(text: widget.user.bankName);
    bankAccountNumber = TextEditingController(
      text: widget.user.bankAccountNumber,
    );
    bankBranch = TextEditingController(text: widget.user.bankBranch);
    ifsCode = TextEditingController(text: widget.user.ifsCode);
  }

  Future<void> _update() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final success = await controller.updateUserProfile(
      context: context,
      updatedFields: {
        "companyName": companyName.text.trim(),
        "companyDescription": companyDescription.text.trim(),
        "companyNumber": [companyNumber.text.trim()],
        "address": address.text.trim(),
        "gstNumber": gstNumber.text.trim(),
        "panNumber": panNumber.text.trim(),
        "bankName": bankName.text.trim(),
        "bankAccountNumber": bankAccountNumber.text.trim(),
        "bankBranch": bankBranch.text.trim(),
        "ifsCode": ifsCode.text.trim(),
      },
    );

    if (success && context.mounted) {
      final pref = await SharedPreferences.getInstance();
      final updatedUserJson = pref.getString('user');

      final updatedUser = LoginModelApi.fromLogin(jsonDecode(updatedUserJson!));

      Navigator.pop(context, updatedUser);
    }

    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Profile"),
        actions: [
          TextButton(
            onPressed: _saving ? null : _update,
            child: _saving
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("UPDATE", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field("Company Name", companyName),
            _field("Description", companyDescription),
            _field("Contact Number", companyNumber),
            _field("Address", address),
            _field("GST Number", gstNumber),
            _field("PAN Number", panNumber),
            const SizedBox(height: 20),
            _field("Bank Name", bankName),
            _field("Account Number", bankAccountNumber),
            _field("Branch", bankBranch),
            _field("IFSC Code", ifsCode),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        validator: (v) => v == null || v.isEmpty ? "Required" : null,
      ),
    );
  }
}
