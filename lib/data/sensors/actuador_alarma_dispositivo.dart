import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../domain/contracts.dart';

/// Actuador de alarma sonora y vibración (basado en GuardianPocket / antichoros).
/// Reproduce audio/alerta_sonido.mp3 en bucle por el canal de alarma de Android.
class ActuadorAlarmaDispositivo implements AlarmActuator {
  ActuadorAlarmaDispositivo({
    AudioPlayer? audioPlayer,
    MethodChannel? deviceChannel,
  }) : _audioPlayer = audioPlayer ?? AudioPlayer(),
       _deviceChannel =
           deviceChannel ?? const MethodChannel('chimborazo_rescue/device');

  static const String _rutaSonidoAlerta = 'audio/alerta_sonido.mp3';

  final AudioPlayer _audioPlayer;
  final MethodChannel _deviceChannel;

  Timer? _timerVibracion;
  bool _sonando = false;
  bool _desechado = false;

  @override
  Future<void> startEmergencyAlarm() async {
    if (_desechado || _sonando) return;
    _sonando = true;

    try {
      await WakelockPlus.enable();
    } catch (_) {}

    try {
      await _configurarCanalAlarma();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(AssetSource(_rutaSonidoAlerta));
    } catch (_) {}

    await vibratePulse(durationMs: 450);
    _timerVibracion?.cancel();
    _timerVibracion = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (_sonando && !_desechado) {
        vibratePulse(durationMs: 400);
      }
    });
  }

  @override
  Future<void> stopEmergencyAlarm() async {
    _sonando = false;
    _timerVibracion?.cancel();
    _timerVibracion = null;

    try {
      await _audioPlayer.stop();
    } catch (_) {}

    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  @override
  Future<void> vibratePulse({int durationMs = 250}) async {
    if (_desechado) return;
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await _deviceChannel.invokeMethod<void>('vibrate', {
          'durationMs': durationMs,
        });
        return;
      }
      await HapticFeedback.heavyImpact();
    } catch (_) {
      try {
        await HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  Future<void> _configurarCanalAlarma() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _audioPlayer.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: true,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.alarm,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
      ),
    );
  }

  @override
  Future<void> dispose() async {
    _desechado = true;
    await stopEmergencyAlarm();
    try {
      await _audioPlayer.dispose();
    } catch (_) {}
  }
}