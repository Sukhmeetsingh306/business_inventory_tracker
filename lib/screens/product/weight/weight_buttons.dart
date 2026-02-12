import 'package:flutter/material.dart';
import '../../../utils/code/text_code.dart';
import '../../../utils/fonts/google_fonts_utils.dart';

class WeightInputWithButtons extends StatefulWidget {
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<String> onUnitChanged;
  final double initialWeight; // In kg
  final String initialUnit; // 'kg' | 'g' | 'mg'

  const WeightInputWithButtons({
    super.key,
    required this.onWeightChanged,
    required this.onUnitChanged,
    required this.initialWeight,
    required this.initialUnit,
  });

  @override
  State<WeightInputWithButtons> createState() => _WeightInputWithButtonsState();
}

class _WeightInputWithButtonsState extends State<WeightInputWithButtons> {
  final TextEditingController _weightController = TextEditingController();
  String _selectedUnit = 'kg';
  final List<String> _units = ['mg', 'g', 'kg'];
  double _weight = 0.0;

  @override
  void initState() {
    super.initState();
    _selectedUnit = widget.initialUnit;
    _weight = widget.initialWeight;
    _weightController.text = _formatWeight(_weight);
  }

  String _formatWeight(double value) {
    return value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  }

  void _incrementWeight() {
    double step = _selectedUnit == 'kg'
        ? 0.1
        : _selectedUnit == 'g'
        ? 1
        : 10;
    setState(() {
      _weight += step;
      _weightController.text = _formatWeight(_weight);
    });
    widget.onWeightChanged(_weight);
  }

  void _decrementWeight() {
    double step = _selectedUnit == 'kg'
        ? 0.1
        : _selectedUnit == 'g'
        ? 1
        : 10;
    setState(() {
      _weight -= step;
      if (_weight < 0) _weight = 0;
      _weightController.text = _formatWeight(_weight);
    });
    widget.onWeightChanged(_weight);
  }

  void _onFocusGained() {
    if (_weightController.text.trim() == '0') {
      _weightController.clear();
    }
  }

  void _onFocusLost() {
    if (_weightController.text.trim().isEmpty) {
      _weightController.text = '0';
      _weight = 0;
      widget.onWeightChanged(_weight);
    }
  }

  void _onWeightChanged(String value) {
    final newWeight = double.tryParse(value) ?? 0.0;
    setState(() => _weight = newWeight);
    widget.onWeightChanged(newWeight);
  }

  void _onUnitChanged(String? newUnit) {
    if (newUnit == null) return;
    setState(() {
      _selectedUnit = newUnit;
    });
    widget.onUnitChanged(newUnit);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        textFieldHighLight('Product Weight'),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Input row with increment/decrement buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: _decrementWeight,
                            icon: const Icon(Icons.remove_circle_outline),
                            color: Colors.red.shade700,
                            iconSize: 28,
                          ),
                          Expanded(
                            child: Focus(
                              onFocusChange: (hasFocus) {
                                hasFocus ? _onFocusGained() : _onFocusLost();
                              },
                              child: TextFormField(
                                controller: _weightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                ),
                                onChanged: _onWeightChanged,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _incrementWeight,
                            icon: const Icon(Icons.add_circle_outline),
                            color: Colors.green.shade800,
                            iconSize: 28,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Unit Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.grey.shade100,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedUnit,
                          items: _units.map((String unit) {
                            return DropdownMenuItem<String>(
                              value: unit,
                              child: Text(unit),
                            );
                          }).toList(),
                          onChanged: _onUnitChanged,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Center(
                  child: googleInterText(
                    'Current Weight: ${_formatWeight(_weight)} $_selectedUnit',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }
}
