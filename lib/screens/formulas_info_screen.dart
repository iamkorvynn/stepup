import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/widgets/staggered_entrance.dart';

/// Reference screen explaining StepUp's offline formulas, sensor + manual
/// combination rule, and local-only data guarantees.
class FormulasInfoScreen extends StatelessWidget {
  const FormulasInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('How StepUp Calculates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          StaggeredEntrance(
            index: 0,
            child: _InfoSection(
              icon: AppIcons.steps,
              title: 'Sensor + Manual Combination',
              body:
                  'Hardware pedometer readings are stored separately from manual adjustments. '
                  'When you add steps (+500, +1,000, etc.), they add on top of sensor steps. '
                  'When you set an exact day total, StepUp adjusts the manual offset without overwriting sensor counts.',
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 1,
            child: _InfoSection(
              icon: AppIcons.distance,
              title: 'Distance Estimate',
              body:
                  'Distance equals total steps multiplied by your configured stride length '
                  '(default 76.2 cm / 30.0 in), converted to kilometers or miles.',
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 2,
            child: _InfoSection(
              icon: AppIcons.calories,
              title: 'Calories Estimate',
              body:
                  'Estimated walking burn uses distance_km × weight_kg × 0.57 kcal/kg/km. '
                  'Update your stride length and weight in Settings for closer estimates.',
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 3,
            child: _InfoSection(
              icon: AppIcons.streak,
              title: 'Streak Grace Rule',
              body:
                  'Your current streak counts consecutive days where total steps met or exceeded that day\'s goal. '
                  'While today is still in progress, yesterday\'s active streak stays intact until midnight.',
              color: theme.colorScheme.tertiary,
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 4,
            child: _InfoSection(
              icon: AppIcons.shieldCheck,
              title: '100% Local & Private',
              body:
                  'StepUp stores all records, sensor baselines, and preferences locally on your device via SQLite and SharedPreferences. '
                  'There are no accounts, no cloud sync, and no tracking.',
              color: theme.colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Text(body, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
