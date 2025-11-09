import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/controllers/login_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/code/build_code.dart';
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
  LoginModelApi? _user;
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
  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        appBar: AppBar(
          backgroundColor: ColorTheme.color.warehouseBackgroundColor,
          title: googleInterText(
            "Settings",
            color: ColorTheme.color.textWhiteColor,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 6,
          centerTitle: true,
          actions: [
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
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
                    // add _saveProfile() if exists
                  } else {
                    setState(() => isEditing = true);
                  }
                },
              ),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Settings",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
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
                  // add _saveProfile() here
                } else {
                  setState(() => isEditing = true);
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_buildHeroSection(), _buildDetailsCard()],
        ),
      ),
      // body: Padding(
      //   padding: const EdgeInsets.all(18),
      //   child: Form(
      //     key: _formKey,
      //     child: ListView(
      //       children: [
      //         googleInterText(
      //           "Company Info",
      //           fontSize: 22,
      //           fontWeight: FontWeight.bold,
      //         ),
      //         const SizedBox(height: 12),
      //         _buildField(
      //           "Company Name",
      //           _companyName,
      //           validator: (v) => v == null || v.isEmpty ? 'Required' : null,
      //         ),
      //         _buildField("Company Description", _companyDescription),
      //         _buildField("Contact Number", _companyNumber),
      //         _buildField("Address", _address),
      //         _buildField("GST Number", _gstNumber),
      //         _buildField("PAN Number", _panNumber),
      //         const SizedBox(height: 24),
      //         Divider(color: Colors.grey.shade300, thickness: 1),
      //         const SizedBox(height: 24),
      //         googleInterText(
      //           "Bank Details",
      //           fontSize: 22,
      //           fontWeight: FontWeight.bold,
      //         ),
      //         const SizedBox(height: 12),
      //         _buildField("Bank Name", _bankName),
      //         _buildField("Account Number", _bankAccountNumber),
      //         _buildField("Bank Branch", _bankBranch),
      //         _buildField("IFSC Code", _ifsCode),
      //         const SizedBox(height: 24),
      //       ],
      //     ),
      //   ),
      // ),
    );
  }

  Widget _buildHeroSection() {
    final user = _user;
    if (user == null) {
      return const SizedBox.shrink(); // or a placeholder
    }

    final companyName = user.companyName;
    final companyType = user.companyType;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorTheme.color.warehouseBackgroundColor,
            ColorTheme.color.warehouseBackgroundColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: googleInterText(
                companyName.isNotEmpty ? companyName[0].toUpperCase() : '',
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: ColorTheme.color.warehouseBackgroundColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          googleInterText(
            companyName,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              companyType,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Company Details',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            buildDetailRow('Email', _user!.email, Icons.mail_lock_outlined),
            const Divider(height: 24),
            buildDetailRow(
              'Description',
              _user!.companyDescription,
              Icons.description,
            ),
            const Divider(height: 24),
            buildDetailRow(
              'Number',
              "${_user!.companyNumber}",
              Icons.description,
            ),
            const Divider(height: 24),
            buildDetailRow(
              'Address',
              "${_user!.address}",
              Icons.location_on_outlined,
            ),
            const Divider(height: 24),
          ],
        ),
      ),
    );
  }
}
