import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'widgets.dart';

/// Profile backup (package 9): one quiet row in the Xray settings
/// card. Export/import covers personal profiles, subscriptions,
/// groups, chains and settings as one JSON file or clipboard text;
/// the BlueGate license is never in it. Import previews counts and
/// merges, never overwriting what is already here.
class ProfileBackupTile extends StatelessWidget {
  const ProfileBackupTile({
    super.key,
    required this.store,
    required this.onChanged,
  });

  final XrayProfileStore store;

  /// Re-applies engine settings after an import that changed them.
  final Future<void> Function() onChanged;

  static const _json = XTypeGroup(
    label: 'JSON',
    extensions: ['json'],
    mimeTypes: ['application/json', 'text/plain'],
    uniformTypeIdentifiers: ['public.json'],
  );

  Future<void> _exportFile(BuildContext context) async {
    final bytes = utf8.encode(store.exportBackupJson());
    String? saved;
    await runShowingErrors(context, () async {
      if (Platform.isAndroid) {
        saved = await AndroidCore.saveFile(
          'bluegate-profiles-backup.json',
          Uint8List.fromList(bytes),
          mime: 'application/json',
        );
      } else {
        final location = await getSaveLocation(
          suggestedName: 'bluegate-profiles-backup.json',
          acceptedTypeGroups: const [_json],
        );
        if (location == null) return;
        await File(location.path).writeAsBytes(bytes, flush: true);
        saved = location.path.split(Platform.pathSeparator).last;
      }
    });
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Backup saved: $saved')));
    }
  }

  Future<void> _importText(BuildContext context, String text) async {
    ProfileBackup backup;
    try {
      backup = ProfileBackup.parse(text);
    } on FormatException {
      if (context.mounted) {
        showError(context, 'That is not a BlueGate profile backup.');
      }
      return;
    }
    // Security package 5: importing is personal-profile use,
    // gated like clipboard/QR import (the tile itself only
    // checks the backup entitlement). What the backup holds
    // decides: profiles, subscriptions, groups/chains and
    // WireGuard each need their own gate.
    final locked =
        (backup.profiles.isNotEmpty &&
            !store.can(Entitlement.personalProfiles)) ||
        (backup.subscriptions.isNotEmpty &&
            (!store.can(Entitlement.personalProfiles) ||
                !store.can(Entitlement.personalSubscriptions))) ||
        ((backup.groupCount > 0 || backup.chainCount > 0) &&
            !store.can(Entitlement.groupsChains)) ||
        (!store.can(Entitlement.wireGuard) &&
            backup.profiles.any((p) => p.protocol == 'wireguard'));
    if (locked) {
      if (context.mounted) {
        showError(context, AppLocalizations.of(context).lockedHint);
      }
      return;
    }
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => _ImportPreviewDialog(backup: backup),
    );
    if (apply == null || !context.mounted) return;
    final ({
      int profiles,
      int subscriptions,
      int groups,
      int chains,
      int skipped,
    })
    done;
    try {
      // Routing/DNS/core settings need their gate too: without
      // it the profiles still import, the settings do not apply.
      done = store.importBackup(
        backup,
        applySettings: apply && store.can(Entitlement.routingDnsCore),
      );
    } catch (_) {
      if (context.mounted) {
        showError(context, 'That backup could not be imported.');
      }
      return;
    }
    if (apply && store.can(Entitlement.routingDnsCore)) {
      await onChanged();
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${done.profiles} profiles, '
            '${done.subscriptions} subscriptions, ${done.groups} groups, '
            '${done.chains} chains'
            '${done.skipped > 0 ? ' (${done.skipped} already here or invalid)' : ''}.',
          ),
        ),
      );
    }
  }

  Future<void> _importFile(BuildContext context) async {
    String? text;
    await runShowingErrors(context, () async {
      Uint8List? bytes;
      if (Platform.isAndroid) {
        try {
          bytes = await AndroidCore.openFile(
            mimes: const ['application/json', 'text/plain', '*/*'],
          );
        } on PlatformException catch (e) {
          throw CoreApiException(0, e.message ?? e.code);
        }
      } else {
        final file = await openFile(acceptedTypeGroups: const [_json]);
        bytes = await file?.readAsBytes();
      }
      if (bytes != null) text = utf8.decode(bytes, allowMalformed: true);
    });
    if (text != null && context.mounted) await _importText(context, text!);
  }

  @override
  Widget build(BuildContext context) {
    final personal = store.profiles
        .where(
          (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
        )
        .length;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.save_alt_rounded),
      title: const Text('Profile backup'),
      subtitle: Text(
        '$personal profiles · export or import profiles and settings',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Profile backup'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your profiles, subscriptions, groups, chains and '
                  'settings in one file. The BlueGate license is never '
                  'included. Keep the file private: it holds your '
                  'config links.',
                ),
                const SizedBox(height: BgSpacing.md),
                _action(
                  dialogContext,
                  Icons.save_alt_rounded,
                  'Export to file',
                  () => _exportFile(context),
                ),
                _action(
                  dialogContext,
                  Icons.content_copy_rounded,
                  'Copy backup',
                  () async {
                    await Clipboard.setData(
                      ClipboardData(text: store.exportBackupJson()),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Backup copied.')),
                      );
                    }
                  },
                ),
                _action(
                  dialogContext,
                  Icons.file_open_outlined,
                  'Import from file',
                  () => _importFile(context),
                ),
                _action(
                  dialogContext,
                  Icons.content_paste_rounded,
                  'Import from clipboard',
                  () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (context.mounted) {
                      await _importText(context, data?.text ?? '');
                    }
                  },
                ),
                if (!Platform.isAndroid) ...[
                  const SizedBox(height: BgSpacing.md),
                  const Text(
                    'Shortcuts: Ctrl+Shift+O connect/disconnect · '
                    'Ctrl+Shift+T test all',
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(
    BuildContext dialogContext,
    IconData icon,
    String label,
    Future<void> Function() run,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: BgIconTile(icon, size: 32),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      onTap: () {
        Navigator.pop(dialogContext);
        run();
      },
    );
  }
}

/// What a backup holds, before it is merged in. The switch is the
/// explicit choice to also replace routing/DNS/core settings;
/// profiles and the rest always merge without overwriting.
class _ImportPreviewDialog extends StatefulWidget {
  const _ImportPreviewDialog({required this.backup});

  final ProfileBackup backup;

  @override
  State<_ImportPreviewDialog> createState() => _ImportPreviewDialogState();
}

class _ImportPreviewDialogState extends State<_ImportPreviewDialog> {
  bool _applySettings = true;

  @override
  Widget build(BuildContext context) {
    final b = widget.backup;
    return AlertDialog(
      title: const Text('Import this backup?'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${b.profiles.length} profiles · '
              '${b.subscriptions.length} subscriptions · '
              '${b.groupCount} groups · ${b.chainCount} chains',
            ),
            if (b.invalid > 0)
              Text('${b.invalid} invalid entries will be skipped.'),
            const SizedBox(height: BgSpacing.sm),
            const Text(
              'Anything already here is kept; duplicates are skipped.',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Also replace settings'),
              subtitle: const Text('Routing, DNS and core settings'),
              value: _applySettings,
              onChanged: (v) => setState(() => _applySettings = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _applySettings),
          child: const Text('Import'),
        ),
      ],
    );
  }
}
