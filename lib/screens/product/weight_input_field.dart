import 'package:flutter/material.dart';
import '../../utils/code/text_code.dart';
import '../../utils/form/textForm_form.dart';

class WeightInputField extends StatefulWidget {
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<String> onUnitChanged;

  const WeightInputField({
    super.key,
    required this.onWeightChanged,
    required this.onUnitChanged,
  });

  @override
  State<WeightInputField> createState() => _WeightInputFieldState();
}

class _WeightInputFieldState extends State<WeightInputField> {
  final TextEditingController _weightController = TextEditingController();
  String _selectedUnit = 'kg';
  final List<String> weightUnits = ['mg', 'g', 'kg'];

  @override
  void initState() {
    super.initState();
    _weightController.text = '';
    // Send initial unit to parent
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onUnitChanged(_selectedUnit);
    });
  }

  void _onWeightChanged(String value) {
    double weight = double.tryParse(value) ?? 0.0;
    widget.onWeightChanged(weight);
  }

  void _onUnitChanged(String? newUnit) {
    if (newUnit == null) return;
    setState(() {
      _selectedUnit = newUnit;
    });
    widget.onUnitChanged(newUnit);
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  textFieldHighLight('Weight'),
                  textFormField(
                    _weightController,
                    hintText: 'Enter weight',
                    prefixIcon: Icon(Icons.scale, size: 22),
                    (value) => value!.isEmpty ? 'Enter weight value' : null,
                    onChanged: _onWeightChanged,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  textFieldHighLight('Unit'),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedUnit,
                        isExpanded: true,
                        items: weightUnits.map((String unit) {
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
            ),
          ],
        ),
      ],
    );
  }
}
