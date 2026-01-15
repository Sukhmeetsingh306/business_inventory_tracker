import 'dart:convert';

import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../api/model/login_model_api.dart';
import '../../../utils/code/build_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart' show buttonWithIcon;
import '../../../utils/theme/color/color_theme.dart';
import '../../session/user_session.dart';
import '../edit/tax_edit_setting_Screen.dart';

class TaxDetailsScreen extends StatelessWidget {
  static String routeName(String companyName) =>
      '/$companyName/settings/tax-detail';

  const TaxDetailsScreen({super.key});

  Future<void> _reloadUser(BuildContext context) async {
    final pref = await SharedPreferences.getInstance();
    final userJson = pref.getString('user');
    if (userJson == null) return;

    final updatedUser = LoginModelApi.fromLogin(jsonDecode(userJson));

    // Update your central session (if you use one)
    // UserSession.instance.value = updatedUser;

    // Replace route with updated user
    context.go(
      TaxDetailsScreen.routeName(updatedUser.companyName),
      extra: updatedUser,
    );
  }

  Future<void> _goToEdit(BuildContext context, LoginModelApi user) async {
    final updatedUser = await context.push<LoginModelApi>(
      EditTaxDetailsScreen.routeName(user.companyName),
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
              'Tax Details',
              color: Colors.white,
              fontSize: 20,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 6,
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildHeroSection(user),
                Card(
                  margin: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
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
                              'Tax Details',
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        buildDetailRow(
                          'Pan Number',
                          "${user.panNumber}",
                          Icons.card_membership,
                        ),
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Image.asset('assets/icon/gst.png', scale: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'GST',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  googleInterText(
                                    "${user.gstNumber}",
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Padding(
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
          ),
          // body: ListView(
          //   padding: const EdgeInsets.all(16),
          //   children: [
          //     _detailCard('PAN Number', user.panNumber),
          //     _detailCard(
          //       'GST Number',
          //       user.gstNumber?.isNotEmpty == true ? user.gstNumber! : '—',
          //     ),
          //     const SizedBox(height: 24),
          //     ElevatedButton.icon(
          //       onPressed: () {
          //         context.push(
          //           EditTaxDetailsScreen.routeName(user.companyName),
          //           extra: user,
          //         );
          //       },
          //       icon: const Icon(Icons.edit),
          //       label: const Text('Edit Tax Details'),
          //       style: ElevatedButton.styleFrom(
          //         backgroundColor: ColorTheme.color.warehouseBackgroundColor,
          //         padding: const EdgeInsets.symmetric(vertical: 14),
          //       ),
          //     ),
          //   ],
          // ),
        );
      },
    );
  }
}
