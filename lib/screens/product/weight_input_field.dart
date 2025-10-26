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
  final TextEditingController _kgController = TextEditingController();
  final TextEditingController _gController = TextEditingController();
  final TextEditingController _mgController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Default all fields to 0
    _kgController.text = '0';
    _gController.text = '0';
    _mgController.text = '0';
  }

  @override
  void dispose() {
    _kgController.dispose();
    _gController.dispose();
    _mgController.dispose();
    super.dispose();
  }

  // Calculate total weight in kilograms
  void _updateWeight() {
    double kg = double.tryParse(_kgController.text) ?? 0.0;
    double g = double.tryParse(_gController.text) ?? 0.0;
    double mg = double.tryParse(_mgController.text) ?? 0.0;

    // Convert to total kg (1 kg = 1000 g = 1,000,000 mg)
    double totalWeightInKg = kg + (g / 1000) + (mg / 1000000);

    widget.onWeightChanged(totalWeightInKg);
    widget.onUnitChanged('kg'); // Always report in kg for consistency
  }

  // Reset to 0 if user clears the field
  void _handleFocusLost(TextEditingController controller) {
    if (controller.text.isEmpty) {
      controller.text = '0';
      _updateWeight();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        textFieldHighLight("Weight"),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  textFieldHighLight("kg"),
                  Focus(
                    onFocusChange: (hasFocus) {
                      if (!hasFocus) _handleFocusLost(_kgController);
                    },
                    child: textFormField(
                      _kgController,
                      hintText: '0',
                      prefixIcon: const Icon(Icons.scale, size: 22),
                      (value) => null,
                      onChanged: (value) => _updateWeight(),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  textFieldHighLight("g"),
                  Focus(
                    onFocusChange: (hasFocus) {
                      if (!hasFocus) _handleFocusLost(_gController);
                    },
                    child: textFormField(
                      _gController,
                      hintText: '0',
                      prefixIcon: const Icon(Icons.balance, size: 22),
                      (value) => null,
                      onChanged: (value) => _updateWeight(),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  textFieldHighLight("mg"),
                  Focus(
                    onFocusChange: (hasFocus) {
                      if (!hasFocus) _handleFocusLost(_mgController);
                    },
                    child: textFormField(
                      _mgController,
                      hintText: '0',
                      prefixIcon: const Icon(
                        Icons.monitor_weight_outlined,
                        size: 22,
                      ),
                      (value) => null,
                      onChanged: (value) => _updateWeight(),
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
        const SizedBox(height: 10),
        Center(
          child: Text(
            "Total Weight: ${_formatTotalWeight()}",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  // Display readable total based on value (e.g., "10.005 kg")
  String _formatTotalWeight() {
    double kg = double.tryParse(_kgController.text) ?? 0.0;
    double g = double.tryParse(_gController.text) ?? 0.0;
    double mg = double.tryParse(_mgController.text) ?? 0.0;

    double totalKg = kg + (g / 1000) + (mg / 1000000);
    return "${totalKg.toStringAsFixed(6)} kg";
  }
}
