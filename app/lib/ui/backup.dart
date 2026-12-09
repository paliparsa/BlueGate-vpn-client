import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/license.dart';
import '../core/models.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'widgets.dart';

/// A backup file: the core's data folder (accounts and settings) as a
/// zip file in the same layout, so it can also be unzipped into another
/// device's data folder by hand. The core makes it and takes it in
/// (GET /api/backup, POST /api/backup/import); the app only saves and
/// opens the file.
const _zip = XTypeGroup(
  label: 'ZIP',
  extensions: ['zip'],
  mimeTypes: [
    'application/zip',
    'application/x-zip-compressed',
    'application/octet-stream',
  ],
  uniformTypeIdentifiers: ['public.zip-archive'],
);

/// The accounts page's "more" button, beside Add account: save a backup,
/// or add the accounts of one.
class BackupMenuButton extends StatelessWidget {
  const BackupMenuButton({super.key, required this.core, this.store});

  final CoreController core;

  /// Entitlement gates (audit important 5): exporting needs the
  /// backup access; importing adds Mozilla accounts, so it also
  /// needs add-account access. Locked entries stay visible but
  /// disabled, like the add button beside them.
  final XrayProfileStore? store;

  bool get _canExport => store == null || store!.can(Entitlement.backup);
  bool get _canImport =>
      store == null ||
      (store!.can(Entitlement.backup) && store!.can(Entitlement.addAccount));

  Future<void> _export(BuildContext context) async {
    if (!_canExport) return;
    final api = core.api;
    if (api == null) return;
    final l = AppLocalizations.of(context);
    final passphrase = await _askPassphrase(context, confirm: true);
    if (passphrase == null || !context.mounted) return;
    String? saved;
    await runShowingErrors(context, () async {
      final file = await api.exportBackup(passphrase);
      saved = await _save(file.name, file.bytes);
    });
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.backupSaved(saved!))));
    }
  }

  Future<void> _import(BuildContext context) async {
    if (!_canImport) return;
    final api = core.api;
    if (api == null) return;
    final l = AppLocalizations.of(context);
    Uint8List? zip;
    BackupContents? contents;
    var passphrase = '';
    await runShowingErrors(context, () async {
      zip = await _open();
      if (zip == null) return;
      try {
        contents = await api.inspectBackup(zip!);
      } on CoreApiException catch (e) {
        if (!e.message.contains('passphrase')) rethrow;
        if (!context.mounted) return;
        final asked = await _askPassphrase(context, confirm: false);
        if (asked == null) return;
        passphrase = asked;
        contents = await api.inspectBackup(zip!, passphrase: passphrase);
      }
    });
    if (zip == null || contents == null || !context.mounted) return;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => _ImportDialog(contents: contents!),
    );
    if (go != true || !context.mounted) return;
    BackupImported? done;
    await runShowingErrors(context, () async {
      done = await api.importBackup(zip!, passphrase: passphrase);
      await core.refresh(accountsToo: true);
    });
    if (done != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.backupImported(done!.added + done!.updated))),
      );
    }
  }

  Future<String?> _askPassphrase(
    BuildContext context, {
    required bool confirm,
  }) {
    final l = AppLocalizations.of(context);
    final first = TextEditingController();
    final second = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.backupPassphraseTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.backupPassphraseHint),
            const SizedBox(height: 12),
            TextField(
              controller: first,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(labelText: l.backupPassphraseTitle),
            ),
            if (confirm)
              TextField(
                controller: second,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l.backupPassphraseConfirm,
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (first.text.length < 12 ||
                  (confirm && first.text != second.text)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l.backupPassphraseMismatch)),
                );
                return;
              }
              Navigator.pop(context, first.text);
            },
            child: Text(l.backupImportAction),
          ),
        ],
      ),
    );
  }

  /// Saves the file where the user picks; its name, or null when the
  /// user backed out.
  static Future<String?> _save(String name, Uint8List bytes) async {
    try {
      if (Platform.isAndroid) return await AndroidCore.saveFile(name, bytes);
      final location = await getSaveLocation(
        suggestedName: name,
        acceptedTypeGroups: const [_zip],
      );
      if (location == null) return null;
      await File(location.path).writeAsBytes(bytes, flush: true);
      return location.path.split(Platform.pathSeparator).last;
    } on FileSystemException catch (e) {
      throw CoreApiException(0, e.message);
    }
  }

  /// The file the user picks, or null when the user backed out.
  static Future<Uint8List?> _open() async {
    // Android's own: file_selector reads as many bytes as the provider says
    // the file has, which is 0 for a file saved through it.
    if (Platform.isAndroid) {
      try {
        return await AndroidCore.openFile();
      } on PlatformException catch (e) {
        throw CoreApiException(0, e.message ?? e.code);
      }
    }
    final file = await openFile(acceptedTypeGroups: const [_zip]);
    try {
      return await file?.readAsBytes();
    } on FileSystemException catch (e) {
      throw CoreApiException(0, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The tooltip is Flutter's own "Show menu", in the app's language.
    return PopupMenuButton<bool>(
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (export) => export ? _export(context) : _import(context),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: true,
          enabled: _canExport,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const BgIconTile(Icons.save_alt_rounded, size: 32),
            title: Text(
              l.backupExport,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        PopupMenuItem(
          value: false,
          enabled: _canImport,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const BgIconTile(Icons.file_open_outlined, size: 32),
            title: Text(
              l.backupImport,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// The accounts of a backup file, before they are added.
class _ImportDialog extends StatelessWidget {
  const _ImportDialog({required this.contents});

  final BackupContents contents;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        l.backupImportTitle,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!contents.encrypted) ...[
                Text(
                  l.backupLegacyWarning,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              for (final a in contents.accounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const BgIconTile(
                    Icons.account_circle_outlined,
                    size: 32,
                  ),
                  // An email reads left to right in every language.
                  title: Text(
                    a.email,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: a.exists
                      ? Text(
                          l.backupAccountExists,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.backupImportAction),
        ),
      ],
    );
  }
}
