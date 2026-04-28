import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../api/model/product_model_api.dart';

/// ======================================================
/// BARCODE NORMALIZATION
/// ======================================================

String normalizeCode(String input) {
  return input.replaceAll('\n', '').replaceAll('\r', '').trim().toUpperCase();
}

/// Extract product name from barcode
String? extractProductName(String raw) {
  final cleaned = normalizeCode(raw);

  if (cleaned.contains('|')) {
    return cleaned.split('|').last.trim();
  }

  if (cleaned.contains('#')) {
    return cleaned.split('#').last.trim();
  }

  return null;
}

/// ======================================================
/// SCANNER OVERLAY
/// ======================================================

Widget scannerOverlay() {
  return Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      height: 36,
      color: Colors.black.withOpacity(0.5),
      alignment: Alignment.center,
      child: const Text(
        'Align barcode inside frame',
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
    ),
  );
}

/// ======================================================
/// MOBILE SCANNER
/// ======================================================

Widget buildMobileScanner(
  BuildContext context,
  void Function(ProductModelApi product) onProductFound, {
  required Map<String, ProductModelApi> productByName,
}) {
  return Padding(
    key: const ValueKey('scanner_mobile'),
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      height: 220,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            MobileScanner(
              onDetect: (capture) {
                final barcode = capture.barcodes.firstOrNull;
                final raw = barcode?.rawValue;

                if (raw == null || raw.isEmpty) return;

                final name = extractProductName(raw);

                if (name == null) return;

                final product = productByName[name];

                if (product == null) return;

                onProductFound(product);
              },
            ),
            scannerOverlay(),
          ],
        ),
      ),
    ),
  );
}

/// ======================================================
/// WEB CAMERA SCANNER
/// ======================================================

Widget buildWebCameraScanner(
  BuildContext context,
  void Function(ProductModelApi product) onProductFound,
  void Function() onCameraFailed, {
  required Map<String, ProductModelApi> productByName,
}) {
  return Padding(
    key: const ValueKey('scanner_web'),
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      height: 220,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            MobileScanner(
              controller: MobileScannerController(facing: CameraFacing.back),
              onDetect: (capture) {
                final barcode = capture.barcodes.firstOrNull;
                final raw = barcode?.rawValue;

                if (raw == null || raw.isEmpty) return;

                final name = extractProductName(raw);

                if (name == null) return;

                final product = productByName[name];

                if (product == null) return;

                onProductFound(product);
              },
              errorBuilder: (context, error) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  onCameraFailed();
                });

                return const SizedBox();
              },
            ),
            scannerOverlay(),
          ],
        ),
      ),
    ),
  );
}

/// ======================================================
/// HARDWARE SCANNER FALLBACK
/// ======================================================

Widget buildHardwareScannerFallback(
  void Function(ProductModelApi product) onProductFound,
) {
  return Container(
    height: 120,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey.shade300),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.qr_code_scanner, size: 40),
        SizedBox(height: 8),
        Text('Use external barcode scanner'),
        Text('Click and scan', style: TextStyle(fontSize: 12)),
      ],
    ),
  );
}

/// ======================================================
/// STOCK HELPERS
/// ======================================================

bool isWeightUnit(String unit) {
  final u = unit.toLowerCase();

  return [
    'kg',
    'g',
    'mg',
    'gram',
    'kilogram',
    'litre',
    'liter',
    'l',
    'ml',
  ].contains(u);
}

String formatQuantity(double qty, String unit) {
  if (isWeightUnit(unit)) {
    return qty.toStringAsFixed(qty == qty.toInt() ? 0 : 2);
  } else {
    return qty.toInt().toString();
  }
}

bool isLowStock(ProductModelApi p) {
  if (isWeightUnit(p.unit)) {
    return p.stock < 2;
  } else {
    return p.stock < 10;
  }
}

/// ======================================================
/// PRODUCT LIST BUILDER
/// ======================================================

Widget buildProductList({
  required BuildContext context,
  required List<ProductModelApi> filteredProducts,
  required void Function(ProductModelApi product) onSelect,
}) {
  final list = ListView.builder(
    shrinkWrap: true,
    itemCount: filteredProducts.length,
    itemBuilder: (context, index) {
      final product = filteredProducts[index];

      final outOfStock = product.stock <= 0;

      return ListTile(
        dense: true,
        enabled: !outOfStock,

        leading: Icon(
          Icons.inventory_2,
          color: outOfStock ? Colors.red : Colors.green,
        ),

        title: Text(
          product.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: outOfStock ? Colors.grey : Colors.black,
          ),
        ),

        subtitle: Text(
          'Stock: ${formatQuantity(product.stock, product.unit)} ${product.unit} | ₹${product.priceWithGst}',
        ),

        trailing: outOfStock
            ? const Text("Out of Stock", style: TextStyle(color: Colors.red))
            : null,

        onTap: outOfStock ? null : () => onSelect(product),
      );
    },
  );

  /// Web scroll fix
  if (kIsWeb) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(
        context,
      ).copyWith(scrollbars: false, overscroll: false),
      child: list,
    );
  }

  return list;
}
