import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  late AudioPlayer _audioPlayer;

  NotificationService._internal() {
    _audioPlayer = AudioPlayer();
  }

  factory NotificationService() {
    return _instance;
  }

  /// Play ringtone for medication alert
  Future<void> playRingtone() async {
    try {
      // Using system notification sound
      await _audioPlayer.play(
        AssetSource('sounds/medication_alert.mp3'),
      );
    } catch (e) {
      debugPrint('Error playing ringtone: $e');
      // Fallback to vibration if audio fails
      await triggerVibration();
    }
  }

  /// Trigger vibration pattern
  Future<void> triggerVibration() async {
    if (await Vibration.hasVibrator() ?? false) {
      // Pattern: [delay, vibrate, delay, vibrate, ...]
      await Vibration.vibrate(
        pattern: [0, 200, 100, 200, 100, 500],
        intensities: [0, 128, 0, 200, 0, 255],
      );
    }
  }

  /// Trigger gentle reminder vibration
  Future<void> remindVibration() async {
    if (await Vibration.hasVibrator() ?? false) {
      await Vibration.vibrate(pattern: [0, 100, 50, 100]);
    }
  }

  /// Stop all notifications
  Future<void> stopNotification() async {
    await _audioPlayer.stop();
    await Vibration.cancel();
  }
}
