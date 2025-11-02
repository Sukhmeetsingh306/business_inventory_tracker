// screens/sales/sale_detail_screen.dart
import 'package:business_inventory_app/utils/space_widget_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/appTextButton_form.dart';
import '../../utils/theme/color/color_theme.dart';
import 'invoice_pdf.dart';
import 'invoice_preview_screen.dart';

class SaleDetailScreen extends StatelessWidget {
  final LoginModelApi user;
  final SaleModelApi sale;

  const SaleDetailScreen({super.key, required this.user, required this.sale});

  static String routeName(String companyName, String saleId) =>
      '/$companyName/sales/$saleId';
  static String routePath(String companyName) => '/$companyName/sales/:saleId';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: ColorTheme.color.warehouseBackgroundColor,
        title: googleInterText(
          "Invoice #${sale.invoiceNo}",
          color: ColorTheme.color.textWhiteColor,
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.print),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      InvoicePreviewScreen(user: user, sale: sale),
                ),
              );
            },
          ),

          // In invoice_preview_screen.dart or sale_detail_screen.dart
          IconButton(
            icon: Icon(Icons.share),
            tooltip: 'Share Invoice',
            onPressed: () async {
              try {
                // Show loading
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) =>
                      Center(child: CircularProgressIndicator()),
                );

                // ✅ Generate and share PDF
                await InvoicePdfGenerator.generateAndShareInvoice(sale);

                // Close loading
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                // Close loading
                if (context.mounted) Navigator.pop(context);

                // Show error
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error sharing invoice: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Business Info Card
            _buildSectionCard(
              title: 'Business Information',
              children: [
                _buildDetailRow('Business Name', sale.businessName),
                if (sale.businessAddress != null)
                  _buildDetailRow('Address', sale.businessAddress!),
                if (sale.gstin != null) _buildDetailRow('GSTIN', sale.gstin!),
              ],
            ),

            SizedBox(height: 16),

            // Customer Info Card
            _buildSectionCard(
              title: 'Customer Information',
              children: [
                _buildDetailRow('Billed To', sale.billedTo),
                if (sale.customerPhone != null)
                  _buildDetailRow('Phone', sale.customerPhone!),
                if (sale.customerEmail != null)
                  _buildDetailRow('Email', sale.customerEmail!),
                if (sale.customerAddress != null)
                  _buildDetailRow('Address', sale.customerAddress!),
                if (sale.customerGSTIN != null)
                  _buildDetailRow('GSTIN', sale.customerGSTIN!),
              ],
            ),

            SizedBox(height: 16),

            // Items Card
            _buildSectionCard(
              title: 'Items (${sale.items.length})',
              children: [
                ListView.separated(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: sale.items.length,
                  separatorBuilder: (context, index) => Divider(),
                  itemBuilder: (context, index) {
                    final item = sale.items[index];
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: googleInterText(
                                  '${item.srNo}. ${item.description}',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              googleInterText(
                                '₹${item.amount.toStringAsFixed(2)}',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ],
                          ),
                          SizedBox(height: 4),
                          Row(
                            children: [
                              googleInterText(
                                'Qty: ${item.quantity} ${item.unit}',
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                              SizedBox(width: 16),
                              googleInterText(
                                '@ ₹${item.costRate.toStringAsFixed(2)}',
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                          if (item.hsnSacCode != null)
                            googleInterText(
                              'HSN: ${item.hsnSacCode}',
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),

            SizedBox(height: 16),

            // Totals Card
            _buildSectionCard(
              title: 'Billing Summary',
              children: [
                _buildTotalRow('Subtotal', sale.subtotal),
                _buildTotalRow('CGST', sale.totalCGST),
                _buildTotalRow('SGST', sale.totalSGST),
                Divider(thickness: 2),
                _buildTotalRow(
                  'Grand Total',
                  sale.grandTotal,
                  isGrandTotal: true,
                ),
                _buildTotalRow(
                  'Paid Amount',
                  sale.paidAmount,
                  color: Colors.green,
                ),
                _buildTotalRow('Due Amount', sale.dueAmount, color: Colors.red),
              ],
            ),

            SizedBox(height: 16),

            // Payment Info Card
            _buildSectionCard(
              title: 'Payment Information',
              children: [
                _buildDetailRow('Status', sale.paymentStatus),
                _buildDetailRow('Method', sale.paymentMethod ?? 'N/A'),
                if (sale.paymentDate != null)
                  _buildDetailRow(
                    'Payment Date',
                    '${sale.paymentDate!.day}/${sale.paymentDate!.month}/${sale.paymentDate!.year}',
                  ),
              ],
            ),

            if (sale.notes != null && sale.notes!.isNotEmpty) ...[
              SizedBox(height: 16),
              _buildSectionCard(
                title: 'Notes',
                children: [
                  googleInterText(
                    sale.notes!,
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ],
              ),
            ],
            sizedBoxH15(),
            buttonWithIcon(
              'Edit Invoice',
              Icon(Icons.edit),
              onPressed: () {
                if (kIsWeb) {
                  context.go(
                    '/${user.companyName}/sales/edit/${sale.id}',
                    extra: {'user': user, 'sale': sale},
                  );
                } else {
                  context.push(
                    '/${user.companyName}/sales/edit/${sale.id}',
                    extra: {'user': user, 'sale': sale},
                  );
                }
              },
            ),
            sizedBoxH20(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            googleInterText(
              title,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ColorTheme.color.warehouseBackgroundColor,
            ),
            SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: googleInterText(
              label,
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          Expanded(
            flex: 3,
            child: googleInterText(
              value,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(
    String label,
    double value, {
    bool isGrandTotal = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          googleInterText(
            label,
            fontSize: isGrandTotal ? 18 : 16,
            fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
          ),
          googleInterText(
            '₹${value.toStringAsFixed(2)}',
            fontSize: isGrandTotal ? 18 : 16,
            fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
            color:
                color ?? (isGrandTotal ? Colors.green.shade700 : Colors.black),
          ),
        ],
      ),
    );
  }
}
