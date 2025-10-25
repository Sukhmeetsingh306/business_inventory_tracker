import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:flutter/material.dart';

import '../../utils/theme/color/color_theme.dart';
import 'stock_quantity_field.dart';
import 'weight_input_field.dart';

enum SingingCharacter { pieces, weight }

class StockInputWidget extends StatefulWidget {
  final ValueChanged<double>
  onStockChanged; // Changed to double to handle weight
  final ValueChanged<String> onUnitChanged;
  final TextEditingController? controller;

  const StockInputWidget({
    super.key,
    required this.onStockChanged,
    required this.onUnitChanged,
    this.controller,
  });

  @override
  State<StockInputWidget> createState() => _StockInputWidgetState();
}

class _StockInputWidgetState extends State<StockInputWidget> {
  SingingCharacter _character = SingingCharacter.pieces;
  String _selectedWeightUnit = 'kg';
  double _stockValue = 0.0; // Changed to double

  final TextEditingController _pieceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pieceController.text = '0';
    // Send initial values
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onUnitChanged('pieces');
      widget.onStockChanged(0.0);
    });
  }

  void _onRadioChanged(SingingCharacter? value) {
    if (value == null) return;
    setState(() {
      _character = value;

      if (_character == SingingCharacter.weight) {
        widget.onUnitChanged(_selectedWeightUnit);
        widget.onStockChanged(_stockValue); // Send current weight value
      } else {
        widget.onUnitChanged('pieces');
        double pieceCount = double.tryParse(_pieceController.text) ?? 0.0;
        widget.onStockChanged(pieceCount);
      }
    });
  }

  void _onPieceChanged(int value) {
    setState(() {
      _stockValue = value.toDouble();
    });
    widget.onStockChanged(_stockValue);
  }

  void _onWeightChanged(double value) {
    setState(() {
      _stockValue = value;
    });
    widget.onStockChanged(value);
  }

  void _onWeightUnitChanged(String unit) {
    setState(() {
      _selectedWeightUnit = unit;
    });
    widget.onUnitChanged(unit);
  }

  @override
  void dispose() {
    _pieceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            GestureDetector(
              onTap: () => _onRadioChanged(SingingCharacter.pieces),
              child: Row(
                children: [
                  Radio<SingingCharacter>(
                    value: SingingCharacter.pieces,
                    groupValue: _character,
                    onChanged: _onRadioChanged,
                    fillColor: WidgetStateColor.resolveWith((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.selected)) {
                        return ColorTheme.color.warehouseBackgroundColor;
                      } else {
                        return Colors.black;
                      }
                    }),
                  ),
                  googleInterText('Pieces', fontSize: 15),
                ],
              ),
            ),
            const SizedBox(width: 20),
            GestureDetector(
              onTap: () => _onRadioChanged(SingingCharacter.weight),
              child: Row(
                children: [
                  Radio<SingingCharacter>(
                    value: SingingCharacter.weight,
                    groupValue: _character,
                    onChanged: _onRadioChanged,
                    fillColor: WidgetStateColor.resolveWith((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.selected)) {
                        return ColorTheme.color.warehouseBackgroundColor;
                      } else {
                        return Colors.black;
                      }
                    }),
                  ),
                  googleInterText('Weight', fontSize: 15),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Conditional UI
        if (_character == SingingCharacter.weight)
          WeightInputField(
            onWeightChanged: _onWeightChanged,
            onUnitChanged: _onWeightUnitChanged,
          )
        else
          StockQuantityField(
            controller: _pieceController,
            onChanged: _onPieceChanged,
          ),
      ],
    );
  }
}
