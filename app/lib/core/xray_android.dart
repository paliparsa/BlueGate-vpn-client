import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'config_health.dart';

/// The Android Xray engine's channel ends (MainActivity.kt, CoreService.kt;
/// docs/xray-engine.md). The profiles UI (package 4) builds on this; nothing
/// in the current UI calls it yet.
class XrayAndroid {
  static const _channel = MethodChannel('app/android');

  static bool get supported => Platform.isAndroid;

  /// Starts the engine for a profile share link through the VPN. Returns
  /// null on success, or an error message (including 'vpn_denied' when the
  /// VPN permission has not been granted yet).
  static Future<String?> start(String link, {String options = ''}) async {
    if (!supported) return 'unsupported';
    try {
      return await _channel.invokeMethod<String>('startXray', {
        'link': link,
        'options': options,
      });
    } on PlatformException catch (e) {
      return e.code == 'vpn_denied' ? 'vpn_denied' : (e.message ?? e.code);
    }
  }

  /// FLAG_SECURE while the BlueGate license tab is showing, so the
  /// license card/config names stay out of screenshots and recents.
  static Future<void> setSecureScreen(bool on) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('setSecureScreen', {'on': on});
    } on PlatformException {
      // Best effort only.
    }
  }

  static Future<void> stop() async {
    if (!supported) return;
    await _channel.invokeMethod<void>('stopXray');
  }

  static Future<bool> running() async {
    if (!supported) return false;
    return await _channel.invokeMethod<bool>('xrayRunning') ?? false;
  }

  /// Proxy totals since start as (up, down) bytes.
  static Future<(int, int)> stats() async {
    if (!supported) return (0, 0);
    final raw = await _channel.invokeMethod<String>('xrayStats') ?? '0,0';
    return parseStats(raw);
  }

  /// Parses the core's "up,down" totals; anything unreadable is (0, 0).
  static (int, int) parseStats(String raw) {
    final parts = raw.split(',');
    if (parts.length != 2) return (0, 0);
    final up = int.tryParse(parts[0].trim());
    final down = int.tryParse(parts[1].trim());
    if (up == null || down == null) return (0, 0);
    return (up, down);
  }

  /// Scans a QR code with the camera (asking for the camera
  /// permission first). Returns the decoded text, or null when the
  /// user backs out or the permission is refused.
  static Future<String?> scanQr() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('scanQr');
    } on PlatformException {
      return null;
    }
  }

  /// Ping-tests a profile link in milliseconds; -1 when it cannot connect.
  static Future<int> delay(String link) async {
    if (!supported) return -1;
    return await _channel.invokeMethod<int>('xrayDelay', {'link': link}) ?? -1;
  }

  /// Runs the config health test; broken when it cannot connect.
  static Future<ConfigHealth> health(String link) async {
    if (!supported) return const ConfigHealth(ok: false);
    final raw = await _channel.invokeMethod<String>('xrayHealth', {
      'link': link,
    });
    if (raw == null) return const ConfigHealth(ok: false);
    try {
      return ConfigHealth.fromJson(jsonDecode(raw));
    } on FormatException {
      return const ConfigHealth(ok: false);
    }
  }
}
