import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/error/failures.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/backup_progress.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/playback_settings.dart';
import '../../domain/entities/replay_gain_config.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/app_version_provider.dart';
import '../providers/backup_providers.dart';
import '../providers/library_providers.dart';
import '../providers/settings_providers.dart';
import 'equalizer_screen.dart';
import 'library/folder_management_screen.dart';
import 'notification_diagnostics_screen.dart';
import '../widgets/desktop_keyboard_shortcuts.dart';

bool _nexoLicensesRegistered = false;

void _ensureNexoLicensesRegistered() {
  if (_nexoLicensesRegistered) {
    return;
  }
  _nexoLicensesRegistered = true;

  LicenseRegistry.addLicense(() async* {
    String gplText;
    try {
      gplText = await rootBundle.loadString('LICENSE');
    } catch (_) {
      gplText = 'GNU General Public License v3.0 (GPLv3)\n'
          'See LICENSE in the Nexo source repository:\n'
          'https://github.com/YisusPineapple/Nexo';
    }
    yield LicenseEntryWithLineBreaks(
      <String>['Nexo Music Player'],
      gplText,
    );

    String oflText;
    try {
      oflText = await rootBundle.loadString('assets/fonts/OFL.txt');
    } catch (_) {
      oflText =
          'Outfit Variable Font (assets/fonts/Outfit-VariableFont_wght.ttf)\n'
          'Licensed under the SIL Open Font License, Version 1.1 (OFL-1.1).\n'
          'https://scripts.sil.org/OFL';
    }
    yield LicenseEntryWithLineBreaks(
      <String>['Outfit Font'],
      oflText,
    );
  });
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isBackupRunning = false;

  void _showErrorIfAny(String? error) {
    if (error == null || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _applyVolumeWithWarning({
    required BuildContext context,
    required SettingsController controller,
    required PlaybackSettings settings,
    required double targetVolume,
  }) async {
    final clamped = targetVolume.clamp(
      PlaybackSettings.minVolume,
      PlaybackSettings.maxVolume,
    );
    final prevPercent = (settings.volume * 100).round();
    final targetPercent = (clamped * 100).round();
    final threshold = settings.loudVolumeWarningPercent;

    if (threshold > 0 &&
        prevPercent < threshold &&
        targetPercent >= threshold) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('High Volume Warning'),
          content: Text(
            'Raise playback volume to $targetPercent%? '
            'Listening at high volume for long periods can affect your hearing.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }

    final error = await controller.updateVolume(clamped);
    _showErrorIfAny(error);
  }

  Future<void> _triggerLibraryScan(
    BuildContext context,
    SettingsController controller, {
    required bool forceFullRescan,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final isAlreadyRunning =
        ref.read(indexDirectoriesControllerProvider.notifier).isRunning;
    if (isAlreadyRunning) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('A scan is already in progress. Please wait.'),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          forceFullRescan
              ? 'Full rescan started. Check Library tab for progress.'
              : 'Incremental scan started. Check Library tab for progress.',
        ),
      ),
    );
    final error = await controller.forceLibraryRefresh(
      forceFullRescan: forceFullRescan,
    );
    if (error != null && context.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Library scan failed: $error'),
        ),
      );
    }
  }

  Future<void> _showBackupDialog(BuildContext context) async {
    if (_isBackupRunning) {
      return;
    }

    final destinationDirectory = await FilePicker.platform.getDirectoryPath();
    if (destinationDirectory == null || !context.mounted) {
      return;
    }

    bool includeCovers = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create Backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Destination: $destinationDirectory',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              const Text(
                'Includes your full local database (library, playlists, queues, '
                'and settings). Backups are tied to this device\'s file paths.',
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include Cover Art Cache'),
                subtitle: const Text(
                  'Optional. Covers can be re-extracted from your audio files '
                  'and may make the backup hundreds of MBs larger.',
                ),
                value: includeCovers,
                onChanged: (value) =>
                    setDialogState(() => includeCovers = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    await _runBackupWithLoadingDialog(
      context,
      includeCovers: includeCovers,
      destinationDirectory: destinationDirectory,
    );
  }

  Future<void> _runBackupWithLoadingDialog(
    BuildContext context, {
    required bool includeCovers,
    required String destinationDirectory,
  }) async {
    if (_isBackupRunning) {
      return;
    }
    _isBackupRunning = true;

    final progressNotifier = ValueNotifier<BackupProgress?>(null);
    var isFinished = false;

    final navigator = Navigator.of(context, rootNavigator: true);
    final loadingRoute = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BackupProgressDialog(
        progressListenable: progressNotifier,
        isRestore: false,
      ),
    );

    unawaited(navigator.push(loadingRoute));

    final Result<String, Failure> result;
    try {
      result = await ref.read(backupControllerProvider).createBackup(
            includeCovers: includeCovers,
            destinationDirectory: destinationDirectory,
            onProgress: (progress) {
              if (!isFinished) {
                progressNotifier.value = progress;
              }
            },
          );
    } finally {
      isFinished = true;
      if (loadingRoute.isActive) {
        navigator.removeRoute(loadingRoute);
      }
      progressNotifier.dispose();
      _isBackupRunning = false;
    }

    if (!context.mounted) {
      return;
    }

    result.when(
      ok: (backupPath) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved to: $backupPath')),
        );
      },
      err: (failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: ${failure.message}')),
        );
      },
    );
  }

  Future<void> _handleImportBackup(BuildContext context) async {
    if (_isBackupRunning) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    if (Platform.isAndroid) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Opening backup picker... Large backups may take a moment to load.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (Platform.isAndroid && context.mounted) {
      messenger.hideCurrentSnackBar();
    }

    final path = result?.files.single.path;
    if (path == null || !context.mounted) {
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: const Text(
          'This will overwrite your current library, playlists, and settings. '
          'The app will close after restoration.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Restore & Exit'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) {
      return;
    }

    await _runRestoreWithLoadingDialog(context, path: path);
  }

  Future<void> _runRestoreWithLoadingDialog(
    BuildContext context, {
    required String path,
  }) async {
    if (_isBackupRunning) {
      return;
    }
    _isBackupRunning = true;

    final progressNotifier = ValueNotifier<BackupProgress?>(null);
    var isFinished = false;

    final navigator = Navigator.of(context, rootNavigator: true);
    final loadingRoute = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BackupProgressDialog(
        progressListenable: progressNotifier,
        isRestore: true,
      ),
    );

    unawaited(navigator.push(loadingRoute));

    final Result<void, Failure> result;
    try {
      result = await ref.read(backupControllerProvider).restoreBackup(
        path,
        onProgress: (progress) {
          if (!isFinished) {
            progressNotifier.value = progress;
          }
        },
      );
    } finally {
      isFinished = true;
      if (loadingRoute.isActive) {
        navigator.removeRoute(loadingRoute);
      }
      progressNotifier.dispose();
      _isBackupRunning = false;
    }

    if (!context.mounted) {
      return;
    }

    switch (result) {
      case Ok():
        await SystemNavigator.pop();
        exit(0);
      case Err(:final error):
        if (error is BackupRestoreFailure && error.requiresRestart) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogCtx) => PopScope(
              canPop: false,
              child: AlertDialog(
                title: const Text('Restore Failed'),
                content: Text(error.message),
                actions: [
                  FilledButton(
                    onPressed: () async {
                      Navigator.pop(dialogCtx);
                      await SystemNavigator.pop();
                      exit(0);
                    },
                    child: const Text('Close App'),
                  ),
                ],
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.message)),
          );
        }
    }
  }

  Future<void> _showAboutAndCreditsDialog(
    BuildContext context,
    String? versionLabel,
  ) async {
    final displayVersion = versionLabel ?? 'Unknown';
    final openLicenses = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('About Nexo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nexo Music Player\nVersion $displayVersion',
                style: Theme.of(dialogCtx).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              const Text(
                '100% offline local music player built for lightweight '
                'Android, Linux, and Windows hardware. No telemetry, '
                'no tracking, no cloud accounts.',
              ),
              const SizedBox(height: 16),
              const Text(
                'License',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'GNU General Public License v3.0 (GPLv3)\n'
                'Copyright (c) Jesús Piña (YisusPineapple)',
              ),
              const SizedBox(height: 12),
              const Text(
                'Source Code',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const SelectableText('https://github.com/YisusPineapple/Nexo'),
              const SizedBox(height: 12),
              const Text(
                'Key Credits',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                '• Outfit font — SIL Open Font License 1.1\n'
                '• Phosphor Icons — MIT License\n'
                '• audio_metadata_reader, drift, sqlite3, just_audio, '
                'audio_service, media_kit, flutter_riverpod',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Open-Source Licenses'),
          ),
        ],
      ),
    );

    if (openLicenses == true && context.mounted) {
      _ensureNexoLicensesRegistered();
      showLicensePage(
        context: context,
        applicationName: 'Nexo',
        applicationVersion: versionLabel,
        applicationLegalese:
            'Licensed under GPLv3.\nCopyright (c) Jesús Piña (YisusPineapple)',
      );
    }
  }

  String _getCrossfadeLabel(CrossfadeMode mode) {
    switch (mode) {
      case CrossfadeMode.disabled:
        return 'DISABLED';
      case CrossfadeMode.fixed:
        return 'MANUAL';
      case CrossfadeMode.intelligent:
        return 'AUTO';
      case CrossfadeMode.autoMix:
        return 'AUTOMIX';
    }
  }

  String _notificationActionLabel(NotificationAction action) {
    switch (action) {
      case NotificationAction.none:
        return 'NONE';
      case NotificationAction.like:
        return 'LIKE';
      case NotificationAction.dislike:
        return 'DISLIKE';
      case NotificationAction.shuffle:
        return 'SHUFFLE';
      case NotificationAction.repeat:
        return 'REPEAT';
      case NotificationAction.close:
        return 'CLOSE';
    }
  }

  String _replayGainModeLabel(ReplayGainMode mode) {
    switch (mode) {
      case ReplayGainMode.off:
        return 'OFF';
      case ReplayGainMode.track:
        return 'TRACK';
      case ReplayGainMode.album:
        return 'ALBUM';
    }
  }

  int _snapPlayLogPercent(double value) {
    if (value <= 2.5) {
      return 1;
    }
    return ((value / 5).round() * 5).clamp(5, 100);
  }

  int _snapPlayLogMaxCapSeconds(double value) {
    const step = AppPreferences.playLogMaxCapSecondsStep;
    return ((value / step).round() * step).clamp(
      AppPreferences.minPlayLogMaxCapSeconds,
      AppPreferences.maxPlayLogMaxCapSeconds,
    );
  }

  String _formatPlayLogMaxCapLabel(int seconds) {
    if (seconds <= 0) {
      return 'Long-Track Cap: No cap';
    }
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    if (mins == 0) {
      return 'Long-Track Cap: ${secs}s';
    }
    if (secs == 0) {
      return 'Long-Track Cap: $mins min';
    }
    return 'Long-Track Cap: ${mins}m ${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(playbackSettingsProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final versionAsync = ref.watch(appVersionProvider);
    final versionLabel = versionAsync.valueOrNull?.displayLabel;
    final theme = Theme.of(context);

    final isEco = prefs.performanceProfile == PerformanceProfile.eco;
    final maxCrossfadeSeconds = isEco ? 4.0 : 12.0;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      body: settingsAsync.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        data: (settings) {
          final controller = ref.read(settingsControllerProvider);

          CrossfadeMode effectiveMode = settings.crossfade.mode;
          if (effectiveMode == CrossfadeMode.autoMix) {
            effectiveMode = CrossfadeMode.intelligent;
          }

          final persistedCrossfadeSec = settings.crossfade.duration.inSeconds
              .toDouble()
              .clamp(0.0, maxCrossfadeSeconds);
          final persistedSpeed = settings.speed.multiplier.clamp(0.5, 2.0);
          final volumeStep = settings.fineVolumeControl ? 0.01 : 0.05;
          final persistedPlayPercent =
              prefs.playLogThresholdPercent.toDouble().clamp(
                    AppPreferences.minPlayLogThresholdPercent.toDouble(),
                    AppPreferences.maxPlayLogThresholdPercent.toDouble(),
                  );
          final persistedMaxCapSeconds =
              prefs.playLogMaxCapSeconds.toDouble().clamp(
                    AppPreferences.minPlayLogMaxCapSeconds.toDouble(),
                    AppPreferences.maxPlayLogMaxCapSeconds.toDouble(),
                  );

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              _SettingsGroup(
                title: 'Audio Engine',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.slidersHorizontal),
                    title: const Text('Equalizer'),
                    subtitle: const Text('10-band EQ (UI preview)'),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () {
                      unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const EqualizerScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.waveSine),
                    title: const Text('Crossfade Mode'),
                    subtitle: Text(_getCrossfadeLabel(effectiveMode)),
                    trailing: DropdownButton<CrossfadeMode>(
                      value: effectiveMode,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: const [
                        CrossfadeMode.disabled,
                        CrossfadeMode.fixed,
                        CrossfadeMode.intelligent,
                      ]
                          .map((mode) => DropdownMenuItem(
                                value: mode,
                                child: Text(_getCrossfadeLabel(mode)),
                              ))
                          .toList(),
                      onChanged: (mode) {
                        if (mode != null) {
                          unawaited(
                            controller
                                .updateCrossfade(
                                  mode,
                                  settings.crossfade.duration,
                                  isAutoDuration:
                                      mode == CrossfadeMode.intelligent,
                                )
                                .then(_showErrorIfAny),
                          );
                        }
                      },
                    ),
                  ),
                  if (effectiveMode == CrossfadeMode.fixed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(56, 0, 16, 16),
                      child: _SmoothSliderControl(
                        key: ValueKey(
                            'crossfade_${maxCrossfadeSeconds.toInt()}'),
                        value: persistedCrossfadeSec,
                        min: 0.0,
                        max: maxCrossfadeSeconds,
                        labelBuilder: (val) =>
                            'Crossfade Duration: ${val.round()}s'
                            '${isEco ? ' (Eco Limit: 4s)' : ''}',
                        snapValue: (val) => val.round().toDouble(),
                        onCommit: (val) async {
                          final error = await controller.updateCrossfade(
                            CrossfadeMode.fixed,
                            Duration(seconds: val.round()),
                            isAutoDuration: false,
                          );
                          _showErrorIfAny(error);
                        },
                      ),
                    ),
                  if (effectiveMode == CrossfadeMode.intelligent)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(56, 0, 16, 16),
                      child: Text(
                        isEco
                            ? 'The system automatically calculates the optimal '
                                'duration based on silence (capped at 4s in Eco mode).'
                            : 'The system will automatically choose the optimal '
                                'duration based on silence.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  const _GroupDivider(),
                  const ListTile(
                    leading: Icon(PhosphorIconsRegular.gauge),
                    title: Text('Playback Speed'),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
                    child: _SmoothSliderControl(
                      key: const ValueKey('playback_speed_slider'),
                      value: persistedSpeed,
                      min: 0.5,
                      max: 2.0,
                      labelBuilder: (val) => '${val.toStringAsFixed(2)}x',
                      snapValue: (val) => (val * 10).round() / 10.0,
                      onCommit: (val) async {
                        final error = await controller.updateSpeed(
                          val,
                          settings.speed.pitchCorrectionEnabled,
                        );
                        _showErrorIfAny(error);
                      },
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.only(left: 56, right: 16),
                    title: const Text('Pitch Correction'),
                    subtitle: const Text(
                      'Keep original pitch when changing speed',
                    ),
                    value: settings.speed.pitchCorrectionEnabled,
                    onChanged: (val) => unawaited(
                      controller
                          .updateSpeed(persistedSpeed, val)
                          .then(_showErrorIfAny),
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    title: const Text('Volume'),
                    subtitle: Text(
                      '${(settings.volume * 100).round()}% '
                      '(${settings.fineVolumeControl ? '1%' : '5%'} steps)',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.minus,
                            size: 16,
                          ),
                          tooltip: 'Decrease volume',
                          onPressed: () => unawaited(
                            _applyVolumeWithWarning(
                              context: context,
                              controller: controller,
                              settings: settings,
                              targetVolume: settings.volume - volumeStep,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.plus,
                            size: 16,
                          ),
                          tooltip: 'Increase volume',
                          onPressed: () => unawaited(
                            _applyVolumeWithWarning(
                              context: context,
                              controller: controller,
                              settings: settings,
                              targetVolume: settings.volume + volumeStep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
                    child: _SmoothSliderControl(
                      key: ValueKey(
                          'volume_slider_${settings.fineVolumeControl}'),
                      value: settings.volume.clamp(
                        PlaybackSettings.minVolume,
                        PlaybackSettings.maxVolume,
                      ),
                      min: PlaybackSettings.minVolume,
                      max: PlaybackSettings.maxVolume,
                      labelBuilder: (val) =>
                          'Output Level: ${(val * 100).round()}%',
                      snapValue: (val) =>
                          ((val / volumeStep).round() * volumeStep).clamp(
                        PlaybackSettings.minVolume,
                        PlaybackSettings.maxVolume,
                      ),
                      onCommit: (val) => _applyVolumeWithWarning(
                        context: context,
                        controller: controller,
                        settings: settings,
                        targetVolume: val,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.only(left: 56, right: 16),
                    title: const Text('Fine Volume Control'),
                    subtitle: const Text('Use 1% increments instead of 5%'),
                    value: settings.fineVolumeControl,
                    onChanged: (val) => unawaited(
                      controller
                          .toggleFineVolumeControl(val)
                          .then(_showErrorIfAny),
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 56, right: 16),
                    title: const Text('Confirm Loud Volume'),
                    subtitle: const Text('Prompt before raising above limit'),
                    trailing: DropdownButton<int>(
                      value: PlaybackSettings.loudWarningOptions
                              .contains(settings.loudVolumeWarningPercent)
                          ? settings.loudVolumeWarningPercent
                          : 0,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: PlaybackSettings.loudWarningOptions
                          .map((pct) => DropdownMenuItem(
                                value: pct,
                                child: Text(pct == 0 ? 'OFF' : '$pct%'),
                              ))
                          .toList(),
                      onChanged: (pct) {
                        if (pct != null) {
                          unawaited(
                            controller
                                .updateLoudVolumeWarningPercent(pct)
                                .then(_showErrorIfAny),
                          );
                        }
                      },
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    title: const Text('ReplayGain Mode'),
                    subtitle: Text(
                      _replayGainModeLabel(settings.replayGain.mode),
                    ),
                    trailing: DropdownButton<ReplayGainMode>(
                      value: settings.replayGain.mode,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: ReplayGainMode.values
                          .map((mode) => DropdownMenuItem(
                                value: mode,
                                child: Text(_replayGainModeLabel(mode)),
                              ))
                          .toList(),
                      onChanged: (mode) {
                        if (mode != null) {
                          unawaited(
                            controller
                                .updateReplayGain(mode: mode)
                                .then(_showErrorIfAny),
                          );
                        }
                      },
                    ),
                  ),
                  if (settings.replayGain.mode != ReplayGainMode.off) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
                      child: _SmoothSliderControl(
                        key: const ValueKey('replay_gain_preamp_slider'),
                        value: settings.replayGain.preAmpDb.clamp(
                          ReplayGainConfig.minPreAmpDb,
                          ReplayGainConfig.maxPreAmpDb,
                        ),
                        min: ReplayGainConfig.minPreAmpDb,
                        max: ReplayGainConfig.maxPreAmpDb,
                        labelBuilder: (val) =>
                            'Pre-Amp: ${val >= 0 ? '+' : ''}${val.toStringAsFixed(1)} dB',
                        snapValue: (val) => (val * 2).round() / 2.0,
                        onCommit: (val) async {
                          final error =
                              await controller.updateReplayGain(preAmpDb: val);
                          _showErrorIfAny(error);
                        },
                      ),
                    ),
                    SwitchListTile(
                      contentPadding:
                          const EdgeInsets.only(left: 56, right: 16),
                      title: const Text('Prevent Clipping'),
                      subtitle: const Text(
                        'Caps gain at 100% (Android always caps linear output at 100%; '
                        'desktop allows up to 150% when off)',
                      ),
                      value: settings.replayGain.preventClipping,
                      onChanged: (val) => unawaited(
                        controller
                            .updateReplayGain(preventClipping: val)
                            .then(_showErrorIfAny),
                      ),
                    ),
                  ],
                ],
              ),
              _SettingsGroup(
                title: 'Lyrics & Display',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.textAlignCenter),
                    title: const Text('Lyrics Alignment'),
                    trailing: DropdownButton<LyricsAlignment>(
                      value: prefs.lyricsAlignment,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: LyricsAlignment.values
                          .map((align) => DropdownMenuItem(
                                value: align,
                                child: Text(align.name.toUpperCase()),
                              ))
                          .toList(),
                      onChanged: (align) {
                        if (align != null) {
                          unawaited(
                            ref
                                .read(appPreferencesProvider.notifier)
                                .updateLyricsAlignment(align),
                          );
                        }
                      },
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.textT),
                    title: const Text('Lyrics Font Size'),
                    trailing: DropdownButton<LyricsFontSize>(
                      value: prefs.lyricsFontSize,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: LyricsFontSize.values
                          .map((size) => DropdownMenuItem(
                                value: size,
                                child: Text(size.name.toUpperCase()),
                              ))
                          .toList(),
                      onChanged: (size) {
                        if (size != null) {
                          unawaited(
                            ref
                                .read(appPreferencesProvider.notifier)
                                .updateLyricsFontSize(size),
                          );
                        }
                      },
                    ),
                  ),
                  const _GroupDivider(),
                  SwitchListTile(
                    secondary: const Icon(PhosphorIconsRegular.sparkle),
                    title: const Text('3D Depth & Blur Effect'),
                    subtitle: const Text(
                      'Blurs inactive lyric lines (heavy on older GPUs; '
                      'disabled in Eco mode)',
                    ),
                    value: prefs.lyricsBlurEnabled,
                    onChanged: (val) => unawaited(
                      ref
                          .read(appPreferencesProvider.notifier)
                          .toggleLyricsBlur(val),
                    ),
                  ),
                  const _GroupDivider(),
                  SwitchListTile(
                    secondary: const Icon(PhosphorIconsRegular.textAa),
                    title: const Text('Word-by-Word Sync'),
                    subtitle: const Text(
                      'Highlights individual syllables when available in Enhanced LRC',
                    ),
                    value: prefs.lyricsHighlightWords,
                    onChanged: (val) => unawaited(
                      ref
                          .read(appPreferencesProvider.notifier)
                          .toggleLyricsHighlightWords(val),
                    ),
                  ),
                ],
              ),
              _SettingsGroup(
                title: 'Library & Data',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.folderNotchMinus),
                    title: const Text('Manage Folders'),
                    subtitle: const Text(
                      'Add music folders or exclude directories',
                    ),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () {
                      unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FolderManagementScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                  const _GroupDivider(),
                  const ListTile(
                    leading: Icon(PhosphorIconsRegular.clock),
                    title: Text('For You Play History'),
                    subtitle: Text(
                      'Tracks under 30s always count on completion',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
                    child: _SmoothSliderControl(
                      key: const ValueKey('play_log_threshold_percent_slider'),
                      value: persistedPlayPercent,
                      min: AppPreferences.minPlayLogThresholdPercent.toDouble(),
                      max: AppPreferences.maxPlayLogThresholdPercent.toDouble(),
                      labelBuilder: (val) {
                        final pct = _snapPlayLogPercent(val);
                        return pct >= 100
                            ? 'Play Threshold: 100% (Completion only)'
                            : 'Play Threshold: $pct%';
                      },
                      snapValue: (val) => _snapPlayLogPercent(val).toDouble(),
                      onCommit: (val) => ref
                          .read(appPreferencesProvider.notifier)
                          .updatePlayLogThresholdPercent(
                            _snapPlayLogPercent(val),
                          ),
                    ),
                  ),
                  if (prefs.playLogThresholdPercent < 100)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(56, 0, 16, 16),
                      child: _SmoothSliderControl(
                        key: const ValueKey('play_log_max_cap_seconds_slider'),
                        value: persistedMaxCapSeconds,
                        min: AppPreferences.minPlayLogMaxCapSeconds.toDouble(),
                        max: AppPreferences.maxPlayLogMaxCapSeconds.toDouble(),
                        labelBuilder: (val) => _formatPlayLogMaxCapLabel(
                          _snapPlayLogMaxCapSeconds(val),
                        ),
                        snapValue: (val) =>
                            _snapPlayLogMaxCapSeconds(val).toDouble(),
                        onCommit: (val) => ref
                            .read(appPreferencesProvider.notifier)
                            .updatePlayLogMaxCapSeconds(
                              _snapPlayLogMaxCapSeconds(val),
                            ),
                      ),
                    ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.arrowsClockwise),
                    title: const Text('Scan for New & Changed Files'),
                    subtitle: const Text(
                      'Fast incremental scan for added or modified tracks',
                    ),
                    onTap: () => unawaited(
                      _triggerLibraryScan(
                        context,
                        controller,
                        forceFullRescan: false,
                      ),
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.magnifyingGlass),
                    title: const Text('Force Full Library Rescan'),
                    subtitle: const Text(
                      'Re-read all audio tags across indexed folders',
                    ),
                    onTap: () => unawaited(
                      _triggerLibraryScan(
                        context,
                        controller,
                        forceFullRescan: true,
                      ),
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.export),
                    title: const Text('Export Backup'),
                    subtitle: const Text(
                      'Back up your local database (library, playlists, settings) '
                      'and optional covers',
                    ),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () => unawaited(_showBackupDialog(context)),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.downloadSimple),
                    title: const Text('Restore Backup'),
                    subtitle: const Text(
                      'Restore from a previously exported backup',
                    ),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () => unawaited(_handleImportBackup(context)),
                  ),
                ],
              ),
              _SettingsGroup(
                title: 'Appearance & Performance',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.palette),
                    title: const Text('Theme'),
                    trailing: DropdownButton<AppThemeMode>(
                      value: prefs.themeMode,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: AppThemeMode.values
                          .map((mode) => DropdownMenuItem(
                                value: mode,
                                child: Text(mode.name),
                              ))
                          .toList(),
                      onChanged: (mode) {
                        if (mode != null) {
                          unawaited(
                            ref
                                .read(appPreferencesProvider.notifier)
                                .updateTheme(mode),
                          );
                        }
                      },
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.cpu),
                    title: const Text('Performance Profile'),
                    trailing: DropdownButton<PerformanceProfile>(
                      value: prefs.performanceProfile,
                      underline: const SizedBox(),
                      icon:
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                      items: PerformanceProfile.values
                          .map((profile) => DropdownMenuItem(
                                value: profile,
                                child: Text(profile.name),
                              ))
                          .toList(),
                      onChanged: (profile) {
                        if (profile != null) {
                          unawaited(
                            ref
                                .read(appPreferencesProvider.notifier)
                                .updateProfile(profile),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Restart the app to fully apply RAM limits.',
                              ),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const _GroupDivider(),
                  SwitchListTile(
                    secondary: const Icon(PhosphorIconsRegular.textAa),
                    title: const Text('Use System Font'),
                    subtitle: const Text(
                      'Saves RAM by using native OS font instead of custom Outfit font',
                    ),
                    value: prefs.useSystemFont,
                    onChanged: (val) => unawaited(
                      ref
                          .read(appPreferencesProvider.notifier)
                          .toggleSystemFont(val),
                    ),
                  ),
                ],
              ),
              if (Platform.isAndroid)
                _SettingsGroup(
                  title: 'Notification Controls',
                  children: [
                    ListTile(
                      title: const Text('Left Button'),
                      subtitle: const Text('Outer left slot beside Previous'),
                      trailing: DropdownButton<NotificationAction>(
                        value: prefs.notificationLeftAction,
                        underline: const SizedBox(),
                        icon: const Icon(
                          PhosphorIconsRegular.caretDown,
                          size: 16,
                        ),
                        items: NotificationAction.values
                            .map((action) => DropdownMenuItem(
                                  value: action,
                                  child: Text(_notificationActionLabel(action)),
                                ))
                            .toList(),
                        onChanged: (action) {
                          if (action != null) {
                            unawaited(
                              ref
                                  .read(appPreferencesProvider.notifier)
                                  .updateNotificationLeftAction(action),
                            );
                          }
                        },
                      ),
                    ),
                    const _GroupDivider(),
                    ListTile(
                      title: const Text('Right Button'),
                      subtitle: const Text('Outer right slot beside Next'),
                      trailing: DropdownButton<NotificationAction>(
                        value: prefs.notificationRightAction,
                        underline: const SizedBox(),
                        icon: const Icon(
                          PhosphorIconsRegular.caretDown,
                          size: 16,
                        ),
                        items: NotificationAction.values
                            .map((action) => DropdownMenuItem(
                                  value: action,
                                  child: Text(_notificationActionLabel(action)),
                                ))
                            .toList(),
                        onChanged: (action) {
                          if (action != null) {
                            unawaited(
                              ref
                                  .read(appPreferencesProvider.notifier)
                                  .updateNotificationRightAction(action),
                            );
                          }
                        },
                      ),
                    ),
                    const _GroupDivider(),
                    SwitchListTile(
                      title: const Text('Stop When Cleared from Recents'),
                      subtitle: const Text(
                        'Stops playback if Nexo is swiped away from recent apps '
                        '(off keeps playing in background)',
                      ),
                      value: prefs.stopOnTaskRemoved,
                      onChanged: (val) => unawaited(
                        ref
                            .read(appPreferencesProvider.notifier)
                            .toggleStopOnTaskRemoved(val),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Text(
                        'Android MediaStyle supports up to 2 extra buttons beside '
                        'Previous, Play/Pause, and Next. Picking the same action '
                        'for both sides swaps them automatically.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              if (Platform.isLinux || Platform.isWindows)
                _SettingsGroup(
                  title: 'Desktop Controls',
                  children: [
                    SwitchListTile(
                      title: const Text('Minimize to Tray on Close'),
                      subtitle: const Text(
                        'Keeps music playing in the background when closing the '
                        'window; quit from the system tray menu',
                      ),
                      value: prefs.minimizeToTrayOnClose,
                      onChanged: (val) => unawaited(
                        ref
                            .read(appPreferencesProvider.notifier)
                            .toggleMinimizeToTrayOnClose(val),
                      ),
                    ),
                  ],
                ),
              if (Platform.isLinux || Platform.isWindows)
                _SettingsGroup(
                  title: 'Keyboard Shortcuts',
                  children: [
                    for (var i = 0;
                        i < desktopShortcutBindings.length;
                        i++) ...[
                      if (i > 0) const _GroupDivider(),
                      ListTile(
                        title: Text(desktopShortcutBindings[i].action),
                        trailing: Text(
                          desktopShortcutBindings[i].keyLabel,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ],
                  ],
                ),
              _SettingsGroup(
                title: 'System & Permissions',
                children: [
                  if (Platform.isAndroid) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Text(
                        'If the player notification does not appear, your device '
                        'manufacturer (like Tecno, Xiaomi, or Oppo) might be '
                        'restricting background execution.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(PhosphorIconsRegular.batteryWarning),
                      title: const Text('Disable Battery Restrictions'),
                      trailing:
                          const Icon(PhosphorIconsRegular.caretRight, size: 16),
                      onTap: () async {
                        final success = await controller
                            .requestBatteryOptimizationExemption();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? 'Exemption granted'
                                    : 'Exemption denied or already granted',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const _GroupDivider(),
                    ListTile(
                      leading: const Icon(PhosphorIconsRegular.rocketLaunch),
                      title: const Text('Open Autostart Settings'),
                      subtitle:
                          const Text('Allow Nexo to run in the background'),
                      trailing: const Icon(
                        PhosphorIconsRegular.arrowSquareOut,
                        size: 16,
                      ),
                      onTap: () async {
                        final success =
                            await controller.openAutostartSettings();
                        if (!success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not open Autostart settings automatically.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const _GroupDivider(),
                  ],
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.bellRinging),
                    title: const Text('Notification Access'),
                    subtitle: const Text(
                      'Configure lockscreen & playback controls in Android settings',
                    ),
                    trailing: const Icon(
                      PhosphorIconsRegular.arrowSquareOut,
                      size: 16,
                    ),
                    onTap: () async {
                      await openAppSettings();
                    },
                  ),
                ],
              ),
              _SettingsGroup(
                title: 'Advanced & Developer',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.info),
                    title: const Text('Notification Diagnostics'),
                    subtitle: const Text(
                      'Check the real notification state without ADB',
                    ),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () {
                      unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const NotificationDiagnosticsScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.broom),
                    title: const Text('Clear Cover Art Cache'),
                    subtitle: const Text(
                      'Frees up storage space. Covers will be re-extracted on next scan.',
                    ),
                    onTap: () async {
                      final error = await controller.clearCoverArtCache();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error ?? 'Cover art cache cleared.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.bug),
                    title: const Text('Copy Crash Log'),
                    subtitle: const Text(
                      'Copy the offline error log to clipboard',
                    ),
                    onTap: () async {
                      final log = await CrashLogger.readLog();
                      await Clipboard.setData(ClipboardData(text: log));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Crash log copied to clipboard.'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              _SettingsGroup(
                title: 'About & Legal',
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.scales),
                    title: const Text('About & Credits'),
                    subtitle:
                        const Text('GPLv3 license, source code & credits'),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () => unawaited(
                      _showAboutAndCreditsDialog(context, versionLabel),
                    ),
                  ),
                  const _GroupDivider(),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.fileText),
                    title: const Text('Open-Source Licenses'),
                    subtitle: const Text(
                      'Third-party package and asset licenses',
                    ),
                    trailing:
                        const Icon(PhosphorIconsRegular.caretRight, size: 16),
                    onTap: () {
                      _ensureNexoLicensesRegistered();
                      showLicensePage(
                        context: context,
                        applicationName: 'Nexo',
                        applicationVersion: versionLabel,
                        applicationLegalese:
                            'Licensed under GPLv3.\nCopyright (c) Jesús Piña (YisusPineapple)',
                      );
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Center(
                  child: Text(
                    versionLabel != null
                        ? 'Nexo Music Player\nVersion $versionLabel • GPLv3'
                        : 'Nexo Music Player • GPLv3',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _BackupProgressDialog extends StatelessWidget {
  const _BackupProgressDialog({
    required this.progressListenable,
    required this.isRestore,
  });

  final ValueListenable<BackupProgress?> progressListenable;
  final bool isRestore;

  String _stageLabel(BackupProgress? progress) {
    if (progress == null) {
      return isRestore ? 'Restoring backup...' : 'Creating backup...';
    }
    switch (progress.stage) {
      case BackupStage.preparingSnapshot:
        return 'Creating database snapshot...';
      case BackupStage.archiving:
        return 'Archiving files...';
      case BackupStage.finalizingArchive:
        return 'Finalizing archive...';
      case BackupStage.readingArchive:
        return 'Reading backup archive...';
      case BackupStage.extracting:
        return 'Extracting files...';
      case BackupStage.validatingDatabase:
        return 'Validating database integrity...';
      case BackupStage.applyingBackup:
        return 'Applying backup...';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: RepaintBoundary(
          child: ValueListenableBuilder<BackupProgress?>(
            valueListenable: progressListenable,
            builder: (context, progress, _) {
              final hasCount = progress != null && progress.total > 0;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(value: progress?.fraction),
                  const SizedBox(height: 16),
                  Text(
                    _stageLabel(progress),
                    textAlign: TextAlign.center,
                  ),
                  if (hasCount) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${progress.completed} / ${progress.total}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (!isRestore) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'This may take a few minutes if cover art cache is included.',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Isolated continuous slider widget backed by a [ValueNotifier] inside a
/// [RepaintBoundary] so dragging tracks the pointer 1:1 without rebuilding the
/// entire [SettingsScreen] list or triggering discrete M3 tooltip animations.
class _SmoothSliderControl extends StatefulWidget {
  const _SmoothSliderControl({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.labelBuilder,
    required this.onCommit,
    this.snapValue,
  });

  final double value;
  final double min;
  final double max;
  final String Function(double value) labelBuilder;
  final Future<void> Function(double value) onCommit;
  final double Function(double value)? snapValue;

  @override
  State<_SmoothSliderControl> createState() => _SmoothSliderControlState();
}

class _SmoothSliderControlState extends State<_SmoothSliderControl> {
  final ValueNotifier<double?> _dragValue = ValueNotifier<double?>(null);

  @override
  void dispose() {
    _dragValue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<double?>(
        valueListenable: _dragValue,
        builder: (context, dragVal, _) {
          final current =
              (dragVal ?? widget.value).clamp(widget.min, widget.max);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.labelBuilder(current)),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 16),
                ),
                child: Slider(
                  value: current,
                  min: widget.min,
                  max: widget.max,
                  onChangeStart: (val) {
                    _dragValue.value = val;
                  },
                  onChanged: (val) {
                    _dragValue.value = val;
                  },
                  onChangeEnd: (val) async {
                    final snapped = widget.snapValue?.call(val) ?? val;
                    _dragValue.value = snapped;
                    await widget.onCommit(snapped);
                    if (mounted) {
                      _dragValue.value = null;
                    }
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, bottom: 8.0),
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color:
          Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }
}
