/// Progress milestone helper translating today's completion ratio into a
/// concise motivational label and pace hint.
class StepMilestone {
  const StepMilestone({
    required this.title,
    required this.subtitle,
    required this.isGoalReached,
  });

  final String title;
  final String subtitle;
  final bool isGoalReached;

  static StepMilestone evaluate({
    required int steps,
    required int goalSteps,
  }) {
    if (goalSteps <= 0 || steps <= 0) {
      return const StepMilestone(
        title: 'Fresh start',
        subtitle: 'Walk with your phone or log steps manually to begin.',
        isGoalReached: false,
      );
    }

    final ratio = steps / goalSteps;
    if (ratio >= 1.5) {
      return StepMilestone(
        title: 'Unstoppable stride',
        subtitle: '${steps - goalSteps} steps beyond your daily target.',
        isGoalReached: true,
      );
    }
    if (ratio >= 1.0) {
      final extra = steps - goalSteps;
      return StepMilestone(
        title: 'Daily goal reached',
        subtitle: extra == 0
            ? 'Target hit right on the mark.'
            : '+$extra bonus steps above your goal.',
        isGoalReached: true,
      );
    }
    if (ratio >= 0.75) {
      return StepMilestone(
        title: 'Final push',
        subtitle: 'Just ${goalSteps - steps} steps left to close the ring.',
        isGoalReached: false,
      );
    }
    if (ratio >= 0.5) {
      return StepMilestone(
        title: 'Past halfway',
        subtitle: 'Strong pace — ${goalSteps - steps} steps remaining.',
        isGoalReached: false,
      );
    }
    return StepMilestone(
      title: 'Building momentum',
      subtitle: '${goalSteps - steps} steps to reach today\'s goal.',
      isGoalReached: false,
    );
  }
}
