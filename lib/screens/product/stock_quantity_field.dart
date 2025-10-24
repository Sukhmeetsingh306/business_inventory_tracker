import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../utils/fonts/google_fonts_utils.dart';

class StockQuantityField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<int>? onChanged;

  const StockQuantityField({
    super.key,
    required this.controller,
    this.onChanged,
  });

  @override
  State<StockQuantityField> createState() => _StockQuantityFieldState();
}

class _StockQuantityFieldState extends State<StockQuantityField> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = int.tryParse(widget.controller.text) ?? 0;

    widget.controller.addListener(() {
      final newVal = int.tryParse(widget.controller.text) ?? 0;
      if (newVal != _quantity) {
        setState(() {
          _quantity = newVal;
          // Callback for outside updates
          if (widget.onChanged != null) widget.onChanged!(_quantity);
        });
      }
    });
  }

  void _increment() {
    setState(() {
      _quantity++;
      widget.controller.text = _quantity.toString();
      if (widget.onChanged != null) widget.onChanged!(_quantity);
    });
  }

  void _decrement() {
    if (_quantity > 0) {
      setState(() {
        _quantity--;
        widget.controller.text = _quantity.toString();
        if (widget.onChanged != null) widget.onChanged!(_quantity);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        googleInterText('Pieces', fontSize: 18, fontWeight: FontWeight.w600),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: _decrement,
            ),
            SizedBox(
              width: 70,
              height: 45,
              child: TextFormField(
                controller: widget.controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter quantity';
                  }
                  final num? val = int.tryParse(value);
                  if (val == null) {
                    return 'Invalid number';
                  }
                  if (val < 0) {
                    return 'Cannot be negative';
                  }
                  return null;
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _increment,
            ),
          ],
        ),
      ],
    );
  }
}
