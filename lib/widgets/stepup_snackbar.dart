import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_icons.dart';

/// Displays a floating Material 3 snackbar with a Phosphor icon.
void showStepUpSnackBar(
  BuildContext context, {
  required String message,
  IconData icon = AppIcons.checkCircle,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            PhosphorIcon(
              icon,
              size: 18,
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
}
