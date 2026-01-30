import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:business_inventory_app/utils/theme/color/color_theme.dart';

import '../../api/controllers/login_controllers_api.dart';
import '../../api/model/login_model_api.dart';
import '../session/user_session.dart';

class UserInfoCard extends StatefulWidget {
  final LoginModelApi? user;

  const UserInfoCard({super.key, this.user});

  static String routeName(String companyName) => '/$companyName/info-card';

  // static const String routeName = '/info-card';
  // static const String routePath = '/info-card';

  @override
  State<UserInfoCard> createState() => _UserInfoCardState();
}

class _UserInfoCardState extends State<UserInfoCard> {
  bool showDetails = false;

  final BusinessLoginController _loginUserControllers =
      BusinessLoginController();

  @override
  void initState() {
    super.initState();

    // Initialize session once if empty
    if (UserSession.instance.value == null && widget.user != null) {
      UserSession.instance.value = widget.user;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFF3F4F6),
            body: Center(child: CircularProgressIndicator()),
          );
        }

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
            iconTheme: const IconThemeData(color: Colors.white),
            // actions: [
            //   IconButton(
            //     icon: const Icon(Icons.logout, color: Colors.white),
            //     onPressed: () => _loginUserControllers.signOutUser(context),
            //   ),
            // ],
          ),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              // if (kIsWeb) {
              //   context.go('/dashboard', extra: user);
              // } else {
              //   context.push('/dashboard', extra: user);
              // }
            },
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: _infoCard(user),
            ),
          ),
        );
      },
    );
  }

  // ---------- UI (kept same as your first code) ----------

  Widget _infoCard(LoginModelApi user) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
            ColorTheme.color.warehouseBackgroundColor.withAlpha(200),
            ColorTheme.color.warehouseBackgroundColor,
            const Color(0xFF2575FC),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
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
              user.companyName,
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
                user.companyDescription,
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
          ),
          const SizedBox(height: 20),
          _detailsSection(user),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton.icon(
              onPressed: () => setState(() => showDetails = !showDetails),
              icon: Icon(showDetails ? Icons.visibility_off : Icons.visibility),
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
    );
  }

  Widget _detailsSection(LoginModelApi user) {
    Column leftPart() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: googleInterText(
              "Company Information",
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ColorTheme.color.blackColor,
            ),
          ),
          const SizedBox(height: 8),
          googleInterText(
            "Company Number: ${user.companyNumber}",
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
                  "Company Type: ${user.companyType}",
                  fontSize: 16,
                  color: ColorTheme.color.blackColor,
                ),
                const SizedBox(height: 8),
                googleInterText(
                  "GST: ${user.gstNumber?.isNotEmpty == true ? user.gstNumber : 'N/A'}",
                  fontSize: 16,
                  color: ColorTheme.color.blackColor,
                ),
                const SizedBox(height: 8),
                googleInterText(
                  "PAN Number: ${user.panNumber?.isNotEmpty == true ? user.panNumber : 'N/A'}",
                  fontSize: 16,
                  color: ColorTheme.color.blackColor,
                ),
                const SizedBox(height: 8),
                googleInterText(
                  "Company Address: ${user.address?.isNotEmpty == true ? user.address : 'N/A'}",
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
        ],
      );
    }

    Column rightPart() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BANK DETAILS
          Center(
            child: googleInterText(
              "Bank Details",
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ColorTheme.color.blackColor,
            ),
          ),
          const SizedBox(height: 8),
          googleInterText(
            "Bank Name: ${user.bankName}",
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
                  "Bank Account Number: ${user.bankAccountNumber}",
                  fontSize: 16,
                  color: ColorTheme.color.blackColor,
                ),
                const SizedBox(height: 8),
                googleInterText(
                  "Bank Branch: ${user.bankBranch}",
                  fontSize: 16,
                  color: ColorTheme.color.blackColor,
                ),
                const SizedBox(height: 8),
                googleInterText(
                  "IFSC Code: ${user.ifsCode}",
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
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 22),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(500),
        borderRadius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          bool isLargeScreen = constraints.maxWidth > 900;

          return isLargeScreen
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // LEFT
                    Expanded(child: SingleChildScrollView(child: leftPart())),

                    // DIVIDER
                    VerticalDivider(
                      color: Colors.grey.shade400,
                      thickness: 6,
                      width: 32,
                    ),

                    // RIGHT
                    Expanded(child: SingleChildScrollView(child: rightPart())),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    leftPart(),
                    Divider(color: Colors.grey.shade400, thickness: 1),
                    const SizedBox(height: 16),
                    rightPart(),
                  ],
                );
        },
      ),
    );
  }
}
