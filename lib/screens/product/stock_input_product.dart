import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:flutter/material.dart';

import '../../utils/theme/color/color_theme.dart';
import 'stock_quantity_field.dart';
import 'weight_input_field.dart';

enum SingingCharacter { weight, pieces }

class StockInputWidget extends StatefulWidget {
  final ValueChanged<int> onStockChanged;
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
  int _pieceCount = 0;

  final TextEditingController _pieceController = TextEditingController();

  final List<String> weightUnits = ['mg', 'g', 'kg'];

  void _onRadioChanged(SingingCharacter? value) {
    if (value == null) return;
    setState(() {
      _character = value;

      if (_character == SingingCharacter.weight) {
        widget.onUnitChanged(_selectedWeightUnit);
        widget.onStockChanged(0);
      } else {
        widget.onUnitChanged('pieces');
        widget.onStockChanged(_pieceCount);
      }
    });
  }

  void _onPieceChanged(int value) {
    setState(() {
      _pieceCount = value;
      widget.onStockChanged(_pieceCount);
    });
  }

  @override
  void initState() {
    super.initState();
    _pieceController.text = _pieceCount.toString();
    widget.onUnitChanged(_selectedWeightUnit);
    widget.onStockChanged(0);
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
              onTap: () => setState(() {
                _character = SingingCharacter.pieces;
                _onRadioChanged;
              }),
              child: Row(
                children: [
                  RadioGroup<SingingCharacter>(
                    groupValue: _character,
                    onChanged: (SingingCharacter? value) {
                      setState(() {
                        _character = SingingCharacter.pieces;
                        _onRadioChanged;
                      });
                    },
                    child: Row(
                      children: [
                        GestureDetector(
                          child: Row(
                            children: [
                              Radio<SingingCharacter>(
                                value: SingingCharacter.pieces,
                                fillColor: WidgetStateColor.resolveWith((
                                  Set<WidgetState> states,
                                ) {
                                  if (states.contains(WidgetState.selected)) {
                                    return ColorTheme
                                        .color
                                        .warehouseBackgroundColor;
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
                          onTap: () => setState(() {
                            _character = SingingCharacter.weight;
                          }),
                          child: Row(
                            children: [
                              Radio<SingingCharacter>(
                                value: SingingCharacter.weight,
                                fillColor: WidgetStateColor.resolveWith((
                                  Set<WidgetState> states,
                                ) {
                                  if (states.contains(WidgetState.selected)) {
                                    return ColorTheme
                                        .color
                                        .warehouseBackgroundColor;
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
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Conditional UI
        if (_character == SingingCharacter.weight)
          WeightInputField(onWeightChanged: (val) {}, onUnitChanged: (unit) {})
        else
          StockQuantityField(
            controller: _pieceController,
            onChanged: _onPieceChanged,
          ),
      ],
    );
  }
}
