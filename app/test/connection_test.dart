import 'dart:async';

import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConnectionMachine (v1.44.0)', () {
    test('repeated identical taps coalesce into one operation', () async {
      final machine = ConnectionMachine();
      var runs = 0;
      final gate = Completer<void>();
      Future<void> op() async {
        runs++;
        await gate.future;
      }

      final first = machine.run('power:true', true, op);
      final second = machine.run('power:true', true, op);
      expect(machine.phase, ConnectionPhase.connecting);
      expect(machine.desiredOn, isTrue);
      gate.complete();
      await Future.wait([first, second]);
      expect(runs, 1);
      expect(machine.phase, ConnectionPhase.connected);
    });

    test(
      'only the latest queued intent runs; toggle spam cannot flap',
      () async {
        final machine = ConnectionMachine();
        final gate = Completer<void>();
        final order = <String>[];
        final connect = machine.run('power:true', true, () async {
          order.add('connect');
          await gate.future;
        });
        // Spam while connecting: off, on, off — only the last runs.
        final off1 = machine.run('power:false', false, () async {
          order.add('off1');
        });
        final onAgain = machine.run('restart:x', true, () async {
          order.add('restart');
        });
        final off2 = machine.run('power:false', false, () async {
          order.add('off2');
        });
        gate.complete();
        await Future.wait([connect, off1, onAgain, off2]);
        expect(order, ['connect', 'off2']);
        expect(machine.phase, ConnectionPhase.disconnected);
      },
    );

    test('a stale observation cannot move a settling phase', () async {
      final machine = ConnectionMachine();
      final gate = Completer<void>();
      final connect = machine.run('power:true', true, () => gate.future);
      machine.observe(false); // mid-start poll still says off
      expect(machine.phase, ConnectionPhase.connecting);
      gate.complete();
      await connect;
      expect(machine.phase, ConnectionPhase.connected);
      // Idle observations reconcile (reopen/background truth).
      machine.observe(false);
      expect(machine.phase, ConnectionPhase.disconnected);
      machine.observe(true);
      expect(machine.phase, ConnectionPhase.connected);
    });

    test('failure settles the phase and reaches the caller once', () async {
      final machine = ConnectionMachine();
      await expectLater(
        machine.run('power:true', true, () async {
          throw StateError('engine did not start');
        }),
        throwsStateError,
      );
      expect(machine.phase, ConnectionPhase.disconnected);
      expect(machine.lastError, isA<StateError>());
      // A failed disconnect stays connected, not flapped off.
      machine.observe(true);
      await expectLater(
        machine.run('power:false', false, () async {
          throw StateError('engine did not stop');
        }),
        throwsStateError,
      );
      expect(machine.phase, ConnectionPhase.connected);
    });

    test('desktop connecting phase is bounded (minor 4)', () async {
      final api = _EngineDownApi();
      final core = CoreController(
        () async => api,
        pollInterval: const Duration(hours: 1),
      );
      await core.refresh();
      final store = XrayProfileStore();
      final t0 = DateTime(2026, 1, 1);
      expect(connectionPhase(core, store, now: t0), ConnectionPhase.connecting);
      expect(
        connectionPhase(core, store, now: t0.add(const Duration(seconds: 16))),
        ConnectionPhase.disconnected,
      );
      core.dispose();
      connectionMachine.resetForTest();
    });

    test('restart while connected goes through connecting', () async {
      final machine = ConnectionMachine();
      machine.observe(true);
      final phases = <ConnectionPhase>[];
      machine.addListener(() => phases.add(machine.phase));
      await machine.run('restart:profile2', true, () async {});
      expect(phases, [ConnectionPhase.connecting, ConnectionPhase.connected]);
    });
  });

  group('engine identity (v1.63.0)', () {
    XrayEngineInfo info(Map<String, Object?> j) => XrayEngineInfo.fromJson(j);

    test('applied matches only the desired identity and generation', () {
      final desired = info({
        'mode': 'xray',
        'desired_generation': 5,
        'desired_identity': 'new-config',
        'applied_generation': 4,
        'applied_identity': 'old-config',
      });
      // The setEngine answer itself still shows the old engine.
      expect(desired.appliedMatches(desired), isFalse);
      final applied = info({
        'mode': 'xray',
        'running': true,
        'desired_generation': 6,
        'desired_identity': 'new-config',
        'applied_generation': 6,
        'applied_identity': 'new-config',
        'probe_ok': true,
        'started_at': '2026-01-01T00:00:00Z',
      });
      expect(applied.appliedMatches(desired), isTrue);
      expect(applied.probeOk, isTrue);
      expect(applied.startedAt, isNotNull);
      // A later desired config invalidates the running engine.
      final newer = info({
        'mode': 'xray',
        'desired_generation': 7,
        'desired_identity': 'third-config',
      });
      expect(applied.appliedMatches(newer), isFalse);
      // An old core without identity never matches.
      expect(
        info({'mode': 'xray', 'running': true}).appliedMatches(desired),
        isFalse,
      );
    });
  });
}

/// Proxy on, Xray engine never running.
class _EngineDownApi implements CoreApi {
  @override
  Future<CoreStatus> status() async => CoreStatus.fromJson({
    'state': {'phase': 'running', 'message': 'Proxy running'},
    'engine': {'mode': 'xray', 'running': false},
  });

  @override
  Future<AccountList> accounts() async => AccountList.fromJson({});

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
