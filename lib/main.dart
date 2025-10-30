import 'package:flutter/material.dart';

import 'utils/routes/app_route_utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BusinessInventoryApp());
}

class BusinessInventoryApp extends StatelessWidget {
  const BusinessInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Business Inventory App',
      routerConfig: AppRoutes.router,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.white30),
        useMaterial3: true,
      ),
    );
  }
}
