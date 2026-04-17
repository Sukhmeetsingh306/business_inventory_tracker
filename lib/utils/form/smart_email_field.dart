// lib/widgets/smart_email_field.dart
import 'package:flutter/material.dart';
import 'textForm_form.dart';

class SmartEmailField extends StatefulWidget {
  final TextEditingController controller;
  final List<String> domains;
  final String defaultDomain;
  final String? hintText;
  final bool? selectedCustomerId;

  const SmartEmailField({
    super.key,
    required this.controller,
    required this.domains,
    this.defaultDomain = 'gmail.com',
    this.hintText,
    this.selectedCustomerId,
  });

  @override
  State<SmartEmailField> createState() => _SmartEmailFieldState();
}

class _SmartEmailFieldState extends State<SmartEmailField> {
  String? selectedDomain;

  @override
  void initState() {
    super.initState();

    final text = widget.controller.text.trim();

    if (text.isEmpty) {
      selectedDomain = widget.defaultDomain;
    } else if (text.contains('@')) {
      final domain = text.split('@').last.toLowerCase();
      if (widget.domains.contains(domain)) {
        selectedDomain = domain;
      } else {
        selectedDomain = null;
      }
    } else {
      selectedDomain = widget.defaultDomain;
    }
  }

  @override
  void didUpdateWidget(covariant SmartEmailField oldWidget) {
    super.didUpdateWidget(oldWidget);

    final text = widget.controller.text.trim();

    if (text.isEmpty) {
      selectedDomain = widget.defaultDomain;
    } else if (text.contains('@')) {
      final domain = text.split('@').last.toLowerCase();

      if (widget.domains.contains(domain)) {
        selectedDomain = domain;
      } else {
        selectedDomain = null; // custom domain
      }
    } else {
      selectedDomain = widget.defaultDomain;
    }
  }

  void _syncDomainFromTypedEmail(String value) {
    if (!value.contains('@')) {
      setState(() => selectedDomain = widget.defaultDomain);
      return;
    }

    final typedDomain = value.split('@').last.toLowerCase();

    if (widget.domains.contains(typedDomain)) {
      if (selectedDomain != typedDomain) {
        setState(() => selectedDomain = typedDomain);
      }
    } else {
      if (selectedDomain != null) {
        setState(() => selectedDomain = null);
      }
    }
  }

  void _applyDefaultDomainWhileTyping(String value) {
    if (value.contains('@')) {
      _syncDomainFromTypedEmail(value);
      return;
    }

    final local = value.trim();
    final updated = '$local@${selectedDomain ?? widget.defaultDomain}';

    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: local.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return textFormField(
      widget.controller,
      prefixIcon: const Icon(Icons.email_rounded),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      hintText: widget.hintText ?? 'username@gmail.com',
      (value) {
        if (value == null || value.trim().isEmpty) return null;
        if (!RegExp(
          r"^[a-zA-Z0-9+_.-]+@[a-zA-Z0-9.-]+$",
        ).hasMatch(value.trim())) {
          return 'Please enter a valid mail';
        }
        return null;
      },
      onChanged: (value) {
        _applyDefaultDomainWhileTyping(value);
      },
      suffixIcon: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedDomain,
          hint: const Text('@domain'),
          onChanged: (String? newValue) {
            setState(() {
              if (newValue == 'clear') {
                widget.controller.clear();
                selectedDomain = widget.defaultDomain;
              } else {
                selectedDomain = newValue;
                _applyDefaultDomainWhileTyping(
                  widget.controller.text.split('@').first,
                );
              }
            });
          },
          items: [
            ...widget.domains.map(
              (d) => DropdownMenuItem<String>(value: d, child: Text('@$d')),
            ),
            const DropdownMenuItem<String>(
              value: 'clear',
              child: Text('Clear', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
      enabled: widget.selectedCustomerId != null,
    );
  }
}
