import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Neutralizes the platform channels `GlobalPlaybackController` touches on construction.
/// Without it, the null reply to `getVolume` throws in an unawaited future.
void stubVolumeControllerChannel({double volume = 0.5}) {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  messenger.setMockMethodCallHandler(
    const MethodChannel('com.kurenai7968.volume_controller.method'),
    (call) async => switch (call.method) {
      'getVolume' => volume,
      _ => null,
    },
  );

  messenger.setMockStreamHandler(
    const EventChannel(
      'com.kurenai7968.volume_controller.volume_listener_event',
    ),
    MockStreamHandler.inline(onListen: (_, _) {}),
  );
}
