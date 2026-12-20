import 'dart:async';

import 'dart:io';

import 'android_core.dart';
import 'core_controller.dart';
import 'engine_actions.dart';
import 'license.dart';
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
  String? _sentNative;
  Object? _sentTo;
  bool _sending = false;

  void start() {
    core.addListener(_maybeReport);
    store.addListener(_maybeReport);
    _maybeReport();
  }

  void _maybeReport() {
    final api = core.api;
    if (_sending) return;
    final base = store.webEntitlements;
    var connectCurrent = false;
    try {
      checkConnectGate(store, store.mode);
      connectCurrent = true;
    } on Object {
      connectCurrent = false;
    }
    final report = (
      open: {...base.open, 'connectCurrent': connectCurrent},
      validUntil: base.validUntil,
    );
    if (Platform.isAndroid) {
      final mozillaAllowed = store.can(Entitlement.addAccount);
      var xrayAllowed = false;
      try {
        checkConnectGate(store, EngineMode.xray);
        xrayAllowed = true;
      } on Object {
        xrayAllowed = false;
      }
      final clear =
          !store.hasLicense ||
          !store.licenseActive ||
          !store.can(Entitlement.connectBlueGate);
      final aetherAllowed = psiphonAllowed(store);
      final native =
          '$mozillaAllowed:$xrayAllowed:$aetherAllowed:${report.validUntil}:$clear';
      if (native != _sentNative) {
        unawaited(
          AndroidCore.reportEntitlementGate(
                mozillaAllowed: mozillaAllowed,
                xrayAllowed: xrayAllowed,
                aetherAllowed: aetherAllowed,
                validUntil: report.validUntil,
                clearXrayLink: clear,
              )
              .then((_) {
                _sentNative = native;
              })
              .catchError((_) {}),
        );
      }
    }
    if (api == null) return;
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
