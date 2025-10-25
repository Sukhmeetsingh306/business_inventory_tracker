import 'package:flutter/material.dart';

import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/textForm_form.dart';

class GstFields extends StatefulWidget {
  final Function(double cgst, double sgst, double totalGst) onGstChanged;

  const GstFields({super.key, required this.onGstChanged});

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
    // Initialize with zero values
    _cgstController.text = '';
    _sgstController.text = '';
  }

  void _calculateGST() {
    cgst = double.tryParse(_cgstController.text) ?? 0.0;
    sgst = double.tryParse(_sgstController.text) ?? 0.0;
    setState(() {
      totalGST = cgst + sgst;
    });
    widget.onGstChanged(cgst, sgst, totalGST); // send all values to parent
  }

  @override
  void dispose() {
    // Clean up controllers when widget is disposed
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
