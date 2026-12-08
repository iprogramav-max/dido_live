/// Pluggable sources of push-to-talk intent. The current UI and Android
/// volume-key bridge can map to these values; future accessories can implement
/// the same input contract without owning or reimplementing audio transport.
enum PttInputSource { touch, androidVolumeUp, notification, externalAccessory }

abstract interface class PttInput {
  PttInputSource get source;
  void attach({required void Function(PttInputSource source) onPressed, required void Function(PttInputSource source) onReleased});
  void detach();
}
