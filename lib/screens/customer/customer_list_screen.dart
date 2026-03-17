import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';
import '../../api/controllers/customer_controllers_api.dart';
import '../../globals_variables.dart';

import 'package:go_router/go_router.dart';

import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import 'customer_account_screen.dart';

class CustomerListScreen extends StatefulWidget {
  final LoginModelApi user;
  const CustomerListScreen({super.key, required this.user});

  static String routeName(String companyName) => "/$companyName/customers";

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final CustomerControllersApi _customerApi = CustomerControllersApi();

  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> filteredCustomers = [];

  bool isLoading = true;
  bool _showSearchBar = false;

  String? _errorMessage;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _customerApi.fetchCustomerList(
        context: context,
        webUri: webUri,
      );

      setState(() {
        customers = data;
        filteredCustomers = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Failed to load customers. Please try again.";
        isLoading = false;
      });
    }
  }

  void _filterCustomers(String query) {
    final searchLower = query.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        filteredCustomers = customers;
      } else {
        filteredCustomers = customers.where((customer) {
          final name = (customer['name'] ?? '').toLowerCase();
          final phone = (customer['phone'] ?? '').toLowerCase();
          return name.contains(searchLower) || phone.contains(searchLower);
        }).toList();
      }
    });
  }

  Widget _buildCustomerCard(Map<String, dynamic> customer) {
    final name = customer["name"] ?? "";
    final phone = customer["phone"] ?? "";

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0] : "?")),
        title: Text(name),
        subtitle: Text(phone),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          context.push(
            CustomerAccountScreen.routeName(
              widget.user.companyName,
              customer["_id"],
            ),
            extra: widget.user,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Customers",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh',
            onPressed: _loadCustomers,
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Customer',
            onPressed: () {
              // if (kIsWeb) {
              //   context.go(AddNewCustomer.routeName(_user.companyName));
              // } else {
              //   context
              //       .push(AddNewProduct.routeName(_user.companyName))
              //       .then((_) => _loadProducts());
              // }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showSearchBar)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: TextField(
                controller: searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search product by name, code, or type...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      searchController.clear();
                      _filterCustomers('');
                      setState(() => _showSearchBar = false);
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: _filterCustomers,
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: googleInterText(
                    '${filteredCustomers.length} Customers Found',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.filter_list, color: Colors.black87),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.search, color: Colors.black87),
                  onPressed: () {
                    setState(() => _showSearchBar = true);
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: LayoutBuilder(
              builder: (context, innerConstraints) {
                bool isLarge = innerConstraints.maxWidth > 900;
                bool isLargeWeb = innerConstraints.maxWidth > 450;

                return
                // isLarge
                //     ? ConstrainedBox(
                //         constraints: const BoxConstraints(maxWidth: 1600),
                //         child: _buildBodyWeb(isLarge, isLargeWeb),
                //       )
                //     :
                _buildBody(isLarge, isLargeWeb);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(bool isLarge, bool isLargeWeb) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            googleInterTextLato('Loading Customers...', fontSize: 18),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              'Error loading products',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadCustomers,
              icon: const Icon(Icons.refresh),
              label: googleInterText('Retry', fontSize: 16),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          /// Customer List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredCustomers.isEmpty
                ? const Center(child: Text("No customers found"))
                : ListView.builder(
                    itemCount: filteredCustomers.length,
                    itemBuilder: (context, index) {
                      return _buildCustomerCard(filteredCustomers[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
