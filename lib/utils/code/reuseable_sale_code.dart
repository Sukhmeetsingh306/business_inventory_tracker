import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../api/model/login_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/theme/color/color_theme.dart';
import '../../utils/code/sales_fun_code.dart';

class RecentSalesWidget extends StatelessWidget {
  final LoginModelApi user;
  final List<SaleModelApi> recentSales;
  final bool isLargeScreen;
  final bool? viewAll;

  const RecentSalesWidget({
    super.key,
    required this.user,
    required this.recentSales,
    required this.isLargeScreen,
    this.viewAll = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (viewAll == true)
              googleInterText(
                'Recent Sales',
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),

            if (viewAll == true)
              if (recentSales.isNotEmpty)
                TextButton(
                  onPressed: () {
                    if (kIsWeb) {
                      context.go(
                        '/${user.companyName}/sales/list',
                        extra: {'user': user},
                      );
                    } else {
                      context.push(
                        '/${user.companyName}/sales/list',
                        extra: {'user': user},
                      );
                    }
                  },
                  child: const Text("View All"),
                ),
          ],
        ),

        const SizedBox(height: 12),
        if (recentSales.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),

                  const SizedBox(height: 16),

                  googleInterText(
                    'No recent sales',
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),

            itemCount: recentSales.length > (isLargeScreen ? 10 : 5)
                ? (isLargeScreen ? 10 : 5)
                : recentSales.length,

            itemBuilder: (context, index) {
              return buildRecentSaleCard(context, recentSales[index], user);
            },
          ),
      ],
    );
  }
}

Widget buildSaleCard({
  required BuildContext context,
  required SaleModelApi sale,
  required LoginModelApi user,
}) {
  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: InkWell(
      onTap: () {
        if (kIsWeb) {
          context.go(
            '/${user.companyName}/sales/${sale.id}',
            extra: {'user': user, 'sale': sale},
          );
        } else {
          context.push(
            '/${user.companyName}/sales/${sale.id}',
            extra: {'user': user, 'sale': sale},
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: getPaymentStatusColor(
                  sale.status == "Cancelled" ? "Cancelled" : sale.paymentStatus,
                ).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.receipt,
                color: getPaymentStatusColor(
                  sale.status == "Cancelled" ? "Cancelled" : sale.paymentStatus,
                ),
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    'Invoice #${sale.invoiceNo ?? "N/A"}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),

                  const SizedBox(height: 4),

                  googleInterText(
                    sale.billedTo,
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                /// AMOUNT
                googleInterText(
                  SalesCalc.money(SalesCalc.finalAmount(sale)),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sale.status == "Cancelled"
                      ? ColorTheme.color.deleteColor
                      : Colors.green.shade700,
                ),

                const SizedBox(height: 4),

                /// STATUS BADGE
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: getPaymentStatusColor(
                      sale.status == "Cancelled"
                          ? "Cancelled"
                          : sale.paymentStatus,
                    ).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: getPaymentStatusColor(
                        sale.status == "Cancelled"
                            ? "Cancelled"
                            : sale.paymentStatus,
                      ),
                    ),
                  ),
                  child: googleInterText(
                    sale.status == "Cancelled"
                        ? "Cancelled"
                        : sale.paymentStatus,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: getPaymentStatusColor(sale.paymentStatus),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Color getPaymentStatusColor(String paymentStatus) {
  switch (paymentStatus) {
    case 'Paid':
      return Colors.green;
    case 'Unpaid':
      return const Color.fromARGB(218, 243, 84, 73);
    case 'Partial':
      return Colors.orange;
    case 'Cancelled':
      return ColorTheme.color.deleteColor;
    default:
      return Colors.grey;
  }
}

Widget buildRecentSaleCard(
  BuildContext context,
  SaleModelApi sale,
  LoginModelApi user,
) {
  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: InkWell(
      onTap: () {
        if (kIsWeb) {
          context.go(
            '/${user.companyName}/sales/${sale.id}',
            extra: {'user': user, 'sale': sale},
          );
        } else {
          context.push(
            '/${user.companyName}/sales/${sale.id}',
            extra: {'user': user, 'sale': sale},
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: getPaymentStatusColor(
                  sale.status == "Cancelled" ? "Cancelled" : sale.paymentStatus,
                ).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.receipt,
                color: getPaymentStatusColor(
                  sale.status == "Cancelled" ? "Cancelled" : sale.paymentStatus,
                ),
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  googleInterText(
                    'Invoice #${sale.invoiceNo ?? "N/A"}',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),

                  const SizedBox(height: 4),

                  googleInterText(
                    sale.billedTo,
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                /// AMOUNT
                googleInterText(
                  SalesCalc.money(SalesCalc.finalAmount(sale)),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sale.status == "Cancelled"
                      ? ColorTheme.color.deleteColor
                      : Colors.green.shade700,
                ),

                const SizedBox(height: 4),

                /// STATUS BADGE
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: getPaymentStatusColor(
                      sale.status == "Cancelled"
                          ? "Cancelled"
                          : sale.paymentStatus,
                    ).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: getPaymentStatusColor(
                        sale.status == "Cancelled"
                            ? "Cancelled"
                            : sale.paymentStatus,
                      ),
                    ),
                  ),
                  child: googleInterText(
                    sale.status == "Cancelled"
                        ? "Cancelled"
                        : sale.paymentStatus,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: getPaymentStatusColor(
                      sale.status == "Cancelled"
                          ? "Cancelled"
                          : sale.paymentStatus,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
