import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class PosMobileScanner extends StatefulWidget {
  final void Function(String code) onScanned;

  const PosMobileScanner({super.key, required this.onScanned});

  @override
  State<PosMobileScanner> createState() => _PosMobileScannerState();
}

class _PosMobileScannerState extends State<PosMobileScanner> {
  bool _locked = false;

  void _handleDetect(BarcodeCapture capture) {
    if (_locked) return;

    final barcode = capture.barcodes.firstOrNull;
    final value = barcode?.rawValue;

    if (value == null || value.isEmpty) return;

    _locked = true; // prevent multiple fires
    widget.onScanned(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          MobileScanner(onDetect: _handleDetect),

          // Overlay UI
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withOpacity(0.5)),
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 40,
              color: Colors.black.withOpacity(0.5),
              alignment: Alignment.center,
              child: const Text(
                'Align barcode inside frame',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
