import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/code/text_code.dart';
import '../../utils/fonts/google_fonts_utils.dart';
import '../../utils/form/textForm_form.dart';

class GstFields extends StatefulWidget {
  final Function(double cgst, double sgst, double totalGst) onGstChanged;
  final double? initialCgst;
  final double? initialSgst;
  final bool isIncludingGst;

  const GstFields({
    super.key,
    required this.onGstChanged,
    this.initialCgst,
    this.initialSgst,
    required this.isIncludingGst,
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
  void didUpdateWidget(covariant GstFields oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Defer changes until the current build frame is done
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Switched to "Including GST"
      if (widget.isIncludingGst && !oldWidget.isIncludingGst) {
        _cgstController.clear();
        _sgstController.clear();

        setState(() {
          cgst = 0;
          sgst = 0;
          totalGST = 0;
        });

        widget.onGstChanged(0, 0, 0);
      }

      // Switched back to "Excluding GST"
      if (!widget.isIncludingGst && oldWidget.isIncludingGst) {
        _cgstController.text = '0';
        _sgstController.text = '0';
        _calculateGST();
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
                        (value) {
                          if (widget.isIncludingGst) {
                            if (value == null || value.trim().isEmpty) {
                              return "Enter CGST";
                            }
                            final v = double.tryParse(value);
                            if (v == null || v <= 0) {
                              return "Invalid CGST";
                            }
                          }
                          return null;
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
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
                        (value) {
                          if (widget.isIncludingGst) {
                            if (value == null || value.trim().isEmpty) {
                              return "Enter SGST";
                            }
                            final v = double.tryParse(value);
                            if (v == null || v <= 0) {
                              return "Invalid SGST";
                            }
                          }
                          return null;
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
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
