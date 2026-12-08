import 'dart:async';

import 'core_controller.dart';
import 'xray_profiles.dart';

/// Keeps the core's web-dashboard entitlement gate in step with the
/// store (v1.57.0): the dashboard starts locked in the core and
/// opens only for what a valid sign-in opened here. Reports on every
/// store/core change whose resolved state differs from the last
/// report, and again whenever a fresh core connection appears (a
/// restarted core starts locked). Failures are silent: the next
/// change or poll retries, and locked is the safe side.
class EntitlementSync {
  EntitlementSync(this.core, this.store);

  final CoreController core;
  final XrayProfileStore store;

  String? _sent;
  Object? _sentTo;
  bool _sending = false;

  void start() {
    core.addListener(_maybeReport);
    store.addListener(_maybeReport);
    _maybeReport();
  }

  void _maybeReport() {
    final api = core.api;
    if (api == null || _sending) return;
    final report = store.webEntitlements;
    final signature = '${report.validUntil}:${report.open}';
    if (signature == _sent && identical(api, _sentTo)) return;
    _sending = true;
    unawaited(
      api
          .reportEntitlements(report.open, report.validUntil)
          .then((_) {
            _sent = signature;
            _sentTo = api;
          })
          .catchError((_) {
            // Core went away mid-report; the next change retries.
          })
          .whenComplete(() {
            _sending = false;
            // The state may have moved while sending.
            _maybeReport();
          }),
    );
  }
}
