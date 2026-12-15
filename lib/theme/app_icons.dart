import 'package:material_ui/material_ui.dart';

/// Unified Material Rounded icon vocabulary used across StepUp.
///
/// `phosphor_flutter` 2.1.0 extends `IconData`, which fails to compile on
/// Dart 3.14 (`IconData` is `final` and marked `@RecordUse`), so StepUp uses
/// Material Rounded icons consistently across every screen and component.
class AppIcons {
  const AppIcons._();

  // Navigation
  static const IconData today = Icons.directions_walk_rounded;
  static const IconData todayActive = Icons.directions_walk_rounded;
  static const IconData history = Icons.bar_chart_rounded;
  static const IconData historyActive = Icons.bar_chart_rounded;
  static const IconData settings = Icons.settings_rounded;
  static const IconData settingsActive = Icons.settings_rounded;

  // Metrics & progress
  static const IconData steps = Icons.directions_run_rounded;
  static const IconData distance = Icons.route_rounded;
  static const IconData calories = Icons.local_fire_department_rounded;
  static const IconData target = Icons.track_changes_rounded;
  static const IconData trophy = Icons.emoji_events_rounded;
  static const IconData streak = Icons.local_fire_department_rounded;
  static const IconData streakOutline = Icons.whatshot_rounded;
  static const IconData checkCircle = Icons.check_circle_rounded;
  static const IconData walking = Icons.directions_walk_rounded;

  // Actions & inputs
  static const IconData add = Icons.add_rounded;
  static const IconData edit = Icons.edit_rounded;
  static const IconData refresh = Icons.refresh_rounded;
  static const IconData chevronLeft = Icons.chevron_left_rounded;
  static const IconData chevronRight = Icons.chevron_right_rounded;
  static const IconData close = Icons.close_rounded;
  static const IconData note = Icons.sticky_note_2_rounded;

  // Settings & system
  static const IconData ruler = Icons.straighten_rounded;
  static const IconData weight = Icons.monitor_weight_rounded;
  static const IconData sliders = Icons.tune_rounded;
  static const IconData bell = Icons.notifications_none_rounded;
  static const IconData bellActive = Icons.notifications_active_rounded;
  static const IconData clock = Icons.schedule_rounded;
  static const IconData sun = Icons.light_mode_rounded;
  static const IconData moon = Icons.dark_mode_rounded;
  static const IconData moonStars = Icons.bedtime_rounded;
  static const IconData shieldCheck = Icons.verified_user_rounded;
  static const IconData warning = Icons.warning_amber_rounded;
  static const IconData exportData = Icons.download_rounded;
  static const IconData trash = Icons.delete_outline_rounded;
  static const IconData calendar = Icons.calendar_today_rounded;
}
