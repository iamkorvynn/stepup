import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/step_milestone.dart';

void main() {
  group('StepMilestone.evaluate zero & low progress', () {
    test('returns Fresh start when steps is 0', () {
      final m = StepMilestone.evaluate(steps: 0, goalSteps: 10000);
      expect(m.title, 'Fresh start');
      expect(m.isGoalReached, isFalse);
    });

    test('returns Fresh start when steps is negative', () {
      final m = StepMilestone.evaluate(steps: -50, goalSteps: 10000);
      expect(m.title, 'Fresh start');
      expect(m.isGoalReached, isFalse);
    });

    test('returns Fresh start when goalSteps is zero or negative', () {
      expect(
        StepMilestone.evaluate(steps: 5000, goalSteps: 0).title,
        'Fresh start',
      );
      expect(
        StepMilestone.evaluate(steps: 5000, goalSteps: -100).title,
        'Fresh start',
      );
    });

    test('returns Building momentum below 50% of goal', () {
      final m = StepMilestone.evaluate(steps: 4999, goalSteps: 10000);
      expect(m.title, 'Building momentum');
      expect(m.subtitle, contains('5001 steps'));
      expect(m.isGoalReached, isFalse);
    });

    test('returns Building momentum for minimal 1 step progress', () {
      final m = StepMilestone.evaluate(steps: 1, goalSteps: 10000);
      expect(m.title, 'Building momentum');
      expect(m.subtitle, contains('9999 steps'));
      expect(m.isGoalReached, isFalse);
    });
  });

  group('StepMilestone.evaluate mid, goal & surplus progress', () {
    test('returns Past halfway at exact 50% boundary', () {
      final m = StepMilestone.evaluate(steps: 5000, goalSteps: 10000);
      expect(m.title, 'Past halfway');
      expect(m.subtitle, contains('5000 steps remaining'));
      expect(m.isGoalReached, isFalse);
    });

    test('returns Final push at 75% boundary and just below 100%', () {
      final at75 = StepMilestone.evaluate(steps: 7500, goalSteps: 10000);
      expect(at75.title, 'Final push');
      expect(at75.subtitle, contains('2500 steps left'));
      expect(at75.isGoalReached, isFalse);

      final nearGoal = StepMilestone.evaluate(steps: 9999, goalSteps: 10000);
      expect(nearGoal.title, 'Final push');
      expect(nearGoal.subtitle, contains('1 steps left'));
      expect(nearGoal.isGoalReached, isFalse);
    });

    test('returns Daily goal reached at exact 100% match', () {
      final m = StepMilestone.evaluate(steps: 10000, goalSteps: 10000);
      expect(m.title, 'Daily goal reached');
      expect(m.subtitle, 'Target hit right on the mark.');
      expect(m.isGoalReached, isTrue);
    });

    test('returns Daily goal reached with bonus steps between 100% and 149%', () {
      final m = StepMilestone.evaluate(steps: 12400, goalSteps: 10000);
      expect(m.title, 'Daily goal reached');
      expect(m.subtitle, '+2400 bonus steps above your goal.');
      expect(m.isGoalReached, isTrue);
    });

    test('returns Unstoppable stride at 150% and above', () {
      final at150 = StepMilestone.evaluate(steps: 15000, goalSteps: 10000);
      expect(at150.title, 'Unstoppable stride');
      expect(at150.subtitle, '5000 steps beyond your daily target.');
      expect(at150.isGoalReached, isTrue);

      final above = StepMilestone.evaluate(steps: 22000, goalSteps: 10000);
      expect(above.title, 'Unstoppable stride');
      expect(above.subtitle, '12000 steps beyond your daily target.');
      expect(above.isGoalReached, isTrue);
    });

    test('transitions from Building momentum to Past halfway at 50% for non-10k goals', () {
      final below50 = StepMilestone.evaluate(steps: 2999, goalSteps: 6000);
      expect(below50.title, 'Building momentum');
      expect(below50.isGoalReached, isFalse);

      final at50 = StepMilestone.evaluate(steps: 3000, goalSteps: 6000);
      expect(at50.title, 'Past halfway');
      expect(at50.isGoalReached, isFalse);
    });

    test('transitions from Past halfway to Final push at 75% for custom goals', () {
      final below75 = StepMilestone.evaluate(steps: 5999, goalSteps: 8000);
      expect(below75.title, 'Past halfway');
      final at75 = StepMilestone.evaluate(steps: 6000, goalSteps: 8000);
      expect(at75.title, 'Final push');
    });

    test('treats 149.9% as Daily goal reached and 150.0% as Unstoppable stride', () {
      final justUnder = StepMilestone.evaluate(steps: 14999, goalSteps: 10000);
      expect(justUnder.title, 'Daily goal reached');
      expect(justUnder.subtitle, '+4999 bonus steps above your goal.');

      final exact150 = StepMilestone.evaluate(steps: 15000, goalSteps: 10000);
      expect(exact150.title, 'Unstoppable stride');
    });

    test('handles minimal 1-step goal cleanly across tiers', () {
      expect(StepMilestone.evaluate(steps: 1, goalSteps: 1).title, 'Daily goal reached');
      expect(StepMilestone.evaluate(steps: 2, goalSteps: 1).title, 'Unstoppable stride');
    });
  });
}
