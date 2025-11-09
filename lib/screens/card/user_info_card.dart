import 'dart:convert';

import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:business_inventory_app/utils/theme/color/color_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../api/controllers/login_controllers_api.dart';
import '../../api/model/login_model_api.dart';

class UserInfoCard extends StatefulWidget {
  final LoginModelApi? user;

  const UserInfoCard({super.key, this.user});

  static const String routeName = '/info-card';
  static const String routePath = '/info-card';

  @override
  State<UserInfoCard> createState() => _UserInfoCardState();
}

class _UserInfoCardState extends State<UserInfoCard> {
  LoginModelApi? _user;

  bool showDetails = false;
  final BusinessLoginController _loginUserControllers =
      BusinessLoginController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _user = widget.user;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Company Info",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w600,
        ),
        elevation: 4,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: () => _loginUserControllers.signOutUser(context),
          ),
        ],
      ),
      body: _user == null
          ? const Center(child: CircularProgressIndicator())
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (kIsWeb) {
                  context.go('/dashboard', extra: _user);
                } else {
                  context.push('/dashboard', extra: _user);
                }
              },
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
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Center(
                        child: googleInterText(
                          _user!.companyName,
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
                            _user!.companyDescription,
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 22),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(500),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // COMPANY DETAILS SECTION
                            googleInterText(
                              "Company Information",
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ColorTheme.color.blackColor,
                            ),
                            const SizedBox(height: 8),
                            googleInterText(
                              "Company Number: ${_user!.companyNumber}",
                              fontSize: 16,
                              color: ColorTheme.color.blackColor,
                            ),
                            const SizedBox(height: 8),
                            AnimatedCrossFade(
                              firstChild: const SizedBox.shrink(),
                              secondChild: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  googleInterText(
                                    "Company Type: ${_user!.companyType}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                  const SizedBox(height: 8),
                                  googleInterText(
                                    "GST: ${((_user!.gstNumber != null && _user!.gstNumber!.isNotEmpty) ? _user!.gstNumber : 'N/A')}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                  const SizedBox(height: 8),
                                  googleInterText(
                                    "PAN Number: ${_user!.panNumber}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                  const SizedBox(height: 8),
                                  googleInterText(
                                    'Company Address: ${((_user!.address != null && _user!.address!.isNotEmpty) ? _user!.address : 'N/A')}',
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                ],
                              ),
                              crossFadeState: showDetails
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              duration: const Duration(milliseconds: 300),
                            ),

                            const SizedBox(height: 16),
                            Divider(color: Colors.grey.shade400, thickness: 1),
                            const SizedBox(height: 16),

                            // BANK DETAILS SECTION
                            googleInterText(
                              "Bank Details",
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ColorTheme.color.blackColor,
                            ),
                            const SizedBox(height: 8),
                            googleInterText(
                              "Bank Name: ${_user!.bankName}",
                              fontSize: 16,
                              color: ColorTheme.color.blackColor,
                            ),
                            const SizedBox(height: 8),
                            AnimatedCrossFade(
                              firstChild: const SizedBox.shrink(),
                              secondChild: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  googleInterText(
                                    "Bank Account Number: ${_user!.bankAccountNumber}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                  const SizedBox(height: 8),
                                  googleInterText(
                                    "Bank Branch: ${_user!.bankBranch}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                  const SizedBox(height: 8),
                                  googleInterText(
                                    "IFSC Code: ${_user!.ifsCode}",
                                    fontSize: 16,
                                    color: ColorTheme.color.blackColor,
                                  ),
                                ],
                              ),
                              crossFadeState: showDetails
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              duration: const Duration(milliseconds: 300),
                            ),

                            const SizedBox(height: 16),
                            Divider(color: Colors.grey.shade400, thickness: 1),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() => showDetails = !showDetails);
                          },
                          icon: Icon(
                            showDetails
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          label: googleInterText(
                            showDetails ? "View Less" : "View Details",
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withAlpha(500),
                            foregroundColor: ColorTheme.color.blackColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
