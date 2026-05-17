import 'dart:convert';

import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../api/model/login_model_api.dart';
import '../../../utils/code/build_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../session/user_session.dart';
import '../edit/company_edit_setting_Screen.dart';

/// Assuming you have something like this:
/// ValueNotifier<LoginModelApi?> UserSession.instance;
/// If it's in another file, import it accordingly.

class CompanyDetailsScreen extends StatelessWidget {
  const CompanyDetailsScreen({super.key});

  static String routeName(String companyName) =>
      '/$companyName/settings/company-detail';

  Future<void> _reloadUser(BuildContext context) async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson == null) return;

    final updatedUser = LoginModelApi.fromLogin(jsonDecode(userJson));

    // Update your central session (if you use one)
    // UserSession.instance.value = updatedUser;

    // Replace route with updated user
    context.go(
      CompanyDetailsScreen.routeName(updatedUser.companyName),
      extra: updatedUser,
    );
  }

  Future<void> _goToEdit(BuildContext context, LoginModelApi user) async {
    final updatedUser = await context.push<LoginModelApi>(
      EditCompanyDetailsScreen.routeName(user.companyName),
      extra: user,
    );

    if (updatedUser != null && context.mounted) {
      // Update session if needed
      // UserSession.instance.value = updatedUser;
      await _saveUserToPrefs(updatedUser);
      // Optionally reload the route
      await _reloadUser(context);
    }
  }

  static Future<void> _saveUserToPrefs(LoginModelApi user) async {
    final prefs = await SharedPreferences.getInstance();
    // Ensure LoginModelApi has toJson()
    final jsonString = jsonEncode(user.toJson());
    await prefs.setString('user', jsonString);
  }

  Widget _buildWeb(BuildContext context, bool isLargeScreen) {
    final user = UserSession.instance.value;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: _leftPart(user, isLargeScreen)),
        SizedBox(width: 16),
        Expanded(flex: 6, child: _rightPart(context, user, isLargeScreen)),
      ],
    );
  }

  Widget _leftPart(LoginModelApi? user, bool isLargeScreen) {
    return buildHeroSection(user, isLargeScreen: isLargeScreen);
  }

  Widget _buildMobile(BuildContext context, bool isLargeScreen) {
    final user = UserSession.instance.value;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Same hero section as original stateful screen
          _leftPart(user, isLargeScreen),
          _rightPart(context, user, isLargeScreen),
        ],
      ),
    );
  }

  Widget _rightPart(
    BuildContext context,
    LoginModelApi user,
    bool isLargeScreen,
  ) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.business_outlined,
                      color: ColorTheme.color.warehouseBackgroundColor,
                      size: 26,
                    ),
                    const SizedBox(width: 14),
                    googleInterText(
                      'Company Details',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                buildDetailRow('Email', user.email, Icons.mail_lock_outlined),
                const Divider(height: 24),
                buildDetailRow(
                  'Description',
                  user.companyDescription ?? '',
                  Icons.description,
                ),
                const Divider(height: 24),
                buildDetailRow(
                  'Number',
                  "${user.companyNumber}",
                  Icons.description,
                ),
                const Divider(height: 24),
                buildDetailRow(
                  'Address',
                  "${user.address}",
                  Icons.location_on_outlined,
                ),
                const Divider(height: 24),
              ],
            ),
          ),
          isLargeScreen
              ? Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: double.infinity,
                      child: buttonWithIcon(
                        'Edit Profile',
                        const Icon(Icons.edit),
                        onPressed: () => _goToEdit(context, user),
                      ),
                    ),
                  ),
                )
              : SizedBox(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              'Company Details',
              color: Colors.white,
              fontSize: 20,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              bool isLargeScreen = constraints.maxWidth > 900;
              if (isLargeScreen) {
                return _buildWeb(context, isLargeScreen);
              } else {
                return _buildMobile(context, isLargeScreen);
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
                  'Edit Profile',
                  const Icon(Icons.edit),
                  onPressed: () => _goToEdit(context, user),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
