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
    // Set initial values if provided
    if (widget.initialCgst != null && widget.initialCgst! > 0) {
      cgst = widget.initialCgst!;
      _cgstController.text = cgst.toString();
    }
    if (widget.initialSgst != null && widget.initialSgst! > 0) {
      sgst = widget.initialSgst!;
      _sgstController.text = sgst.toString();
    }

    // Calculate initial GST after frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _calculateGST();
      }
    });
  }

  void _calculateGST() {
    cgst = double.tryParse(_cgstController.text) ?? 0.0;
    sgst = double.tryParse(_sgstController.text) ?? 0.0;

    // Schedule setState for after current frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          totalGST = cgst + sgst;
        });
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
                    textFormField(
                      _cgstController,
                      hintText: '9',
                      prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
                      (value) => value!.isEmpty ? "Enter CGST Value" : null,
                      onChanged: (value) => _calculateGST(),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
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
                    textFormField(
                      _sgstController,
                      hintText: '9',
                      prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
                      (value) => value!.isEmpty ? "Enter SGST Value" : null,
                      onChanged: (value) => _calculateGST(),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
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
