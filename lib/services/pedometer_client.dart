import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';

/// Live hardware pedometer stream abstraction for testability and platform
/// fallback.
abstract class PedometerClient {
  bool get isSupported;

  Stream<int> get stepCountStream;

  Stream<String> get pedestrianStatusStream;
}

/// Device implementation backed by `package:pedometer/pedometer.dart`.
class DevicePedometerClient implements PedometerClient {
  const DevicePedometerClient();

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<int> get stepCountStream {
    if (!isSupported) {
      return const Stream<int>.empty();
    }
    return Pedometer.stepCountStream.map((event) => event.steps);
  }

  @override
  Stream<String> get pedestrianStatusStream {
    if (!isSupported) {
      return const Stream<String>.empty();
    }
    return Pedometer.pedestrianStatusStream.map((event) => event.status);
  }
}
