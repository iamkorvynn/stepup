import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Normalized runtime permission state across sensors and notifications.
enum AppPermissionStatus {
  unknown,
  granted,
  denied,
  permanentlyDenied,
  unavailable;

  bool get isGranted => this == AppPermissionStatus.granted;
  bool get needsSettings => this == AppPermissionStatus.permanentlyDenied;
}

/// Runtime permission abstraction for activity recognition & notifications.
abstract class PermissionService {
  Future<AppPermissionStatus> checkActivityRecognition();

  Future<AppPermissionStatus> requestActivityRecognition();

  Future<AppPermissionStatus> checkNotifications();

  Future<AppPermissionStatus> requestNotifications();

  Future<bool> openSystemAppSettings();
}

/// Device implementation backed by `permission_handler` 12.x.
class DevicePermissionService implements PermissionService {
  const DevicePermissionService();

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  ph.Permission get _activityPermission =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? ph.Permission.sensors
          : ph.Permission.activityRecognition;

  @override
  Future<AppPermissionStatus> checkActivityRecognition() async {
    if (!_isMobile) return AppPermissionStatus.unavailable;
    try {
      final status = await _activityPermission.status;
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.unavailable;
    }
  }

  @override
  Future<AppPermissionStatus> requestActivityRecognition() async {
    if (!_isMobile) return AppPermissionStatus.unavailable;
    try {
      final status = await _activityPermission.request();
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.unavailable;
    }
  }

  @override
  Future<AppPermissionStatus> checkNotifications() async {
    if (!_isMobile) return AppPermissionStatus.unavailable;
    try {
      final status = await ph.Permission.notification.status;
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.unavailable;
    }
  }

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    if (!_isMobile) return AppPermissionStatus.unavailable;
    try {
      final status = await ph.Permission.notification.request();
      return _mapStatus(status);
    } catch (_) {
      return AppPermissionStatus.unavailable;
    }
  }

  @override
  Future<bool> openSystemAppSettings() async {
    if (!_isMobile) return false;
    try {
      return await ph.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  static AppPermissionStatus _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return AppPermissionStatus.permanentlyDenied;
    }
    return AppPermissionStatus.denied;
  }
}
