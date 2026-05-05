import 'package:flutter/material.dart';

import '../../../../api/controllers/customer_controllers_api.dart';
import '../../../../api/controllers/sales_controller_api.dart';
import '../../../../api/model/login_model_api.dart';
import '../../../../api/model/sale_return_model_api.dart';
import '../../../../globals_variables.dart';
import '../../../../utils/fonts/google_fonts_utils.dart';
import '../../return_invoice/return_invoice_preview_screen.dart';

import 'package:go_router/go_router.dart';

class CustomerReturnsFullScreen extends StatefulWidget {
  final String customerId;
  final LoginModelApi user;
  final String? customerName;
  final List? initialReturns;

  const CustomerReturnsFullScreen({
    super.key,
    required this.customerId,
    required this.user,
    this.customerName,
    this.initialReturns,
  });

  static String routeName(String companyName, String customerId) =>
      "/$companyName/customers/$customerId/returns";

  @override
  State<CustomerReturnsFullScreen> createState() =>
      _CustomerReturnsFullScreenState();
}

class _CustomerReturnsFullScreenState extends State<CustomerReturnsFullScreen> {
  final CustomerControllersApi _api = CustomerControllersApi();
  final SalesControllersApi _salesApi = SalesControllersApi();

  List<Map<String, dynamic>> _returns = [];
  Map<String, dynamic> customer = {};

  bool _isLoading = true;

  int _page = 1;
  final int _limit = 10;
  bool _hasMore = true;
  bool _isFetchingMore = false;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    if (widget.initialReturns != null && widget.initialReturns!.isNotEmpty) {
      final allReturns = (widget.initialReturns as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      _returns = allReturns.take(_limit).toList();
      _hasMore = allReturns.length > _limit;
      _isLoading = false;
    } else {
      _loadReturns();
    }

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_isFetchingMore || !_hasMore) return;

    setState(() => _isFetchingMore = true);

    Future.delayed(const Duration(milliseconds: 300), () {
      final allReturns = (widget.initialReturns as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      final nextItems = allReturns.skip(_returns.length).take(_limit).toList();

      setState(() {
        _returns.addAll(nextItems);
        _hasMore = _returns.length < allReturns.length;
        _isFetchingMore = false;
      });
    });
  }

  Future<void> _loadReturns({bool isRefresh = false}) async {
    if (_isFetchingMore) return;

    if (isRefresh) {
      _page = 1;
      _returns.clear();
      _hasMore = true;
    }

    if (!_hasMore) return;

    setState(() => _isFetchingMore = true);

    try {
      final data = await _api.getCustomerAccount(
        context: context,
        customerId: widget.customerId,
        webUri: webUri,
      );

      final allReturns = (data!["returns"] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      final newItems = allReturns
          .skip((_page - 1) * _limit)
          .take(_limit)
          .toList();

      setState(() {
        _returns.addAll(newItems);

        _hasMore = newItems.length == _limit;
        _page++;
      });
    } catch (e) {
      debugPrint("Error fetching returns: $e");
    }

    setState(() => _isFetchingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(2, 70, 166, 1),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: googleInterText(
          widget.customerName ?? customer["customer"]?["name"] ?? "Returns",
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _returns.isEmpty
          ? _buildEmptyState()
          : _buildReturnsList(),
    );
  }

  Widget _buildReturnsList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _returns.length + 1,
      itemBuilder: (context, index) {
        if (index < _returns.length) {
          return _buildReturnTile(_returns[index]);
        } else {
          return _buildLoader();
        }
      },
    );
  }

  Widget _buildLoader() {
    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: googleInterText(
            "No more returns",
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildReturnTile(Map<String, dynamic> item) {
    final amount = (item["totalReturnAmount"] ?? 0).toDouble();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final returnData = SaleReturnModelApi.fromJson(item);

          final originalSale = await _salesApi.fetchSaleById(
            context: context,
            saleId: returnData.originalSale,
            webUri: webUri,
          );

          context.push(
            ReturnInvoicePreviewScreen.routeName(
              widget.user.companyName,
              returnData.id,
            ),
            extra: {
              "returnData": returnData,
              "saleData": originalSale,
              "user": widget.user,
            },
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              /// ICON
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.keyboard_return,
                  color: Colors.orange.shade600,
                ),
              ),

              const SizedBox(width: 16),

              /// DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    googleInterText(
                      'Return #${item["returnInvoiceNo"] ?? "N/A"}',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: 4),
                    googleInterText(
                      "Invoice #${item["originalInvoiceNo"] ?? ""}",
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),

              /// AMOUNT
              googleInterText(
                '₹${amount.toStringAsFixed(2)}',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade700,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.keyboard_return_outlined, size: 72, color: Colors.grey),
          const SizedBox(height: 16),
          googleInterText(
            "No Returns Found",
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ],
      ),
    );
  }
}
