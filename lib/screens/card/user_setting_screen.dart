import 'package:business_inventory_app/screens/card/setting/bank_detail_setting_screen.dart';
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../api/model/login_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';

import '../session/user_session.dart';
import 'setting/account_setting_screen.dart';
import 'setting/company_detail_setting_screen.dart';
import 'setting/tax_detail_setting_screen.dart';

class UserSettingsScreen extends StatelessWidget {
  const UserSettingsScreen({super.key});

  static String routeName(String companyName) => '/$companyName/settings';

  Widget _buildWeb(BuildContext context, bool isLargeScreen) {
    final user = UserSession.instance.value;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: _leftPart(user, isLargeScreen)),
        Expanded(
          flex: 6,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: _rightPart(context, user),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _leftPart(LoginModelApi? user, bool isLargeScreen) {
    return buildHeroSection(user, isLargeScreen: isLargeScreen);
  }

  Widget _rightPart(BuildContext context, LoginModelApi user) {
    return Column(
      children: [
        _sectionCard(
          context,
          title: 'Company Details',
          subtitle: user.email,
          icon: Icons.business_outlined,
          onTap: () {
            if (kIsWeb) {
              context.go(CompanyDetailsScreen.routeName(user.companyName));
            } else {
              context.push(CompanyDetailsScreen.routeName(user.companyName));
            }
          },
        ),
        _sectionCard(
          context,
          title: 'Tax Details',
          subtitle: 'PAN & GST information',
          icon: Icons.receipt_long_outlined,
          onTap: () {
            if (kIsWeb) {
              context.go(
                TaxDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            } else {
              context.push(
                TaxDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            }
          },
        ),
        _sectionCard(
          context,
          title: 'Bank Details',
          subtitle: user.bankName ?? '',
          icon: Icons.account_balance_outlined,
          onTap: () {
            if (kIsWeb) {
              context.go(
                BankDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            } else {
              context.push(
                BankDetailsScreen.routeName(user.companyName),
                extra: user,
              );
            }
          },
        ),
        _sectionCard(
          context,
          title: 'Account',
          subtitle: 'Preference & Info',
          icon: Icons.account_circle,
          onTap: () {
            if (kIsWeb) {
              context.go(AccountSettingScreen.routeName(user.companyName));
            } else {
              context.push(AccountSettingScreen.routeName(user.companyName));
            }
          },
        ),
      ],
    );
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
          _leftPart(user, isLargeScreen),
          sizedBoxH8(),
          _rightPart(context, user),
          const SizedBox(height: 40),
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
        );
      },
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
}

Widget buildHeroSection(LoginModelApi? _user, {bool isLargeScreen = false}) {
  final user = _user;
  if (user == null) {
    return const SizedBox.shrink();
  }

  final companyName = user.companyName;
  final companyType = user.companyType;

  return Container(
    width: double.infinity,
    height: isLargeScreen ? double.infinity : 270,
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
    child: Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: isLargeScreen ? 200 : 100,
              height: isLargeScreen ? 200 : 100,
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
                  fontSize: isLargeScreen ? 85 : 48,
                  fontWeight: FontWeight.bold,
                  color: ColorTheme.color.warehouseBackgroundColor,
                ),
              ),
            ),
            const SizedBox(height: 16),
            googleInterText(
              companyName,
              fontSize: isLargeScreen ? 30 : 24,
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
                companyType ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isLargeScreen ? 16 : 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
