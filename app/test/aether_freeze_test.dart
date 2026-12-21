import 'package:bluegate_vpn/core/aether.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aether operation status parses generation/phase/cancel/deadline', () {
    final status = AetherStatus.fromJson({
      'phase': 'probing',
      'route': 'warp',
      'protocol': 'wg',
      'operation_generation': 7,
      'desired_generation': 7,
      'applied_generation': 5,
      'busy': true,
      'cancellable': true,
      'cancel_requested': false,
      'started_at': 1000,
      'updated_at': 2000,
      'deadline_at': 181000,
      'detail': 'exit-loc',
      'actions': {
        'renew_warp_key': {'state': 'idle'},
        'scan_endpoints': {'state': 'idle', 'results': <Object?>[]},
      },
      'settings': <String, Object?>{},
    });
    expect(status.busy, isTrue);
    expect(status.operationBusy, isTrue);
    expect(status.cancellable, isTrue);
    expect(status.operationGeneration, 7);
    expect(status.appliedGeneration, 5);
    expect(status.detail, 'exit-loc');
    expect(status.deadlineAtMs, 181000);
    expect(status.connected, isFalse);
  });

  test('cancelled terminal status is not busy or connected', () {
    final status = AetherStatus.fromJson({
      'phase': 'stopped',
      'route': 'warp-psiphon',
      'protocol': 'wg',
      'operation_generation': 8,
      'busy': false,
      'cancellable': false,
      'cancel_requested': true,
      'detail': 'cancelling',
      'error_code': 'cancelled',
      'actions': {
        'renew_warp_key': {'state': 'idle'},
        'scan_endpoints': {'state': 'idle', 'results': <Object?>[]},
      },
      'settings': <String, Object?>{},
    });
    expect(status.busy, isFalse);
    expect(status.connected, isFalse);
    expect(status.errorCode, 'cancelled');
  });

  test('core status carries the aether operation summary', () {
    final status = CoreStatus.fromJson({
      'state': {'phase': 'starting'},
      'aether': {
        'phase': 'rolling-back',
        'busy': true,
        'detail': 'rolling-back',
        'error_code': 'connection_probe_failed',
        'actual_region': '',
        'operation_generation': 9,
        'deadline_at': 999000,
      },
    });
    expect(status.aetherPhase, 'rolling-back');
    expect(status.aetherBusy, isTrue);
    expect(status.aetherDetail, 'rolling-back');
    expect(status.aetherOperationGeneration, 9);
    expect(status.aetherDeadlineAtMs, 999000);
  });
}
