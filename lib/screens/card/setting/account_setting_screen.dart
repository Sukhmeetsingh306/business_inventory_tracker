import 'package:business_inventory_app/screens/card/user_info_card.dart';
import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:business_inventory_app/utils/form/textForm_form.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../api/controllers/login_controllers_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../utils/fonts/google_fonts_utils.dart';
import '../../../utils/form/appTextButton_form.dart';
import '../../../utils/theme/color/color_theme.dart';
import '../../session/user_session.dart';

class AccountSettingScreen extends StatelessWidget {
  final String companyName;

  const AccountSettingScreen({super.key, required this.companyName});

  static String routeName(String companyName) =>
      '/$companyName/settings/account';

  @override
  Widget build(BuildContext context) {
    final controller = BusinessLoginController();

    return ValueListenableBuilder<LoginModelApi?>(
      valueListenable: UserSession.instance,
      builder: (context, user, _) {
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: ColorTheme.color.warehouseBackgroundColor,
            title: googleInterText(
              "Account Settings",
              color: Colors.white,
              fontWeight: FontWeight.w700,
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
                              Icons.room_preferences,
                              color: ColorTheme.color.warehouseBackgroundColor,
                              size: 26,
                            ),
                            const SizedBox(width: 14),
                            googleInterText(
                              'Preferences',
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            if (kIsWeb) {
                              context.go(
                                UserInfoCard.routeName(user.companyName),
                                extra: user,
                              );
                            } else {
                              context.push(
                                UserInfoCard.routeName(user.companyName),
                                extra: user,
                              );
                            }
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.account_box,
                                color:
                                    ColorTheme.color.warehouseBackgroundColor,
                              ),
                              const SizedBox(width: 14),
                              googleInterText(
                                'Account Details',
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 24),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _confirmLogout(context, controller),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.logout,
                                color:
                                    ColorTheme.color.warehouseBackgroundColor,
                              ),
                              const SizedBox(width: 14),
                              googleInterText(
                                'Logout',
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 24),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _deleteAccountFlow(context, controller),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.delete_forever,
                                color:
                                    ColorTheme.color.warehouseBackgroundColor,
                              ),
                              const SizedBox(width: 14),
                              googleInterText(
                                'Delete Account',
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= LOGOUT =================
  void _confirmLogout(
    BuildContext context,
    BusinessLoginController controller,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: googleInterText('Logout', fontWeight: FontWeight.w600),
        content: const Text(
          'Are you sure you want to logout?\nThis will clear all your session data.',
          textAlign: TextAlign.center,
        ),
        actions: [
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: AppTextButton(
                  buttonText: 'Cancel',
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextButton(
                  buttonText: 'Logout',
                  onPressed: () {
                    Navigator.pop(context);
                    controller.signOutUser(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= DELETE ACCOUNT =================
  void _deleteAccountFlow(
    BuildContext context,
    BusinessLoginController controller,
  ) {
    final confirmController = TextEditingController();
    bool canProceed = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText(
                'Delete Account',
                fontWeight: FontWeight.w600,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Type "delete" below to confirm account deletion.',
                  ),
                  const SizedBox(height: 12),
                  textFormField(
                    confirmController,
                    (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please type delete to continue';
                      }
                      if (value.trim().toLowerCase() != 'delete') {
                        return 'Type "delete" exactly';
                      }
                      return null;
                    },
                    onChanged: (v) {
                      setState(() {
                        canProceed = v.trim().toLowerCase() == 'delete';
                      });
                    },
                    hintText: 'delete',
                  ),
                ],
              ),
              actions: [
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: AppTextButton(
                        buttonText: 'Cancel',
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextButton(
                        buttonText: 'Delete',
                        onPressed: canProceed
                            ? () async {
                                Navigator.pop(ctx);

                                // Now send OTP
                                final sent = await controller.sendDeleteOtp();

                                if (!sent && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Failed to send OTP'),
                                    ),
                                  );
                                  return;
                                }

                                _showOtpDialog(context, controller);
                              }
                            : null,
                        gradientColors: canProceed
                            ? const [
                                Color(0xFFEF4444), // red
                                Color(0xFFDC2626), // dark red
                              ]
                            : const [
                                Color(0xFF9CA3AF), // disabled grey
                                Color(0xFF9CA3AF),
                              ],
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showOtpDialog(
    BuildContext context,
    BusinessLoginController controller,
  ) {
    final otpController = TextEditingController();
    bool deleting = false;
    bool canDelete = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: googleInterText(
                'Confirm Deletion',
                fontWeight: FontWeight.w600,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Enter OTP to confirm account deletion'),

                  const SizedBox(height: 8),

                  // Warning message
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200, width: 1),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.red,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'All data for this account will be permanently deleted and cannot be recovered.',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: Colors.red,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  textFormField(
                    otpController,
                    (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the OTP';
                      }
                      if (value.trim().length != 6) {
                        return 'OTP should be 6 digits';
                      }
                      return null;
                    },
                    onChanged: (v) {
                      setState(() {
                        canDelete = v.trim().length == 6;
                      });
                    },
                    keyboardType: TextInputType.number,
                    hintText: 'Enter OTP',
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextButton(
                        buttonText: 'Cancel',
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextButton(
                        onPressed: (!canDelete || deleting)
                            ? null
                            : () async {
                                setState(() => deleting = true);

                                final success = await controller
                                    .deleteAccountWithOtp(
                                      context: context,
                                      otp: otpController.text.trim(),
                                    );

                                if (success && context.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Account deleted successfully',
                                      ),
                                    ),
                                  );
                                } else {
                                  setState(() => deleting = false);
                                }
                              },
                        buttonText: 'Delete',
                        gradientColors: canDelete
                            ? const [Color(0xFFEF4444), Color(0xFFDC2626)]
                            : const [Color(0xFF9CA3AF), Color(0xFF9CA3AF)],
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
