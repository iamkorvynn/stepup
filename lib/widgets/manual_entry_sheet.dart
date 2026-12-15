import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

enum ManualEntryMode { add, setTotal }

class ManualEntryResult {
  const ManualEntryResult({
    required this.mode,
    required this.dateKey,
    required this.steps,
    this.note,
  });

  final ManualEntryMode mode;
  final String dateKey;
  final int steps;
  final String? note;
}

/// Modal sheet for adding manual steps or setting a day's exact total.
///
/// Uses a bounded [Column] inside [SingleChildScrollView] for the [Form]
/// (never a [ListView]) so form validation and scrolling work safely.
class ManualEntrySheet extends StatefulWidget {
  const ManualEntrySheet({
    super.key,
    required this.todayKey,
    required this.currentDaySteps,
    this.stepsLookup,
    this.initialDateKey,
    this.initialMode = ManualEntryMode.add,
    this.allowDateSwitch = true,
  });

  final String todayKey;
  final int currentDaySteps;
  final int Function(String dateKey)? stepsLookup;
  final String? initialDateKey;
  final ManualEntryMode initialMode;
  final bool allowDateSwitch;

  @override
  State<ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends State<ManualEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _stepsController;
  late final TextEditingController _noteController;
  late ManualEntryMode _mode;
  late String _selectedDateKey;

  static const List<int> _quickChips = [500, 1000, 2500, 5000];
  static final DateFormat _dateFormat = DateFormat('EEE, MMM d');

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _selectedDateKey = widget.initialDateKey ?? widget.todayKey;
    _stepsController = TextEditingController(
      text: _mode == ManualEntryMode.setTotal
          ? widget.currentDaySteps.toString()
          : '',
    );
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _stepsController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateKey.parse(widget.todayKey);
    final initial = DateKey.parse(_selectedDateKey);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: DateTime(today.year - 2, 1, 1),
      lastDate: today,
    );
    if (picked != null && mounted) {
      final nextKey = DateKey.fromDateTime(picked);
      setState(() {
        _selectedDateKey = nextKey;
        if (_mode == ManualEntryMode.setTotal) {
          final existing = widget.stepsLookup?.call(nextKey) ??
              (nextKey == widget.todayKey ? widget.currentDaySteps : 0);
          _stepsController.text = existing.toString();
        }
      });
    }
  }

  void _applyQuickChip(int amount) {
    HapticFeedback.selectionClick();
    if (_mode == ManualEntryMode.add) {
      final current = int.tryParse(_stepsController.text.trim()) ?? 0;
      _stepsController.text = (current + amount).toString();
    } else {
      _stepsController.text = amount.toString();
    }
    _stepsController.selection = TextSelection.fromPosition(
      TextPosition(offset: _stepsController.text.length),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = int.parse(_stepsController.text.trim());
    final noteText = _noteController.text.trim();
    Navigator.of(context).pop(
      ManualEntryResult(
        mode: _mode,
        dateKey: _selectedDateKey,
        steps: parsed,
        note: noteText.isEmpty ? null : noteText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isToday = _selectedDateKey == widget.todayKey;
    final dateLabel = isToday
        ? 'Today (${_dateFormat.format(DateKey.parse(_selectedDateKey))})'
        : _dateFormat.format(DateKey.parse(_selectedDateKey));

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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Log steps manually',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    if (widget.allowDateSwitch)
                      ActionChip(
                        avatar: const Icon(AppIcons.calendar, size: 16),
                        label: Text(dateLabel),
                        onPressed: _pickDate,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<ManualEntryMode>(
                  segments: const [
                    ButtonSegment(
                      value: ManualEntryMode.add,
                      label: Text('Add Steps'),
                      icon: Icon(AppIcons.add, size: 16),
                    ),
                    ButtonSegment(
                      value: ManualEntryMode.setTotal,
                      label: Text('Set Day Total'),
                      icon: Icon(AppIcons.edit, size: 16),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _mode = selection.first;
                      if (_mode == ManualEntryMode.setTotal &&
                          _stepsController.text.trim().isEmpty &&
                          isToday) {
                        _stepsController.text =
                            widget.currentDaySteps.toString();
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: MotionConfig.duration(context, MotionConfig.fast),
                  child: Text(
                    key: ValueKey(_mode),
                    _mode == ManualEntryMode.add
                        ? 'Adds to existing steps without replacing your device sensor count.'
                        : 'Sets the combined total for this day while keeping sensor readings separate.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickChips
                      .map(
                        (amount) => ActionChip(
                          label: Text(
                            _mode == ManualEntryMode.add
                                ? '+${NumberFormat('#,##0').format(amount)}'
                                : NumberFormat('#,##0').format(amount),
                          ),
                          onPressed: () => _applyQuickChip(amount),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _stepsController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _mode == ManualEntryMode.add
                        ? 'Steps to add'
                        : 'Target total steps',
                    hintText: _mode == ManualEntryMode.add ? 'e.g. 2500' : 'e.g. 8500',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(AppIcons.steps, size: 20),
                    ),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) {
                      return 'Enter a step count';
                    }
                    final parsed = int.tryParse(text);
                    if (parsed == null) {
                      return 'Enter a whole number';
                    }
                    if (_mode == ManualEntryMode.add && parsed <= 0) {
                      return 'Enter at least 1 step to add';
                    }
                    if (parsed > 250000) {
                      return 'Maximum 250,000 steps per entry';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Activity note (optional)',
                    hintText: 'e.g. Treadmill run, evening walk',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(AppIcons.note, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(AppIcons.checkCircle, size: 18),
                  label: Text(
                    _mode == ManualEntryMode.add
                        ? 'Save Added Steps'
                        : 'Update Day Total',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
