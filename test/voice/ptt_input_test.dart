import 'package:flutter_test/flutter_test.dart';
import 'package:dido_live/voice/ptt_input.dart';
import 'package:dido_live/voice/voice_manager.dart';

void main() {
  group('PttInputRouter', () {
    late List<bool> microphoneChanges;
    late VoiceManager manager;
    late PttInputRouter router;

    setUp(() {
      microphoneChanges = <bool>[];
      manager = VoiceManager(setMicrophoneEnabled: microphoneChanges.add);
      manager.setSelectedChannel('channel-1');
      manager.setConnectionState(VoiceConnectionState.connected);
      router = PttInputRouter(manager);
    });

    tearDown(() => manager.dispose());

    test('routes a press and matching release through the shared manager', () {
      expect(router.press(PttInputSource.touch), isNull);
      expect(router.activeSource, PttInputSource.touch);
      router.release(PttInputSource.touch);
      expect(router.activeSource, isNull);
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('rejects concurrent PTT source and ignores its stale release', () {
      expect(router.press(PttInputSource.touch), isNull);
      expect(
        router.press(PttInputSource.androidVolumeUp),
        PttStartRejection.alreadyTransmitting,
      );
      router.release(PttInputSource.androidVolumeUp);
      expect(router.activeSource, PttInputSource.touch);
      expect(manager.state.isTransmitting, isTrue);
      router.release(PttInputSource.touch);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('does not claim source if manager refuses PTT', () {
      manager.setConnectionState(VoiceConnectionState.disconnected);
      expect(router.press(PttInputSource.notification), PttStartRejection.notConnected);
      expect(router.activeSource, isNull);
      expect(microphoneChanges, isEmpty);
    });

    test('releaseAll clears source and safely stops transmission', () {
      expect(router.press(PttInputSource.androidVolumeUp), isNull);
      router.releaseAll();
      router.releaseAll();
      expect(router.activeSource, isNull);
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });
  });
}
