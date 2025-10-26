import 'package:flutter/material.dart';

import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/textForm_form.dart';

class GstFields extends StatefulWidget {
  final Function(double cgst, double sgst, double totalGst) onGstChanged;
  final double? initialCgst;
  final double? initialSgst;

  const GstFields({
    super.key,
    required this.onGstChanged,
    this.initialCgst,
    this.initialSgst,
  });

  @override
  State<GstFields> createState() => _GstFieldsState();
}

class _GstFieldsState extends State<GstFields> {
  final TextEditingController _cgstController = TextEditingController();
  final TextEditingController _sgstController = TextEditingController();
  double cgst = 0.0;
  double sgst = 0.0;
  double totalGST = 0.0;

  @override
  void initState() {
    super.initState();
    _initializeValues();
  }

  void _initializeValues() {
    // Set initial values if provided or default to 0
    cgst = widget.initialCgst ?? 0.0;
    sgst = widget.initialSgst ?? 0.0;

    _cgstController.text = cgst == 0.0
        ? '0'
        : widget.initialCgst?.toString() ?? cgst.toString();
    _sgstController.text = sgst == 0.0
        ? '0'
        : widget.initialSgst?.toString() ?? sgst.toString();

    // Calculate initial GST after frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _calculateGST();
    });
  }

  void _calculateGST() {
    // Parse text values (if empty, fallback to 0)
    cgst =
        double.tryParse(
          _cgstController.text.isEmpty ? '0' : _cgstController.text,
        ) ??
        0.0;
    sgst =
        double.tryParse(
          _sgstController.text.isEmpty ? '0' : _sgstController.text,
        ) ??
        0.0;

    // Schedule state update
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          totalGST = cgst + sgst;
        });
        // Notify parent widget
        widget.onGstChanged(cgst, sgst, totalGST);
      }
    });
  }

  @override
  void dispose() {
    _cgstController.dispose();
    _sgstController.dispose();
    super.dispose();
  }

  void _onFieldFocusGained(TextEditingController controller) {
    if (controller.text.trim() == '0') {
      controller.clear();
    }
  }

  void _onFieldFocusLost(TextEditingController controller) {
    if (controller.text.trim().isEmpty) {
      controller.text = '0';
      _calculateGST();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(4.0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    textFieldHighLight("CGST (%)"),
                    Focus(
                      onFocusChange: (hasFocus) {
                        if (hasFocus) {
                          _onFieldFocusGained(_cgstController);
                        } else {
                          _onFieldFocusLost(_cgstController);
                        }
                      },
                      child: textFormField(
                        _cgstController,
                        hintText: '0',
                        prefixIcon: Image.asset(
                          'assets/icon/gst.png',
                          scale: 19,
                        ),
                        (value) => value!.isEmpty ? "Enter CGST Value" : null,
                        onChanged: (value) => _calculateGST(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    textFieldHighLight("SGST (%)"),
                    Focus(
                      onFocusChange: (hasFocus) {
                        if (hasFocus) {
                          _onFieldFocusGained(_sgstController);
                        } else {
                          _onFieldFocusLost(_sgstController);
                        }
                      },
                      child: textFormField(
                        _sgstController,
                        hintText: '0',
                        prefixIcon: Image.asset(
                          'assets/icon/gst.png',
                          scale: 19,
                        ),
                        (value) => value!.isEmpty ? "Enter SGST Value" : null,
                        onChanged: (value) => _calculateGST(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: googleInterText(
            "Total GST: ${totalGST.toStringAsFixed(2)}%",
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
