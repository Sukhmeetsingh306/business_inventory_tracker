import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../code/text_code.dart';

import '../theme/color/color_theme.dart';

class DropDownButtonForm extends StatefulWidget {
  final String? selectedCode;
  final List<String> productCodes;
  final String name;
  final String hintText;
  final ValueChanged onPressed;

  const DropDownButtonForm({
    super.key,
    required this.selectedCode,
    required this.productCodes,
    required this.name,
    required this.hintText,
    required this.onPressed,
  });

  @override
  State<DropDownButtonForm> createState() => _DropDownButtonState();
}

class _DropDownButtonState extends State<DropDownButtonForm> {
  List<DropdownMenuItem<String>> _buildDropdownItems(
    String label,
    List<String> options,
  ) {
    List<DropdownMenuItem<String>> items = [
      DropdownMenuItem<String>(
        value: 'create_new',
        child: Text(
          '+ Create New',
          style: TextStyle(color: ColorTheme.color.warehouseBackgroundColor),
        ),
      ),
    ];

    items.addAll(
      options.map((opt) {
        return DropdownMenuItem<String>(value: opt, child: Text(opt));
      }).toList(),
    );

    return items;
  }

  @override
  Widget build(BuildContext context) {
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
          initialValue: widget.selectedCode,
          items: _buildDropdownItems(widget.name, widget.productCodes),
          onChanged: widget.onPressed,
        ),
      ],
    );
  }
}
