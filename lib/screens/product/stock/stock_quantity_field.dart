import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../../utils/fonts/google_fonts_utils.dart';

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
  final FocusNode _focusNode = FocusNode();
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _quantity = int.tryParse(widget.controller.text) ?? 0;
    widget.controller.addListener(_onControllerChanged);

    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        // Clear "0" when user starts editing
        if (widget.controller.text.trim() == '0') {
          widget.controller.clear();
        }
      } else {
        // Restore "0" if left empty
        if (widget.controller.text.trim().isEmpty) {
          widget.controller.text = '0';
          _quantity = 0;
          widget.onChanged?.call(0);
        }
      }
    });
  }

  void _onControllerChanged() {
    if (_isDisposed || !mounted) return;

    final newVal = int.tryParse(widget.controller.text) ?? 0;
    if (newVal != _quantity) {
      setState(() {
        _quantity = newVal;
      });
      widget.onChanged?.call(_quantity);
    }
  }

  void _increment() {
    if (_isDisposed || !mounted) return;

    setState(() {
      _quantity++;
      widget.controller.text = _quantity.toString();
    });
    widget.onChanged?.call(_quantity);
  }

  void _decrement() {
    if (_isDisposed || !mounted) return;

    if (_quantity > 0) {
      setState(() {
        _quantity--;
        widget.controller.text = _quantity.toString();
      });
      widget.onChanged?.call(_quantity);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    widget.controller.removeListener(_onControllerChanged);
    _focusNode.dispose();
    super.dispose();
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
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  final newVal = int.tryParse(value) ?? 0;
                  if (newVal != _quantity && mounted) {
                    setState(() {
                      _quantity = newVal;
                    });
                    widget.onChanged?.call(_quantity);
                  }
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
