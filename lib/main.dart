import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'core/utils/crash_logger.dart';
import 'core/utils/performance_monitor.dart';
import 'data/audio/nexo_audio_handler.dart';
import 'data/audio/nexo_mpris_service.dart';
import 'data/local/app_database.dart';
import 'data/repositories/app_preferences_repository_impl.dart';
import 'data/repositories/library_folder_repository_impl.dart';
import 'data/repositories/song_repository_impl.dart';
import 'domain/entities/app_preferences.dart';
import 'domain/entities/audio_format.dart';
import 'domain/entities/item_interaction.dart';
import 'domain/repositories/song_repository.dart';
import 'presentation/providers/app_preferences_provider.dart';
import 'presentation/providers/playback_providers.dart';
import 'presentation/providers/repository_providers.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/screens/onboarding_screen.dart';
import 'presentation/services/desktop_tray_service.dart';
import 'presentation/theme/app_theme.dart';
import 'presentation/widgets/desktop_playback_shortcuts.dart';

void applyImageCacheLimit(PerformanceProfile profile) {
  final cache = PaintingBinding.instance.imageCache;
  if (profile == PerformanceProfile.eco) {
    cache.maximumSizeBytes = 15 * 1024 * 1024;
    cache.maximumSize = 150;
  } else {
    cache.maximumSizeBytes =
        Platform.isAndroid ? 25 * 1024 * 1024 : 40 * 1024 * 1024;
    cache.maximumSize = Platform.isAndroid ? 250 : 400;
  }
}

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    final supportDir = await getApplicationSupportDirectory();

    // Initialize offline crash reporting
    CrashLogger.init(supportDir.path);

    // Local audio playback does not need 32 MB per mpv instance; 4 MB cuts
    // ~56 MB of idle/playback demuxer buffer overhead across dual players.
    JustAudioMediaKit.bufferSize = 4 * 1024 * 1024;
    JustAudioMediaKit.ensureInitialized(
      linux: true,
      windows: true,
      android: false,
      iOS: false,
      macOS: false,
    );

    final dbFile = File(p.join(supportDir.path, 'nexo.sqlite'));
    final coverArtDir = p.join(supportDir.path, 'covers');

    final database = AppDatabase(openConnection(dbFile));

    final prefsRepo = AppPreferencesRepositoryImpl(database);
    final prefsResult = await prefsRepo.getPreferences();
    final initialPrefs = prefsResult.valueOrNull ?? AppPreferences.defaults;

    await _purgeLegacyCoverCacheOnce(
      coverArtDir: coverArtDir,
      supportDir: supportDir.path,
    );

    final libraryFolderRepo = LibraryFolderRepositoryImpl(database);
    final songRepo = SongRepositoryImpl(
      database,
      coverArtCacheDirectory: coverArtDir,
      libraryFolderRepository: libraryFolderRepo,
    )..setPerformanceProfile(initialPrefs.performanceProfile);
    unawaited(_recoverT9MetadataOnce(
      songRepository: songRepo,
      supportDir: supportDir.path,
    ));

    applyImageCacheLimit(initialPrefs.performanceProfile);

    PerformanceMonitor.start();

    final NexoAudioHandler audioHandler;
    NexoMprisService? mprisService;
    DesktopTrayService? desktopTrayService;

    if (Platform.isAndroid || Platform.isIOS) {
      audioHandler = await AudioService.init(
        builder: () => NexoAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'io.github.yisus.nexo.channel.audio.v7',
          androidNotificationChannelName: 'Nexo Music Playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );

      audioHandler.setNotificationPreferences(initialPrefs);
      audioHandler.init();
      if (Platform.isAndroid) {
        await _configureAndroidAudioCapabilities(audioHandler);
      }
    } else if (Platform.isWindows) {
      NexoAudioHandler handler;
      try {
        handler = await AudioService.init(
          builder: () => NexoAudioHandler(),
          config: const AudioServiceConfig(
            androidNotificationChannelId:
                'io.github.yisus.nexo.channel.audio.v7',
            androidNotificationChannelName: 'Nexo Music Playback',
            androidNotificationOngoing: true,
            androidStopForegroundOnPause: true,
          ),
        );
      } catch (e) {
        CrashLogger.logEvent(
          'audio.desktop_media_init_failed',
          'Falling back to in-process audio handler (${e.runtimeType}): $e',
        );
        handler = NexoAudioHandler();
      }
      audioHandler = handler;
      audioHandler.setNotificationPreferences(initialPrefs);
      audioHandler.init();
    } else if (Platform.isLinux) {
      audioHandler = NexoAudioHandler();
      audioHandler.setNotificationPreferences(initialPrefs);
      audioHandler.init();

      final mpris = NexoMprisService(audioHandler);
      try {
        await mpris.start();
        mprisService = mpris;
      } catch (e) {
        CrashLogger.logEvent(
          'audio.mpris_init_failed',
          'MPRIS disabled (${e.runtimeType}): $e',
        );
      }
    } else {
      audioHandler = NexoAudioHandler();
      audioHandler.setNotificationPreferences(initialPrefs);
      audioHandler.init();
    }

    if (Platform.isLinux || Platform.isWindows) {
      final tray = DesktopTrayService();
      await tray.init(
        minimizeToTrayOnClose: initialPrefs.minimizeToTrayOnClose,
        playingStream: audioHandler.playingStream,
        titleStream: audioHandler.mediaItem.map((item) => item?.title),
        onPlayPause: () {
          if (audioHandler.playbackState.value.playing) {
            unawaited(audioHandler.pause());
          } else {
            unawaited(audioHandler.play());
          }
        },
        onNext: () => unawaited(audioHandler.skipToNext()),
        onPrevious: () => unawaited(audioHandler.skipToPrevious()),
        onBeforeQuit: () async {
          await mprisService?.dispose();
          await audioHandler.dispose();
        },
      );
      if (mprisService != null) {
        mprisService.onRaise = () => unawaited(tray.showWindow());
        mprisService.onQuit = () => unawaited(tray.quitApp());
        mprisService.onStop = () {
          if (audioHandler.onCloseRequested != null) {
            audioHandler.onCloseRequested!.call();
          } else {
            unawaited(audioHandler.stop());
          }
        };
      }
      desktopTrayService = tray;
    }

    runApp(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          appSupportDirectoryProvider.overrideWithValue(supportDir.path),
          coverArtCacheDirectoryProvider.overrideWithValue(coverArtDir),
          audioHandlerProvider.overrideWithValue(audioHandler),
          songRepositoryProvider.overrideWithValue(songRepo),
          appPreferencesProvider
              .overrideWith(() => AppPreferencesNotifier(initialPrefs)),
        ],
        child: NexoApp(desktopTrayService: desktopTrayService),
      ),
    );
  } catch (e, stackTrace) {
    runApp(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Text(
                'FATAL INITIALIZATION ERROR:\n\n$e\n\n$stackTrace',
                style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 14,
                    fontFamily: 'monospace'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _configureAndroidAudioCapabilities(
  NexoAudioHandler audioHandler,
) async {
  const channel = MethodChannel('io.github.yisus.nexo/audio_capabilities');
  try {
    final raw = await channel.invokeMethod<List<Object?>>(
      'getUnsupportedAudioFormats',
    );
    if (raw == null) {
      return;
    }
    final unsupported = <AudioFormat>{};
    for (final item in raw) {
      if (item is String) {
        for (final format in AudioFormat.values) {
          if (format.name == item) {
            unsupported.add(format);
          }
        }
      }
    }
    audioHandler.setUnsupportedFormats(unsupported);

    audioHandler.setCompatibilityChecker((filePath, format) async {
      try {
        final supported = await channel.invokeMethod<bool>(
          'isAudioTrackSupported',
          {'path': filePath},
        );
        return supported ?? true;
      } catch (_) {
        return true;
      }
    });

    CrashLogger.logEvent(
      'audio.capabilities',
      'unsupported=${unsupported.map((f) => f.name).toList()}',
    );
  } catch (e) {
    CrashLogger.logEvent(
      'audio.capabilities_failed',
      'Failed to query Android MediaCodecList: $e',
    );
  }
}

Future<void> _recoverT9MetadataOnce({
  required SongRepository songRepository,
  required String supportDir,
}) async {
  final marker = File(p.join(supportDir, 'metadata_recovery.t9.done'));

  try {
    if (await marker.exists()) {
      return;
    }
  } catch (e) {
    CrashLogger.logEvent(
      'metadata_recovery.marker_stat_failed',
      'Could not stat T9 recovery marker at ${marker.path}: $e',
    );
  }

  final result = await songRepository.refreshFallbackMetadata();

  if (result.isOk) {
    CrashLogger.logEvent('metadata_recovery.t9',
        'T9 fallback metadata recovery pass completed.');
    try {
      await marker.writeAsString(
          'recovered_at=${DateTime.now().toUtc().toIso8601String()}\n');
    } catch (e) {
      CrashLogger.logEvent(
        'metadata_recovery.marker_write_failed',
        'Could not write T9 recovery marker at ${marker.path}: $e',
      );
    }
  } else {
    final msg = result.when(ok: (_) => '', err: (e) => e.message);
    CrashLogger.logEvent(
      'metadata_recovery.t9_failed',
      'T9 fallback metadata recovery failed, will retry next launch: $msg',
    );
  }
}

Future<void> _purgeLegacyCoverCacheOnce({
  required String coverArtDir,
  required String supportDir,
}) async {
  final marker = File(p.join(supportDir, 'cover_cache.v17.purged'));

  try {
    if (await marker.exists()) {
      return;
    }
  } catch (e) {
    CrashLogger.logEvent(
      'cover_cache.purge_marker_stat_failed',
      'Could not stat purge marker at ${marker.path}: $e',
    );
  }

  await _purgeCoverArtCache(coverArtDir);

  try {
    await marker.writeAsString(
      'purged_at=${DateTime.now().toUtc().toIso8601String()}\n',
    );
  } catch (e) {
    CrashLogger.logEvent(
      'cover_cache.purge_marker_write_failed',
      'Could not write purge marker at ${marker.path}: $e',
    );
  }
}

Future<void> _purgeCoverArtCache(String directoryPath) async {
  try {
    final dir = Directory(directoryPath);
    if (!await dir.exists()) {
      return;
    }
    await dir.delete(recursive: true);
    CrashLogger.logEvent(
      'cover_cache.purge',
      'Legacy cover art cache purged at $directoryPath.',
    );
  } catch (e) {
    CrashLogger.logEvent(
      'cover_cache.purge_failed',
      'Failed to purge cover art cache at $directoryPath: $e',
    );
  }
}

class NexoApp extends ConsumerStatefulWidget {
  const NexoApp({super.key, this.desktopTrayService});

  final DesktopTrayService? desktopTrayService;

  @override
  ConsumerState<NexoApp> createState() => _NexoAppState();
}

class _NexoAppState extends ConsumerState<NexoApp> {
  @override
  void initState() {
    super.initState();
    // Defer Android notification permission prompt until after runApp() so
    // the first frame renders immediately; OnboardingScreen prompts new users.
    if (Platform.isAndroid &&
        ref.read(appPreferencesProvider).isOnboardingCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(Permission.notification.request());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);

    ref.listen(
      appPreferencesProvider.select((p) => p.performanceProfile),
      (_, next) {
        applyImageCacheLimit(next);
        ref.read(songRepositoryProvider).setPerformanceProfile(next);
      },
    );

    ref.listen<InteractionType?>(
      currentSongInteractionProvider,
      (_, next) {
        ref.read(audioHandlerProvider).setCurrentSongInteraction(next);
      },
    );

    ref.listen<bool>(
      appPreferencesProvider.select((p) => p.minimizeToTrayOnClose),
      (_, next) {
        final tray = widget.desktopTrayService;
        if (tray != null) {
          unawaited(tray.setMinimizeToTrayOnClose(next));
        }
      },
    );

    final themeMode = switch (prefs.themeMode) {
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.system => ThemeMode.system,
    };

    return MaterialApp(
      title: 'Nexo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(useSystemFont: prefs.useSystemFont),
      darkTheme: AppTheme.darkTheme(useSystemFont: prefs.useSystemFont),
      themeMode: themeMode,
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        if (!Platform.isLinux && !Platform.isWindows) {
          return content;
        }
        return DesktopPlaybackShortcuts(child: content);
      },
      home: prefs.isOnboardingCompleted
          ? const HomeShell()
          : const OnboardingScreen(),
    );
  }
}
