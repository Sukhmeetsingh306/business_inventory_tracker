import 'package:flutter/material.dart';

import '../../../api/controllers/sales_controller_api.dart';
import '../../../api/model/login_model_api.dart';
import '../../../api/model/sale_return_model_api.dart';
import '../../../api/model/sales_model_api.dart';
import '../../../globals_variables.dart';
import 'return_invoice_preview_screen.dart';

class ReturnInvoiceLoaderScreen extends StatefulWidget {
  final String returnId;

  const ReturnInvoiceLoaderScreen({super.key, required this.returnId});

  @override
  State<ReturnInvoiceLoaderScreen> createState() =>
      _ReturnInvoiceLoaderScreenState();
}

class _ReturnInvoiceLoaderScreenState extends State<ReturnInvoiceLoaderScreen> {
  SaleReturnModelApi? returnData;
  SaleModelApi? saleData;
  LoginModelApi? user;

  bool error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final salesApi = SalesControllersApi();

    try {
      final returnRes = await salesApi.fetchReturnById(
        context: context,
        returnId: widget.returnId,
        webUri: webUri,
      );

      if (returnRes == null) {
        setState(() => error = true);
        return;
      }

      final saleRes = await salesApi.fetchSaleById(
        context: context,
        saleId: returnRes.originalSale,
        webUri: webUri,
      );

      setState(() {
        returnData = returnRes;
        saleData = saleRes;
      });
    } catch (e) {
      setState(() => error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (error) {
      return Scaffold(
        body: Center(child: Text("Failed to load return invoice")),
      );
    }

    if (returnData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ReturnInvoicePreviewScreen(
      returnData: returnData!,
      saleData: saleData,
      user: user,
    );
  }
}
