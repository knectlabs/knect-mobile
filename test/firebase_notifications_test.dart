import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/network/api_client.dart';
import 'package:knect_mobile/core/notifications/firebase_notifications.dart';
import 'package:knect_mobile/core/storage/device_identity.dart';

class _Messaging implements FirebaseMessaging {
  bool failPermission = false;

  @override
  Future<NotificationSettings> requestPermission({
    bool alert = true,
    bool announcement = false,
    bool badge = true,
    bool carPlay = false,
    bool criticalAlert = false,
    bool provisional = false,
    bool sound = true,
    bool providesAppNotificationSettings = false,
  }) async {
    if (failPermission) throw StateError('Firebase unavailable');
    return const NotificationSettings(
      alert: AppleNotificationSetting.disabled,
      announcement: AppleNotificationSetting.disabled,
      authorizationStatus: AuthorizationStatus.denied,
      badge: AppleNotificationSetting.disabled,
      carPlay: AppleNotificationSetting.disabled,
      lockScreen: AppleNotificationSetting.disabled,
      notificationCenter: AppleNotificationSetting.disabled,
      showPreviews: AppleShowPreviewSetting.never,
      timeSensitive: AppleNotificationSetting.disabled,
      criticalAlert: AppleNotificationSetting.disabled,
      sound: AppleNotificationSetting.disabled,
      providesAppNotificationSettings: AppleNotificationSetting.disabled,
    );
  }

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<String?> getToken(
          {String? vapidKey, String? serviceWorkerScriptPath}) async =>
      null;

  @override
  Future<RemoteMessage?> getInitialMessage() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Device implements DeviceIdentity {
  @override
  Future<DeviceInfo> current() async =>
      const DeviceInfo(identifier: 'test-device', platform: 'ANDROID');
}

void main() {
  for (final failPermission in [false, true]) {
    test(
        'foreground refresh survives permission ${failPermission ? 'error' : 'denial'}',
        () async {
      final messages = StreamController<RemoteMessage>.broadcast();
      final messaging = _Messaging()..failPermission = failPermission;
      final service = FirebaseNotifications(
        api: _Api(),
        deviceIdentity: _Device(),
        messaging: messaging,
        foregroundMessages: messages.stream,
        openedMessages: const Stream.empty(),
      );
      var received = 0;
      service.setHandlers(onForeground: (_) => received++, onOpened: (_) {});
      await service.start();
      await service.start();
      messages.add(const RemoteMessage(messageId: 'first'));
      await Future<void>.delayed(Duration.zero);
      expect(received, 1);
      await service.dispose();
      messages.add(const RemoteMessage(messageId: 'after-dispose'));
      await Future<void>.delayed(Duration.zero);
      expect(received, 1);
      await service.start();
      messages.add(const RemoteMessage(messageId: 'restart'));
      await Future<void>.delayed(Duration.zero);
      expect(received, 2);
      await service.dispose();
      await messages.close();
    });
  }
}
