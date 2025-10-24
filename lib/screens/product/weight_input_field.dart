import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final List<String> weightUnits = ['mg', 'g', 'kg'];
  String _selectedUnit = 'kg';

  @override
  void initState() {
    super.initState();
    widget.onUnitChanged(_selectedUnit);
    widget.onWeightChanged(0);
  }

  void _onUnitChanged(String? newUnit) {
    if (newUnit == null) return;
    setState(() {
      _selectedUnit = newUnit;
      widget.onUnitChanged(_selectedUnit);
    });
  }

  void _onWeightChanged(String value) {
    final val = double.tryParse(value) ?? 0;
    widget.onWeightChanged(val);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Weight input field
        Expanded(
          child: TextFormField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
            ],
            decoration: InputDecoration(
              labelText: 'Enter weight ($_selectedUnit)',
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            onChanged: _onWeightChanged,
          ),
        ),
        const SizedBox(width: 10),

        // Dropdown for selecting unit
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: _selectedUnit,
            underline: const SizedBox.shrink(),
            items: weightUnits.map((unit) {
              return DropdownMenuItem<String>(value: unit, child: Text(unit));
            }).toList(),
            onChanged: _onUnitChanged,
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
