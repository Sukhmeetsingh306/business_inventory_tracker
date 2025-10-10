import 'package:flutter/material.dart';

class CompanyAuthInfoScreen extends StatefulWidget {
  const CompanyAuthInfoScreen({super.key});

  static const String routeName = '/company-auth-info';
  static const String routePath = '/company-auth-info';

  @override
  State<CompanyAuthInfoScreen> createState() => _CompanyAuthInfoScreenState();
}

class _CompanyAuthInfoScreenState extends State<CompanyAuthInfoScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Company Auth Info')),
      body: const Center(child: Text('Company Auth Info Screen')),
    );
  }
}
