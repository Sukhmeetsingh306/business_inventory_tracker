import 'package:flutter/material.dart';

import '../../../utils/code/upper_part_code.dart';
import '../../../utils/theme/color/color_theme.dart';

class CompanyAuthInfoScreen extends StatefulWidget {
  const CompanyAuthInfoScreen({
    super.key,
    required this.email,
    required this.password,
  });
  final String email;
  final String password;

  static const String routeName = '/registration/company-info';
  static const String routePath = '/registration/company-info';

  @override
  State<CompanyAuthInfoScreen> createState() => _CompanyAuthInfoScreenState();
}

class _CompanyAuthInfoScreenState extends State<CompanyAuthInfoScreen> {
  Widget companyDetail(bool isLargeScreen, bool isLargeScreenWeb) {
    return Center();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/background_image.jpg', fit: BoxFit.cover),
          Container(
            color: ColorTheme.color.warehouseBackgroundColor.withAlpha(700),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              bool isLargeScreen = constraints.maxWidth > 900;
              bool isLargeScreenWeb = constraints.maxWidth > 450;
              return isLargeScreen
                  ? Center(
                      child: pageCode(
                        isLargeScreen,
                        isLargeScreenWeb,
                        companyDetail(isLargeScreen, isLargeScreenWeb),
                      ),
                    )
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        child: SingleChildScrollView(
                          child: pageCode(
                            isLargeScreen,
                            isLargeScreenWeb,
                            companyDetail(isLargeScreen, isLargeScreenWeb),
                          ),
                        ),
                      ),
                    );
            },
          ),
        ],
      ),
    );
  }
}
