import 'package:flutter/material.dart';

import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/textForm_form.dart';

class GstFields extends StatefulWidget {
  final Function(double) onGstChanged;

  const GstFields({super.key, required this.onGstChanged});

  @override
  State<GstFields> createState() => _GstFieldsState();
}

class _GstFieldsState extends State<GstFields> {
  final TextEditingController _cgstController = TextEditingController();
  final TextEditingController _sgstController = TextEditingController();
  double totalGST = 0.0;

  void _calculateGST() {
    double cgst = double.tryParse(_cgstController.text) ?? 0.0;
    double sgst = double.tryParse(_sgstController.text) ?? 0.0;
    setState(() {
      totalGST = cgst + sgst;
    });
    widget.onGstChanged(totalGST); // send to parent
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
                      hintText: '9%',
                      prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
                      (value) => value!.isEmpty ? "Enter CGST Value" : null,
                      onChanged: (value) => _calculateGST(),
                      keyboardType: TextInputType.number,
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
                      hintText: '9%',
                      prefixIcon: Image.asset('assets/icon/gst.png', scale: 19),
                      (value) => value!.isEmpty ? "Enter SGST Value" : null,
                      onChanged: (value) => _calculateGST(),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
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
