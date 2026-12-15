import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/step_math.dart';

/// Validated numeric input dialog using a safe bounded [Column] inside
/// [SingleChildScrollView] for the [Form].
class NumberSettingDialog extends StatefulWidget {
  const NumberSettingDialog({
    super.key,
    required this.title,
    required this.label,
    required this.initialValue,
    required this.min,
    required this.max,
    required this.allowDecimal,
    this.unitSuffix,
    this.helperText,
    this.showHeightEstimator = false,
  });

  final String title;
  final String label;
  final double initialValue;
  final double min;
  final double max;
  final bool allowDecimal;
  final String? unitSuffix;
  final String? helperText;
  final bool showHeightEstimator;

  @override
  State<NumberSettingDialog> createState() => _NumberSettingDialogState();
}

class _NumberSettingDialogState extends State<NumberSettingDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  final TextEditingController _heightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.allowDecimal
          ? widget.initialValue.toStringAsFixed(1)
          : widget.initialValue.round().toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _estimateFromHeight() {
    final cm = double.tryParse(_heightController.text.trim());
    if (cm == null || cm < 90 || cm > 240) return;
    final meters = StepMath.estimateStrideMetersFromHeightCm(cm);
    final display = widget.unitSuffix == 'in'
        ? (meters * 100.0) / 2.54
        : meters * 100.0;
    _controller.text = display.toStringAsFixed(1);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(double.parse(_controller.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.helperText != null) ...[
                Text(widget.helperText!, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: widget.allowDecimal,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    widget.allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: widget.label,
                  suffixText: widget.unitSuffix,
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return 'Enter a value';
                  final parsed = double.tryParse(text);
                  if (parsed == null) return 'Enter a valid number';
                  if (parsed < widget.min || parsed > widget.max) {
                    final minStr = widget.allowDecimal
                        ? widget.min.toStringAsFixed(1)
                        : widget.min.round().toString();
                    final maxStr = widget.allowDecimal
                        ? widget.max.toStringAsFixed(1)
                        : widget.max.round().toString();
                    return 'Enter between $minStr and $maxStr';
                  }
                  return null;
                },
              ),
              if (widget.showHeightEstimator) ...[
                const SizedBox(height: 14),
                Text(
                  'Quick estimate from height (cm)',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _heightController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          hintText: 'e.g. 175',
                          suffixText: 'cm',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _estimateFromHeight,
                      child: const Text('Estimate'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
