import 'dart:async';

import 'package:flutter/foundation.dart';

/// The one connection state every surface reads (package 2,
/// v1.44.0): the power button, the status capsule, config switches,
/// Best config and the shortcuts all go through [connectionMachine]
/// instead of each guessing from a poll that may be stale.
///
/// Before this, a tap while the engine was still settling read the
/// old state and queued the opposite (or the same) action again, so
/// connecting could flap on/off and need several taps.
enum ConnectionPhase { disconnected, connecting, connected, disconnecting }

class _Request {
  _Request(this.key, this.on, this.op);

  final String key;
  final bool on;
  final Future<void> Function() op;
  final Completer<void> done = Completer<void>();
}

/// Serializes connect/disconnect/restart operations and coalesces
/// repeats: the same request while it is running (or already the
/// latest queued one) returns the same future, and only the latest
/// queued intent runs next — toggle spam never stacks up a queue of
/// opposite actions that flap the engine after the user stopped
/// tapping.
class ConnectionMachine extends ChangeNotifier {
  ConnectionPhase _phase = ConnectionPhase.disconnected;
  Object? _lastError;
  _Request? _running;
  _Request? _pending;
  int _generation = 0;

  ConnectionPhase get phase => _phase;
  Object? get lastError => _lastError;

  /// A connect/disconnect/restart is settling right now.
  bool get busy =>
      _phase == ConnectionPhase.connecting ||
      _phase == ConnectionPhase.disconnecting;

  /// Where the connection is headed (or already is): what a toggle
  /// tap must invert, never a stale poll.
  bool get desiredOn =>
      _phase == ConnectionPhase.connecting ||
      _phase == ConnectionPhase.connected;

  /// Bumped by every operation that starts; a late engine event
  /// carrying an older generation must not move the phase.
  int get generation => _generation;

  /// Runs [op] as the transition toward [on]. [key] identifies the
  /// intent (power on, restart onto profile X, mode switch…):
  /// repeating the same key while it runs or is queued coalesces
  /// into the one operation.
  Future<void> run(String key, bool on, Future<void> Function() op) {
    final running = _running;
    if (running != null && running.key == key) return running.done.future;
    final pending = _pending;
    if (pending != null && pending.key == key) return pending.done.future;
    final request = _Request(key, on, op);
    if (running == null) {
      _start(request);
    } else {
      // Only the latest queued intent matters; the superseded one
      // completes quietly instead of flapping the engine later.
      pending?.done.complete();
      _pending = request;
    }
    return request.done.future;
  }

  void _start(_Request request) {
    _running = request;
    _generation++;
    _lastError = null;
    _setPhase(
      request.on ? ConnectionPhase.connecting : ConnectionPhase.disconnecting,
    );
    () async {
      try {
        await request.op();
        _setPhase(
          request.on ? ConnectionPhase.connected : ConnectionPhase.disconnected,
        );
        request.done.complete();
      } catch (e) {
        _lastError = e;
        // A failed connect lands disconnected; a failed disconnect
        // is still connected until a poll proves otherwise. Either
        // way the phase is settled and the error reaches the tap
        // that asked, once.
        _setPhase(
          request.on ? ConnectionPhase.disconnected : ConnectionPhase.connected,
        );
        request.done.completeError(e);
      } finally {
        _running = null;
        final next = _pending;
        _pending = null;
        if (next != null) _start(next);
      }
    }();
  }

  /// An observed engine state (a poll, reopening the app, coming
  /// back from the background) reconciles the phase only while no
  /// operation is settling; during one, the operation owns the
  /// phase and late/stale observations are ignored.
  void observe(bool on) {
    if (busy || _running != null) return;
    _setPhase(on ? ConnectionPhase.connected : ConnectionPhase.disconnected);
  }

  void _setPhase(ConnectionPhase next) {
    if (_phase == next) return;
    _phase = next;
    notifyListeners();
  }

  @visibleForTesting
  void resetForTest() {
    _phase = ConnectionPhase.disconnected;
    _lastError = null;
    _running = null;
    _pending = null;
  }
}

/// The app-wide machine. UI surfaces listen to it alongside the
/// core/store notifiers they already watch.
final connectionMachine = ConnectionMachine();
