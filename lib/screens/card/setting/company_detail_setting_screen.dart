import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:business_inventory_app/utils/form/appTextButton_form.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../api/model/login_model_api.dart';
import '../../../utils/code/build_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../edit/company_edit_setting_Screen.dart';

class CompanyDetailsScreen extends StatelessWidget {
  final LoginModelApi user;

  static String routeName(String companyName) =>
      '/$companyName/settings/company';

  const CompanyDetailsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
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
                          'Company Details',
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    buildDetailRow(
                      'Email',
                      user.email,
                      Icons.mail_lock_outlined,
                    ),
                    const Divider(height: 24),
                    buildDetailRow(
                      'Description',
                      user.companyDescription,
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
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.only(right: 16, left: 16, top: 4, bottom: 35),
        child: buttonWithIcon(
          'Edit Profile',
          const Icon(Icons.edit),
          onPressed: () {
            if (kIsWeb) {
              context.go(
                EditCompanyDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            } else {
              context.push(
                EditCompanyDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            }
          },
        ),
      ),
      // body: ListView(
      //   padding: const EdgeInsets.all(16),
      //   children: [
      //     _row('Company Name', user.companyName),
      //     _row('Email', user.email),
      //     _row('Contact Number', user.companyNumber.join(', ')),
      //     _row('Address', "${user.address}"),
      //     _row('Description', user.companyDescription),
      //     const SizedBox(height: 24),
      //     ElevatedButton(
      //       onPressed: () {
      //         Navigator.push(
      //           context,
      //           MaterialPageRoute(
      //             builder: (_) => EditCompanyDetailsScreen(user: user),
      //           ),
      //         );
      //       },
      //       child: const Text('Edit Company Details'),
      //     ),
      //   ],
      // ),
    );
  }

  // Widget _row(String label, String value) {
  //   return Card(
  //     child: ListTile(title: Text(label), subtitle: Text(value)),
  //   );
  // }
}
