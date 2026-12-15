import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_icons.dart';

class ClearDataChoice {
  const ClearDataChoice({required this.resetSettings});

  final bool resetSettings;
}

/// Confirmation dialog for clearing local SQLite step records (and optionally
/// resetting settings back to defaults).
class ClearDataDialog extends StatefulWidget {
  const ClearDataDialog({super.key});

  @override
  State<ClearDataDialog> createState() => _ClearDataDialogState();
}

class _ClearDataDialogState extends State<ClearDataDialog> {
  bool _alsoResetSettings = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      icon: PhosphorIcon(
        AppIcons.trash,
        size: 28,
        color: theme.colorScheme.error,
      ),
      title: const Text('Clear all step data?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This permanently removes all daily step logs, notes, streaks, and sensor baselines from this device.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _alsoResetSettings,
            onChanged: (v) => setState(() => _alsoResetSettings = v ?? false),
            title: const Text('Also reset goals & preferences'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(
            ClearDataChoice(resetSettings: _alsoResetSettings),
          ),
          child: const Text('Clear All'),
        ),
      ],
    );
  }
}
