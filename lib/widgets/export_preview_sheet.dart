import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

enum ExportFormat { json, csv }

/// Modal sheet previewing JSON or CSV step data with one-tap clipboard copy.
class ExportPreviewSheet extends StatefulWidget {
  const ExportPreviewSheet({
    super.key,
    required this.jsonData,
    required this.csvData,
  });

  final String jsonData;
  final String csvData;

  @override
  State<ExportPreviewSheet> createState() => _ExportPreviewSheetState();
}

class _ExportPreviewSheetState extends State<ExportPreviewSheet> {
  ExportFormat _format = ExportFormat.json;
  bool _copied = false;

  String get _activeText =>
      _format == ExportFormat.json ? widget.jsonData : widget.csvData;

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _activeText));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const PhosphorIcon(AppIcons.exportData, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Export step data',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<ExportFormat>(
              segments: const [
                ButtonSegment(value: ExportFormat.json, label: Text('JSON')),
                ButtonSegment(value: ExportFormat.csv, label: Text('CSV')),
              ],
              selected: {_format},
              onSelectionChanged: (sel) {
                setState(() {
                  _format = sel.first;
                  _copied = false;
                });
              },
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _activeText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _copyToClipboard,
              icon: AnimatedSwitcher(
                duration: MotionConfig.duration(context, MotionConfig.micro),
                child: PhosphorIcon(
                  _copied ? AppIcons.checkCircle : AppIcons.exportData,
                  key: ValueKey(_copied),
                  size: 18,
                ),
              ),
              label: Text(
                _copied ? 'Copied to clipboard' : 'Copy ${_format.name.toUpperCase()}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
