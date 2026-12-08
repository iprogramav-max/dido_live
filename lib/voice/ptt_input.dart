import 'package:dido_live/voice/voice_manager.dart';

/// Pluggable sources of push-to-talk intent. The current UI and Android
/// volume-key bridge can map to these values; future accessories can implement
/// the same input contract without owning or reimplementing audio transport.
enum PttInputSource { touch, androidVolumeUp, notification, externalAccessory }

abstract interface class PttInput {
  PttInputSource get source;

  void attach({
    required void Function(PttInputSource source) onPressed,
    required void Function(PttInputSource source) onReleased,
  });

  void detach();
}

/// Routes all PTT sources through one manager and permits only one active
/// source at a time. A stale release from a different source cannot stop the
/// current holder; [releaseAll] is available for lifecycle/disconnect safety.
class PttInputRouter {
  PttInputRouter(this._voiceManager);

  final VoiceManager _voiceManager;
  PttInputSource? _activeSource;

  PttInputSource? get activeSource => _activeSource;

  PttStartRejection? press(PttInputSource source) {
    if (_activeSource != null) return PttStartRejection.alreadyTransmitting;
    final rejection = _voiceManager.startTransmission();
    if (rejection == null) _activeSource = source;
    return rejection;
  }

  void release(PttInputSource source) {
    if (_activeSource != source) return;
    _activeSource = null;
    _voiceManager.stopTransmission();
  }

  void releaseAll() {
    _activeSource = null;
    _voiceManager.stopTransmission();
  }
}
