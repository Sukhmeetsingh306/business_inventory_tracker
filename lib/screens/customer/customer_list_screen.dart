import 'package:business_inventory_app/api/model/login_model_api.dart';
import 'package:flutter/material.dart';
import '../../api/controllers/customer_controllers_api.dart';
import '../../globals_variables.dart';

import 'package:go_router/go_router.dart';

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

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    final data = await _customerApi.fetchCustomerList(
      context: context,
      webUri: webUri,
    );

    setState(() {
      customers = data;
      filteredCustomers = data;
      isLoading = false;
    });
  }

  void _searchCustomer(String value) {
    final query = value.toLowerCase();

    setState(() {
      filteredCustomers = customers.where((c) {
        final name = (c["name"] ?? "").toLowerCase();
        final phone = (c["phone"] ?? "").toLowerCase();

        return name.contains(query) || phone.contains(query);
      }).toList();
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
      appBar: AppBar(title: const Text("Customers")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// Search Field
            TextField(
              controller: searchController,
              decoration: const InputDecoration(
                hintText: "Search customer",
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _searchCustomer,
            ),

            const SizedBox(height: 16),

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
      ),
    );
  }
}
