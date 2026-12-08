import 'package:flutter_test/flutter_test.dart';
import 'package:dido_live/voice/voice_manager.dart';

void main() {
  group('VoiceManager PTT safety', () {
    late List<bool> microphoneChanges;
    late VoiceManager manager;

    setUp(() {
      microphoneChanges = <bool>[];
      manager = VoiceManager(
        setMicrophoneEnabled: microphoneChanges.add,
        maxTransmitDuration: const Duration(milliseconds: 40),
      );
      manager.setSelectedChannel('channel-1');
      manager.setConnectionState(VoiceConnectionState.connected);
    });

    tearDown(() => manager.dispose());

    test('requires a connected channel before enabling microphone', () {
      final disconnected = VoiceManager(setMicrophoneEnabled: microphoneChanges.add);
      expect(disconnected.startTransmission(), PttStartRejection.noSelectedChannel);
      disconnected.setSelectedChannel('channel-1');
      expect(disconnected.startTransmission(), PttStartRejection.notConnected);
      expect(microphoneChanges, isEmpty);
      disconnected.dispose();
    });

    test('starts once and repeated release is safe', () {
      expect(manager.startTransmission(), isNull);
      expect(manager.state.isTransmitting, isTrue);
      expect(microphoneChanges, <bool>[true]);
      expect(manager.startTransmission(), PttStartRejection.alreadyTransmitting);
      manager.stopTransmission();
      manager.stopTransmission();
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('channel change releases microphone before changing channel', () {
      manager.startTransmission();
      manager.setSelectedChannel('channel-2');
      expect(manager.state.selectedChannelId, 'channel-2');
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('connection failure and local intercom block PTT', () {
      manager.setConnectionState(VoiceConnectionState.failed);
      expect(manager.startTransmission(), PttStartRejection.connectionFailed);
      manager.setConnectionState(VoiceConnectionState.connected);
      manager.setLocalIntercomActive(true);
      expect(manager.startTransmission(), PttStartRejection.localIntercomActive);
      expect(microphoneChanges, isEmpty);
    });

    test('background transition releases an active transmission', () {
      manager.startTransmission();
      manager.setAppInForeground(false);
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('watchdog releases microphone after configured maximum duration', () async {
      manager.startTransmission();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(manager.state.isTransmitting, isFalse);
      expect(microphoneChanges, <bool>[true, false]);
    });

    test('dispose releases a live transmission', () {
      manager.startTransmission();
      manager.dispose();
      expect(microphoneChanges, <bool>[true, false]);
    });
  });
}
