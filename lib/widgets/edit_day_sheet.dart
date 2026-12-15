import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/theme/app_icons.dart';

class EditDayResult {
  const EditDayResult({
    required this.targetTotalSteps,
    this.note,
    this.clearManual = false,
  });

  final int targetTotalSteps;
  final String? note;
  final bool clearManual;
}

/// Modal sheet for inspecting and editing any day's combined step total.
class EditDaySheet extends StatefulWidget {
  const EditDaySheet({
    super.key,
    required this.record,
  });

  final DailyStepRecord record;

  @override
  State<EditDaySheet> createState() => _EditDaySheetState();
}

class _EditDaySheetState extends State<EditDaySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _totalController;
  late final TextEditingController _noteController;

  static final DateFormat _dateFormat = DateFormat('EEEE, MMM d, y');
  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  @override
  void initState() {
    super.initState();
    _totalController = TextEditingController(
      text: widget.record.totalSteps.toString(),
    );
    _noteController = TextEditingController(text: widget.record.note ?? '');
  }

  @override
  void dispose() {
    _totalController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = int.parse(_totalController.text.trim());
    Navigator.of(context).pop(
      EditDayResult(
        targetTotalSteps: parsed,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateKey.parse(widget.record.dateKey);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit day steps',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  _dateFormat.format(date),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _BreakdownChip(
                        label: 'Sensor',
                        value: _numberFormat.format(
                          widget.record.safeSensorSteps,
                        ),
                      ),
                      _BreakdownChip(
                        label: 'Manual adj.',
                        value: widget.record.manualSteps >= 0
                            ? '+${_numberFormat.format(widget.record.manualSteps)}'
                            : _numberFormat.format(widget.record.manualSteps),
                      ),
                      _BreakdownChip(
                        label: 'Goal',
                        value: _numberFormat.format(widget.record.goalSteps),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _totalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Total steps for this day',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: PhosphorIcon(AppIcons.steps, size: 20),
                    ),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return 'Enter a step count';
                    final parsed = int.tryParse(text);
                    if (parsed == null) return 'Enter a valid whole number';
                    if (parsed > 250000) return 'Maximum 250,000 steps';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: PhosphorIcon(AppIcons.note, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (widget.record.manualSteps != 0) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop(
                              EditDayResult(
                                targetTotalSteps:
                                    widget.record.safeSensorSteps,
                                clearManual: true,
                              ),
                            );
                          },
                          icon: const PhosphorIcon(AppIcons.refresh, size: 16),
                          label: const Text('Clear Manual'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon:
                            const PhosphorIcon(AppIcons.checkCircle, size: 18),
                        label: const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BreakdownChip extends StatelessWidget {
  const _BreakdownChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
