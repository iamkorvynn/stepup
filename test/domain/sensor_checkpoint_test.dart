import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';

void main() {
  group('SensorCheckpoint calculations & clamping', () {
    test('returns 0 when raw boot or baseline is missing and accumulated is 0', () {
      const cp = SensorCheckpoint(activeDateKey: '2026-12-15');
      expect(cp.currentDaySensorSteps, 0);
    });

    test('clamps negative accumulatedBeforeReset to 0 when raw/baseline missing', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        accumulatedBeforeReset: -25,
      );
      expect(cp.currentDaySensorSteps, 0);
    });

    test('adds accumulatedBeforeReset to positive raw delta', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 1200,
        dayBaselineRawSteps: 500,
        accumulatedBeforeReset: 2300,
      );
      expect(cp.currentDaySensorSteps, 3000);
    });

    test('treats negative raw delta safely without subtracting accumulated steps', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 100,
        dayBaselineRawSteps: 500,
        accumulatedBeforeReset: 800,
      );
      expect(cp.currentDaySensorSteps, 800);
    });
  });

  group('SensorCheckpoint copyWith, serialization & equality', () {
    test('copyWith updates fields and clears nullable raw/baseline flags', () {
      const base = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 1000,
        dayBaselineRawSteps: 200,
        accumulatedBeforeReset: 300,
        updatedAtMillis: 10,
      );
      final updated = base.copyWith(
        activeDateKey: '2026-12-16',
        clearLastRaw: true,
        clearBaseline: true,
        accumulatedBeforeReset: 0,
        updatedAtMillis: 20,
      );
      expect(updated.activeDateKey, '2026-12-16');
      expect(updated.lastRawBootSteps, isNull);
      expect(updated.dayBaselineRawSteps, isNull);
      expect(updated.accumulatedBeforeReset, 0);
      expect(updated.updatedAtMillis, 20);
    });

    test('toMap and fromMap round-trip both populated and null fields', () {
      const full = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 900,
        dayBaselineRawSteps: 100,
        accumulatedBeforeReset: 400,
        updatedAtMillis: 555,
      );
      final restored = SensorCheckpoint.fromMap(full.toMap());
      expect(restored, full);

      final minimal = SensorCheckpoint.fromMap({
        'active_date_key': '2026-12-15',
      });
      expect(minimal.lastRawBootSteps, isNull);
      expect(minimal.dayBaselineRawSteps, isNull);
      expect(minimal.accumulatedBeforeReset, 0);
      expect(minimal.updatedAtMillis, 0);
    });

    test('equality and hashCode reflect field differences', () {
      const a = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 100,
        dayBaselineRawSteps: 50,
      );
      const b = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 100,
        dayBaselineRawSteps: 50,
      );
      const c = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 101,
        dayBaselineRawSteps: 50,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('computes delta accurately when dayBaselineRawSteps is zero', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 2750,
        dayBaselineRawSteps: 0,
        accumulatedBeforeReset: 1250,
      );
      expect(cp.currentDaySensorSteps, 4000);
    });

    test('returns accumulatedBeforeReset when lastRawBootSteps is null but accumulated is positive', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        accumulatedBeforeReset: 650,
      );
      expect(cp.currentDaySensorSteps, 650);
    });

    test('copyWith preserves existing values when no arguments are passed', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 500,
        dayBaselineRawSteps: 100,
        accumulatedBeforeReset: 50,
        updatedAtMillis: 99,
      );
      expect(cp.copyWith(), cp);
    });

    test('equality distinguishes activeDateKey, dayBaselineRawSteps, and accumulatedBeforeReset', () {
      const base = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 500,
        dayBaselineRawSteps: 100,
        accumulatedBeforeReset: 50,
        updatedAtMillis: 99,
      );
      expect(base == base.copyWith(activeDateKey: '2026-12-16'), isFalse);
      expect(base == base.copyWith(dayBaselineRawSteps: 120), isFalse);
      expect(base == base.copyWith(accumulatedBeforeReset: 60), isFalse);
      expect(base == base.copyWith(updatedAtMillis: 100), isFalse);
    });
  });
}
