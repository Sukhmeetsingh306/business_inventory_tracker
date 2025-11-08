import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../code/text_code.dart';

class DropDownButtonForm extends StatefulWidget {
  final String? selectedCode;
  final List<String> productCodes;
  final String name;
  final String hintText;
  final ValueChanged<String?> onPressed;
  final String? Function(String?)? validator;

  const DropDownButtonForm({
    super.key,
    required this.selectedCode,
    required this.productCodes,
    required this.name,
    required this.hintText,
    required this.onPressed,
    this.validator,
  });

  @override
  State<DropDownButtonForm> createState() => _DropDownButtonState();
}

class _DropDownButtonState extends State<DropDownButtonForm> {
  List<DropdownMenuItem<String>> _buildDropdownItems(
    String label,
    List<String> options,
  ) {
    // Remove duplicates preserving order
    final uniqueOptions = options.toSet().toList();

    List<DropdownMenuItem<String>> items = [
      DropdownMenuItem<String>(
        value: 'create_new',
        child: googleInterText('+ Create New', fontSize: 16),
      ),
    ];

    items.addAll(
      uniqueOptions.map((opt) {
        return DropdownMenuItem<String>(value: opt, child: Text(opt));
      }).toList(),
    );

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final uniqueOptions = widget.productCodes.toSet().toList();
    String? selectedValue = widget.selectedCode;

    if (!uniqueOptions.contains(selectedValue)) {
      selectedValue = null;
    }

    return Column(
      children: [
        textFieldHighLight(widget.name),
        DropdownButtonFormField<String>(
          isExpanded: true, // Prevent overflow
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: GoogleFonts.getFont(
              'Inter',
              color: Colors.grey,
              fontWeight: FontWeight.w400,
              fontSize: 16,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.never,
            border: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey),
              borderRadius: BorderRadius.circular(10.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey),
              borderRadius: BorderRadius.circular(10.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.grey),
              borderRadius: BorderRadius.circular(10.0),
            ),
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.category_outlined),
          ),
          initialValue: selectedValue,
          items: _buildDropdownItems(widget.name, uniqueOptions),
          onChanged: widget.onPressed,
          validator: widget.validator,
        ),
      ],
    );
  }
}
