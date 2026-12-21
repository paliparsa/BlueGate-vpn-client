import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'widgets.dart';

/// The last row of the settings list: puts the connection's settings back
/// at their defaults (the core's config.ResetConnection), for someone who
/// changed them and no longer connects; on a phone the VPN mode too.
/// Red, and asked first.
class ResetSettingsTile extends StatelessWidget {
  const ResetSettingsTile({super.key, required this.core, this.onReset});

  final CoreController core;

  /// Called after a reset, for a page that keeps the settings it shows.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return ListTile(
      leading: const BgIconTile(Icons.settings_backup_restore_rounded),
      title: Text(
        l.resetSettings,
        style: TextStyle(color: error, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(l.settingsResetSubtitle),
      onTap: () => _confirm(context),
    );
  }

  Future<void> _confirm(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.settings_backup_restore_rounded, color: colors.error),
        title: Text(
          l.resetSettings,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(width: 380, child: Text(l.resetSettingsText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: BgColors.statusRed,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.reset),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final done = await runShowingErrors(context, () async {
      await core.call((api) => api.resetSettings());
      // The phone's own: the whole phone through the VPN again, not the
      // proxy alone (the apps chosen for it stay).
      if (Platform.isAndroid && AndroidCore.mode.value != 'vpn') {
        await AndroidCore.setMode('vpn');
      }
      await core.refresh();
    });
    if (!done || !context.mounted) return;
    onReset?.call();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.resetSettingsDone)));
  }
}
