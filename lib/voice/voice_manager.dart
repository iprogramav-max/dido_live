import 'dart:async';

import 'package:flutter/foundation.dart';

/// Connection states exposed by the application-owned voice coordinator.
enum VoiceConnectionState { disconnected, connecting, connected, failed }

/// The selected live channel's receive policy. This does not control local
/// voice-note recording or the separate Bluetooth intercom.
enum VoiceReceiveMode { live, privacy }

/// Reason a PTT request was refused. Keeping this explicit lets UI and input
/// adapters explain capability failures without mutating audio state.
enum PttStartRejection {
  alreadyTransmitting,
  noSelectedChannel,
  notConnected,
  localIntercomActive,
  connectionFailed,
  appNotForeground,
}

/// Immutable snapshot of communication state. It deliberately distinguishes
/// connection availability, reception policy, and microphone transmission.
@immutable
class VoiceManagerState {
  const VoiceManagerState({
    this.selectedChannelId,
    this.connection = VoiceConnectionState.disconnected,
    this.receiveMode = VoiceReceiveMode.live,
    this.isReceivingEnabled = true,
    this.isTransmitting = false,
    this.isLocalIntercomActive = false,
    this.isAppInForeground = true,
  });

  final String? selectedChannelId;
  final VoiceConnectionState connection;
  final VoiceReceiveMode receiveMode;
  final bool isReceivingEnabled;
  final bool isTransmitting;
  final bool isLocalIntercomActive;
  final bool isAppInForeground;

  bool get canReceive =>
      selectedChannelId != null &&
      connection == VoiceConnectionState.connected &&
      isReceivingEnabled;

  VoiceManagerState copyWith({
    Object? selectedChannelId = _unchanged,
    VoiceConnectionState? connection,
    VoiceReceiveMode? receiveMode,
    bool? isReceivingEnabled,
    bool? isTransmitting,
    bool? isLocalIntercomActive,
    bool? isAppInForeground,
  }) {
    return VoiceManagerState(
      selectedChannelId: identical(selectedChannelId, _unchanged)
          ? this.selectedChannelId
          : selectedChannelId as String?,
      connection: connection ?? this.connection,
      receiveMode: receiveMode ?? this.receiveMode,
      isReceivingEnabled: isReceivingEnabled ?? this.isReceivingEnabled,
      isTransmitting: isTransmitting ?? this.isTransmitting,
      isLocalIntercomActive:
          isLocalIntercomActive ?? this.isLocalIntercomActive,
      isAppInForeground: isAppInForeground ?? this.isAppInForeground,
    );
  }
}

const Object _unchanged = Object();

/// First incremental slice of the central voice coordinator.
///
/// This class owns app-level channel/receive/PTT policy and the safety timeout.
/// The existing RTCPeerConnection and Supabase signaling are still owned by
/// WalkieTalkieScreen until the next integration slice moves those resources
/// behind a transport port. It intentionally does not touch the local
/// Bluetooth intercom implementation.
class VoiceManager extends ChangeNotifier {
  VoiceManager({
    required this.setMicrophoneEnabled,
    this.maxTransmitDuration = const Duration(seconds: 60),
  }) : assert(maxTransmitDuration > Duration.zero);

  final void Function(bool enabled) setMicrophoneEnabled;
  final Duration maxTransmitDuration;

  VoiceManagerState _state = const VoiceManagerState();
  Timer? _transmitWatchdog;
  bool _disposed = false;

  VoiceManagerState get state => _state;

  void setSelectedChannel(String? channelId) {
    final normalized = channelId?.trim();
    final next = normalized == null || normalized.isEmpty ? null : normalized;
    if (_state.selectedChannelId == next) return;
    stopTransmission();
    _update(_state.copyWith(selectedChannelId: next));
  }

  void setConnectionState(VoiceConnectionState connection) {
    if (_state.connection == connection) return;
    if (connection != VoiceConnectionState.connected) stopTransmission();
    _update(_state.copyWith(connection: connection));
  }

  void setReceiveMode(VoiceReceiveMode mode) {
    if (_state.receiveMode == mode) return;
    _update(_state.copyWith(receiveMode: mode));
  }

  void setReceivingEnabled(bool enabled) {
    if (_state.isReceivingEnabled == enabled) return;
    _update(_state.copyWith(isReceivingEnabled: enabled));
  }

  void setLocalIntercomActive(bool active) {
    if (_state.isLocalIntercomActive == active) return;
    if (active) stopTransmission();
    _update(_state.copyWith(isLocalIntercomActive: active));
  }

  /// App lifecycle is a safety signal for active transmission. Background
  /// reception is a separate capability decision and is not changed here.
  void setAppInForeground(bool foreground) {
    if (_state.isAppInForeground == foreground) return;
    if (!foreground) stopTransmission();
    _update(_state.copyWith(isAppInForeground: foreground));
  }

  PttStartRejection? startTransmission() {
    if (_state.isTransmitting) return PttStartRejection.alreadyTransmitting;
    if (_state.selectedChannelId == null) {
      return PttStartRejection.noSelectedChannel;
    }
    if (_state.isLocalIntercomActive) {
      return PttStartRejection.localIntercomActive;
    }
    if (_state.connection == VoiceConnectionState.failed) {
      return PttStartRejection.connectionFailed;
    }
    if (_state.connection != VoiceConnectionState.connected) {
      return PttStartRejection.notConnected;
    }
    if (!_state.isAppInForeground) {
      return PttStartRejection.appNotForeground;
    }

    _transmitWatchdog?.cancel();
    _state = _state.copyWith(isTransmitting: true);
    try {
      setMicrophoneEnabled(true);
    } catch (_) {
      _state = _state.copyWith(isTransmitting: false);
      notifyListeners();
      rethrow;
    }
    notifyListeners();
    _transmitWatchdog = Timer(maxTransmitDuration, stopTransmission);
    return null;
  }

  /// Safe to call repeatedly from pointer-up, native key-up, lifecycle,
  /// network, channel, and watchdog paths.
  void stopTransmission() {
    _transmitWatchdog?.cancel();
    _transmitWatchdog = null;
    if (!_state.isTransmitting) return;
    _state = _state.copyWith(isTransmitting: false);
    try {
      setMicrophoneEnabled(false);
    } finally {
      notifyListeners();
    }
  }

  void _update(VoiceManagerState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    stopTransmission();
    _disposed = true;
    super.dispose();
  }
}
