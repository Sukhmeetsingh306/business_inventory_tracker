import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../api/model/login_model_api.dart';
import '../../utils/code/build_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

import 'setting/bank_detail_setting_screen.dart';
import 'setting/company_detail_setting_screen.dart';
import 'setting/tax_detail_setting_screen.dart';

class UserSettingsScreen extends StatelessWidget {
  final LoginModelApi user;

  const UserSettingsScreen({super.key, required this.user});

  static String routeName(String companyName) => '/$companyName/settings';
  @override
  Widget build(BuildContext context) {
    LoginModelApi? user = this.user;

    // if (user == null) {
    //   return Scaffold(
    //     backgroundColor: const Color(0xFFF3F4F6),
    //     appBar: AppBar(
    //       backgroundColor: ColorTheme.color.warehouseBackgroundColor,
    //       title: googleInterText(
    //         "Settings",
    //         color: ColorTheme.color.textWhiteColor,
    //         fontWeight: FontWeight.w700,
    //         fontSize: 20,
    //       ),
    //       elevation: 6,
    //       centerTitle: true,
    //     ),
    //     body: const Center(child: CircularProgressIndicator()),
    //   );
    // }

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
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildHeroSection(user),
            sizedBoxH8(),
            _sectionCard(
              context,
              title: 'Company Details',
              subtitle: user.email,
              icon: Icons.business_outlined,
              onTap: () {
                if (kIsWeb) {
                  context.go(
                    CompanyDetailsScreen.routeName(user.companyName),
                    extra: user,
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CompanyDetailsScreen(user: user),
                    ),
                  );
                }
              },
            ),
            _sectionCard(
              context,
              title: 'Tax Details',
              subtitle: 'PAN & GST information',
              icon: Icons.receipt_long_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaxDetailsScreen(user: user),
                  ),
                );
              },
            ),
            _sectionCard(
              context,
              title: 'Bank Details',
              subtitle: user.bankName,
              icon: Icons.account_balance_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BankDetailsScreen(user: user),
                  ),
                );
              },
            ),
            const SizedBox(height: 40),
            _buildDetailsCard(user),
            _buildTaxCard(user),
            _buildBankCard(user),
            Padding(
              padding: const EdgeInsets.only(
                right: 16.0,
                left: 16.0,
                top: 4,
                bottom: 35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: ColorTheme.color.warehouseBackgroundColor,
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      title,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsCard(LoginModelApi? user) {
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
            buildDetailRow('Email', user!.email, Icons.mail_lock_outlined),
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
    );
  }

  Widget _buildTaxCard(LoginModelApi? user) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Tax Details',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            buildDetailRow(
              'Pan Number',
              user!.panNumber,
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
    );
  }

  Widget _buildBankCard(LoginModelApi? user) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              'Bank Details',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset('assets/icon/bank.png', scale: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Name',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      googleInterText(
                        user!.bankName,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            buildDetailRow(
              'Account Number',
              user.bankAccountNumber,
              Icons.account_balance,
            ),
            const Divider(height: 24),
            buildDetailRow('Branch', user.bankBranch, Icons.location_city),
            const Divider(height: 24),
            buildDetailRow('IFS Code', user.ifsCode, Icons.code),
            const Divider(height: 24),
          ],
        ),
      ),
    );
  }
}

Widget buildHeroSection(LoginModelApi? _user) {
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
