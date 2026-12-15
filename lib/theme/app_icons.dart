import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Unified Phosphor icon vocabulary used across StepUp.
///
/// Keeping every icon in one place guarantees a single icon family across
/// navigation, metrics, charts, empty states, and settings.
class AppIcons {
  const AppIcons._();

  // Navigation
  static const PhosphorIconData today = PhosphorIconsRegular.footprints;
  static const PhosphorIconData todayActive = PhosphorIconsFill.footprints;
  static const PhosphorIconData history = PhosphorIconsRegular.chartBar;
  static const PhosphorIconData historyActive = PhosphorIconsFill.chartBar;
  static const PhosphorIconData settings = PhosphorIconsRegular.gear;
  static const PhosphorIconData settingsActive = PhosphorIconsFill.gear;

  // Metrics & progress
  static const PhosphorIconData steps = PhosphorIconsBold.sneakerMove;
  static const PhosphorIconData distance = PhosphorIconsRegular.path;
  static const PhosphorIconData calories = PhosphorIconsRegular.fire;
  static const PhosphorIconData target = PhosphorIconsRegular.target;
  static const PhosphorIconData trophy = PhosphorIconsFill.trophy;
  static const PhosphorIconData streak = PhosphorIconsFill.flame;
  static const PhosphorIconData streakOutline = PhosphorIconsRegular.flame;
  static const PhosphorIconData checkCircle = PhosphorIconsFill.checkCircle;
  static const PhosphorIconData walking = PhosphorIconsRegular.personSimpleWalk;

  // Actions & inputs
  static const PhosphorIconData add = PhosphorIconsBold.plus;
  static const PhosphorIconData edit = PhosphorIconsRegular.pencilSimple;
  static const PhosphorIconData refresh = PhosphorIconsRegular.arrowClockwise;
  static const PhosphorIconData chevronLeft = PhosphorIconsBold.caretLeft;
  static const PhosphorIconData chevronRight = PhosphorIconsBold.caretRight;
  static const PhosphorIconData close = PhosphorIconsBold.x;
  static const PhosphorIconData note = PhosphorIconsRegular.notePencil;

  // Settings & system
  static const PhosphorIconData ruler = PhosphorIconsRegular.ruler;
  static const PhosphorIconData weight = PhosphorIconsRegular.scales;
  static const PhosphorIconData sliders = PhosphorIconsRegular.slidersHorizontal;
  static const PhosphorIconData bell = PhosphorIconsRegular.bell;
  static const PhosphorIconData bellActive = PhosphorIconsFill.bellRinging;
  static const PhosphorIconData clock = PhosphorIconsRegular.clock;
  static const PhosphorIconData sun = PhosphorIconsRegular.sun;
  static const PhosphorIconData moon = PhosphorIconsRegular.moon;
  static const PhosphorIconData moonStars = PhosphorIconsRegular.moonStars;
  static const PhosphorIconData shieldCheck = PhosphorIconsRegular.shieldCheck;
  static const PhosphorIconData warning = PhosphorIconsRegular.warningCircle;
  static const PhosphorIconData exportData = PhosphorIconsRegular.downloadSimple;
  static const PhosphorIconData trash = PhosphorIconsRegular.trash;
  static const PhosphorIconData calendar = PhosphorIconsRegular.calendarDots;
}
