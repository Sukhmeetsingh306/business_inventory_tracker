import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/controllers/login_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

class UserSettingsScreen extends StatefulWidget {
  final LoginModelApi user;

  const UserSettingsScreen({super.key, required this.user});

  static String routeName(String companyName) => '/$companyName/settings';

  @override
  State<UserSettingsScreen> createState() => _UserSettingsScreenState();
}

class _UserSettingsScreenState extends State<UserSettingsScreen> {
  late LoginModelApi _user;
  bool isEditing = false;
  bool _isSaving = false;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _companyName = TextEditingController();
  final TextEditingController _companyDescription = TextEditingController();
  final TextEditingController _companyNumber = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _gstNumber = TextEditingController();
  final TextEditingController _panNumber = TextEditingController();

  final TextEditingController _bankName = TextEditingController();
  final TextEditingController _bankAccountNumber = TextEditingController();
  final TextEditingController _bankBranch = TextEditingController();
  final TextEditingController _ifsCode = TextEditingController();

  final BusinessLoginController loginController = BusinessLoginController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');

    if (userJson != null) {
      final decodedUser = jsonDecode(userJson);
      setState(() {
        _user = LoginModelApi.fromLogin(decodedUser);

        _companyName.text = _user.companyName;
        _companyDescription.text = _user.companyDescription;
        _companyNumber.text = (_user.companyNumber.isNotEmpty)
            ? _user.companyNumber.first
            : '';
        _address.text = _user.address ?? '';
        _gstNumber.text = _user.gstNumber ?? '';
        _panNumber.text = _user.panNumber;
        _bankName.text = _user.bankName;
        _bankAccountNumber.text = _user.bankAccountNumber;
        _bankBranch.text = _user.bankBranch;
        _ifsCode.text = _user.ifsCode;
      });
    }
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        enabled: isEditing && !_isSaving,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: true,
          fillColor: isEditing ? Colors.white : Colors.grey.shade100,
        ),
        validator: validator,
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final success = await loginController.updateUserProfile(
      context: context,
      updatedFields: {
        "companyName": _companyName.text.trim(),
        "companyDescription": _companyDescription.text.trim(),
        "companyNumber": [_companyNumber.text.trim()],
        "address": _address.text.trim(),
        "gstNumber": _gstNumber.text.trim(),
        "panNumber": _panNumber.text.trim(),
        "bankName": _bankName.text.trim(),
        "bankAccountNumber": _bankAccountNumber.text.trim(),
        "bankBranch": _bankBranch.text.trim(),
        "ifsCode": _ifsCode.text.trim(),
      },
    );

    if (success) {
      setState(() {
        isEditing = false;
      });
      _loadUserData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save profile. Please try again.'),
        ),
      );
    }

    setState(() {
      _isSaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorTheme.color.whiteColor,
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Settings",
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        actions: [
          if (_isSaving)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else
            IconButton(
              icon: Icon(
                isEditing ? Icons.save : Icons.edit,
                color: Colors.white,
              ),
              tooltip: isEditing ? 'Save Changes' : 'Edit Profile',
              onPressed: () {
                if (isEditing) {
                  _saveProfile();
                } else {
                  setState(() => isEditing = true);
                }
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              googleInterText(
                "Company Info",
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 12),
              _buildField(
                "Company Name",
                _companyName,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              _buildField("Company Description", _companyDescription),
              _buildField("Contact Number", _companyNumber),
              _buildField("Address", _address),
              _buildField("GST Number", _gstNumber),
              _buildField("PAN Number", _panNumber),
              const SizedBox(height: 24),
              Divider(color: Colors.grey.shade300, thickness: 1),
              const SizedBox(height: 24),
              googleInterText(
                "Bank Details",
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 12),
              _buildField("Bank Name", _bankName),
              _buildField("Account Number", _bankAccountNumber),
              _buildField("Bank Branch", _bankBranch),
              _buildField("IFSC Code", _ifsCode),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
