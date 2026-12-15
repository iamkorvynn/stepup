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
}
