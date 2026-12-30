import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/crash_logger.dart';
import 'nexo_audio_handler.dart';

/// Pure-Dart MPRIS v2.2 server over D-Bus (`org.mpris.MediaPlayer2.nexo`).
///
/// Replaces `audio_service_mpris` on Linux to provide proper `Identity` (`Nexo`),
/// `DesktopEntry` (`nexo`), `Shuffle`, `LoopStatus`, `Seek`, `SetPosition`,
/// `Raise`, and `Quit` integration.
class NexoMprisService {
  NexoMprisService(this._handler);

  static const String _busName = 'org.mpris.MediaPlayer2.nexo';
  static const String _rootIface = 'org.mpris.MediaPlayer2';
  static const String _playerIface = 'org.mpris.MediaPlayer2.Player';
  static final DBusObjectPath _objectPath =
      DBusObjectPath('/org/mpris/MediaPlayer2');

  final NexoAudioHandler _handler;

  VoidCallback? onRaise;
  VoidCallback? onQuit;
  VoidCallback? onStop;

  DBusClient? _client;
  _NexoMprisObject? _object;
  StreamSubscription<MediaItem?>? _mediaItemSub;
  StreamSubscription<PlaybackState>? _playbackStateSub;

  String _lastPlaybackStatus = 'Stopped';
  String _lastLoopStatus = 'None';
  bool _lastShuffle = false;
  double _lastRate = 1.0;
  String? _lastMediaItemKey;

  Future<void> start() async {
    if (!Platform.isLinux || _client != null) {
      return;
    }

    final client = DBusClient.session();
    final object = _NexoMprisObject(this);

    try {
      await client.registerObject(object);
      await client.requestName(
        _busName,
        flags: {DBusRequestNameFlag.replaceExisting},
      );
      _client = client;
      _object = object;

      _syncInitialSnapshot();

      _mediaItemSub = _handler.mediaItem.listen(_onMediaItemChanged);
      _playbackStateSub =
          _handler.playbackState.listen(_onPlaybackStateChanged);
    } catch (e) {
      try {
        await client.close();
      } catch (_) {}
      rethrow;
    }
  }

  void _syncInitialSnapshot() {
    final item = _handler.mediaItem.valueOrNull;
    final state = _handler.playbackState.value;
    _lastMediaItemKey = _mediaKey(item);
    _lastPlaybackStatus = _toPlaybackStatus(state);
    _lastLoopStatus = _toLoopStatus(state.repeatMode);
    _lastShuffle = state.shuffleMode != AudioServiceShuffleMode.none;
    _lastRate = _clampRate(state.speed);
  }

  String _mediaKey(MediaItem? item) {
    if (item == null) {
      return '';
    }
    return '${item.id}|${item.title}|${item.artist}|${item.album}|'
        '${item.duration?.inMicroseconds}|${item.artUri}';
  }

  void _onMediaItemChanged(MediaItem? item) {
    final object = _object;
    if (object == null) {
      return;
    }
    final key = _mediaKey(item);
    if (key == _lastMediaItemKey) {
      return;
    }
    _lastMediaItemKey = key;
    unawaited(
      object.emitPropertiesChanged(
        _playerIface,
        changedProperties: {
          'Metadata': _buildMetadata(item),
        },
      ),
    );
  }

  void _onPlaybackStateChanged(PlaybackState state) {
    final object = _object;
    if (object == null) {
      return;
    }

    final status = _toPlaybackStatus(state);
    final loop = _toLoopStatus(state.repeatMode);
    final shuffle = state.shuffleMode != AudioServiceShuffleMode.none;
    final rate = _clampRate(state.speed);

    final changed = <String, DBusValue>{};
    if (status != _lastPlaybackStatus) {
      _lastPlaybackStatus = status;
      changed['PlaybackStatus'] = DBusString(status);
    }
    if (loop != _lastLoopStatus) {
      _lastLoopStatus = loop;
      changed['LoopStatus'] = DBusString(loop);
    }
    if (shuffle != _lastShuffle) {
      _lastShuffle = shuffle;
      changed['Shuffle'] = DBusBoolean(shuffle);
    }
    if (rate != _lastRate) {
      _lastRate = rate;
      changed['Rate'] = DBusDouble(rate);
    }

    if (changed.isNotEmpty) {
      unawaited(
        object.emitPropertiesChanged(
          _playerIface,
          changedProperties: changed,
        ),
      );
    }
  }

  double _clampRate(double speed) => speed > 0.0 ? speed.clamp(0.5, 2.0) : 1.0;

  String _toPlaybackStatus(PlaybackState state) {
    if (state.playing) {
      return 'Playing';
    }
    if (state.processingState == AudioProcessingState.idle &&
        _handler.mediaItem.valueOrNull == null) {
      return 'Stopped';
    }
    return 'Paused';
  }

  String _toLoopStatus(AudioServiceRepeatMode mode) {
    return switch (mode) {
      AudioServiceRepeatMode.none => 'None',
      AudioServiceRepeatMode.one => 'Track',
      AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => 'Playlist',
    };
  }

  DBusValue _buildMetadata(MediaItem? item) {
    if (item == null) {
      return DBusDict.stringVariant({
        'mpris:trackid':
            DBusObjectPath('/org/mpris/MediaPlayer2/TrackList/NoTrack'),
      });
    }

    final sanitizedId = item.id.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    final trackPath = DBusObjectPath(
      '/io/github/yisus/nexo/track/${sanitizedId.isEmpty ? '0' : sanitizedId}',
    );

    final map = <String, DBusValue>{
      'mpris:trackid': trackPath,
      'xesam:title': DBusString(item.title),
      if (item.artist != null && item.artist!.isNotEmpty)
        'xesam:artist': DBusArray.string([item.artist!]),
      if (item.album != null && item.album!.isNotEmpty)
        'xesam:album': DBusString(item.album!),
      if (item.duration != null)
        'mpris:length': DBusInt64(item.duration!.inMicroseconds),
      if (item.artUri != null)
        'mpris:artUrl': DBusString(item.artUri.toString()),
    };
    return DBusDict.stringVariant(map);
  }

  int get _currentPositionUs =>
      _handler.player.position.inMicroseconds.clamp(0, 1 << 62);

  Future<void> _seekToPosition(Duration target) async {
    final clampedUs = target.inMicroseconds < 0 ? 0 : target.inMicroseconds;
    final clamped = Duration(microseconds: clampedUs);
    await _handler.seek(clamped);
    await _object?.emitSignal(
      _playerIface,
      'Seeked',
      [DBusInt64(clamped.inMicroseconds)],
    );
  }

  Future<void> dispose() async {
    await _mediaItemSub?.cancel();
    await _playbackStateSub?.cancel();
    _mediaItemSub = null;
    _playbackStateSub = null;

    final client = _client;
    final object = _object;
    _client = null;
    _object = null;

    if (client != null) {
      try {
        if (object != null) {
          await client.unregisterObject(object);
        }
        await client.releaseName(_busName);
      } catch (e) {
        CrashLogger.logEvent(
          'audio.mpris_dispose_failed',
          '${e.runtimeType}: $e',
        );
      } finally {
        await client.close();
      }
    }
  }
}

final class _NexoMprisObject extends DBusObject {
  _NexoMprisObject(this._service) : super(NexoMprisService._objectPath);

  final NexoMprisService _service;

  @override
  List<DBusIntrospectInterface> introspect() {
    return [
      DBusIntrospectInterface(
        NexoMprisService._rootIface,
        methods: [
          DBusIntrospectMethod('Raise'),
          DBusIntrospectMethod('Quit'),
        ],
        properties: [
          DBusIntrospectProperty(
            'CanQuit',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'Fullscreen',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanSetFullscreen',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanRaise',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'HasTrackList',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'Identity',
            DBusSignature('s'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'DesktopEntry',
            DBusSignature('s'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'SupportedUriSchemes',
            DBusSignature('as'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'SupportedMimeTypes',
            DBusSignature('as'),
            access: DBusPropertyAccess.read,
          ),
        ],
      ),
      DBusIntrospectInterface(
        NexoMprisService._playerIface,
        methods: [
          DBusIntrospectMethod('Next'),
          DBusIntrospectMethod('Previous'),
          DBusIntrospectMethod('Pause'),
          DBusIntrospectMethod('PlayPause'),
          DBusIntrospectMethod('Stop'),
          DBusIntrospectMethod('Play'),
          DBusIntrospectMethod(
            'Seek',
            args: [
              DBusIntrospectArgument(
                DBusSignature('x'),
                DBusArgumentDirection.in_,
                name: 'Offset',
              ),
            ],
          ),
          DBusIntrospectMethod(
            'SetPosition',
            args: [
              DBusIntrospectArgument(
                DBusSignature('o'),
                DBusArgumentDirection.in_,
                name: 'TrackId',
              ),
              DBusIntrospectArgument(
                DBusSignature('x'),
                DBusArgumentDirection.in_,
                name: 'Position',
              ),
            ],
          ),
        ],
        signals: [
          DBusIntrospectSignal(
            'Seeked',
            args: [
              DBusIntrospectArgument(
                DBusSignature('x'),
                DBusArgumentDirection.out,
                name: 'Position',
              ),
            ],
          ),
        ],
        properties: [
          DBusIntrospectProperty(
            'PlaybackStatus',
            DBusSignature('s'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'LoopStatus',
            DBusSignature('s'),
            access: DBusPropertyAccess.readwrite,
          ),
          DBusIntrospectProperty(
            'Rate',
            DBusSignature('d'),
            access: DBusPropertyAccess.readwrite,
          ),
          DBusIntrospectProperty(
            'Shuffle',
            DBusSignature('b'),
            access: DBusPropertyAccess.readwrite,
          ),
          DBusIntrospectProperty(
            'Metadata',
            DBusSignature('a{sv}'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'Volume',
            DBusSignature('d'),
            access: DBusPropertyAccess.readwrite,
          ),
          DBusIntrospectProperty(
            'Position',
            DBusSignature('x'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'MinimumRate',
            DBusSignature('d'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'MaximumRate',
            DBusSignature('d'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanGoNext',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanGoPrevious',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanPlay',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanPause',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanSeek',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'CanControl',
            DBusSignature('b'),
            access: DBusPropertyAccess.read,
          ),
        ],
      ),
    ];
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    final handler = _service._handler;

    if (methodCall.interface == NexoMprisService._rootIface) {
      switch (methodCall.name) {
        case 'Raise':
          _service.onRaise?.call();
          return DBusMethodSuccessResponse();
        case 'Quit':
          _service.onQuit?.call();
          return DBusMethodSuccessResponse();
        default:
          return DBusMethodErrorResponse.unknownMethod();
      }
    }

    if (methodCall.interface == NexoMprisService._playerIface) {
      switch (methodCall.name) {
        case 'Next':
          await handler.skipToNext();
          return DBusMethodSuccessResponse();
        case 'Previous':
          await handler.skipToPrevious();
          return DBusMethodSuccessResponse();
        case 'Pause':
          await handler.pause();
          return DBusMethodSuccessResponse();
        case 'PlayPause':
          if (handler.playbackState.value.playing) {
            await handler.pause();
          } else {
            await handler.play();
          }
          return DBusMethodSuccessResponse();
        case 'Stop':
          if (_service.onStop != null) {
            _service.onStop!.call();
          } else {
            await handler.stop();
          }
          return DBusMethodSuccessResponse();
        case 'Play':
          await handler.play();
          return DBusMethodSuccessResponse();
        case 'Seek':
          if (methodCall.values.length != 1 ||
              methodCall.values[0] is! DBusInt64) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          final offsetUs = (methodCall.values[0] as DBusInt64).value;
          final targetUs = _service._currentPositionUs + offsetUs;
          await _service._seekToPosition(Duration(microseconds: targetUs));
          return DBusMethodSuccessResponse();
        case 'SetPosition':
          if (methodCall.values.length != 2 ||
              methodCall.values[0] is! DBusObjectPath ||
              methodCall.values[1] is! DBusInt64) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          final posUs = (methodCall.values[1] as DBusInt64).value;
          await _service._seekToPosition(Duration(microseconds: posUs));
          return DBusMethodSuccessResponse();
        case 'OpenUri':
          return DBusMethodErrorResponse.notSupported();
        default:
          return DBusMethodErrorResponse.unknownMethod();
      }
    }

    return DBusMethodErrorResponse.unknownInterface();
  }

  Map<String, DBusValue> _rootProperties() {
    return {
      'CanQuit': DBusBoolean(_service.onQuit != null),
      'Fullscreen': const DBusBoolean(false),
      'CanSetFullscreen': const DBusBoolean(false),
      'CanRaise': DBusBoolean(_service.onRaise != null),
      'HasTrackList': const DBusBoolean(false),
      'Identity': const DBusString('Nexo'),
      'DesktopEntry': const DBusString('nexo'),
      'SupportedUriSchemes': DBusArray.string(const []),
      'SupportedMimeTypes': DBusArray.string(const []),
    };
  }

  Map<String, DBusValue> _playerProperties() {
    final state = _service._handler.playbackState.value;
    return {
      'PlaybackStatus': DBusString(_service._toPlaybackStatus(state)),
      'LoopStatus': DBusString(_service._toLoopStatus(state.repeatMode)),
      'Rate': DBusDouble(_service._clampRate(state.speed)),
      'Shuffle': DBusBoolean(state.shuffleMode != AudioServiceShuffleMode.none),
      'Metadata':
          _service._buildMetadata(_service._handler.mediaItem.valueOrNull),
      'Volume': const DBusDouble(1.0),
      'Position': DBusInt64(_service._currentPositionUs),
      'MinimumRate': const DBusDouble(0.5),
      'MaximumRate': const DBusDouble(2.0),
      'CanGoNext': const DBusBoolean(true),
      'CanGoPrevious': const DBusBoolean(true),
      'CanPlay': const DBusBoolean(true),
      'CanPause': const DBusBoolean(true),
      'CanSeek': const DBusBoolean(true),
      'CanControl': const DBusBoolean(true),
    };
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    if (interface == NexoMprisService._rootIface) {
      final value = _rootProperties()[name];
      if (value != null) {
        return DBusGetPropertyResponse(value);
      }
      return DBusMethodErrorResponse.unknownProperty();
    }

    if (interface == NexoMprisService._playerIface) {
      final value = _playerProperties()[name];
      if (value != null) {
        return DBusGetPropertyResponse(value);
      }
      return DBusMethodErrorResponse.unknownProperty();
    }

    return DBusMethodErrorResponse.unknownInterface();
  }

  @override
  Future<DBusMethodResponse> setProperty(
    String interface,
    String name,
    DBusValue value,
  ) async {
    if (interface == NexoMprisService._rootIface) {
      if (_rootProperties().containsKey(name)) {
        return DBusMethodErrorResponse.propertyReadOnly();
      }
      return DBusMethodErrorResponse.unknownProperty();
    }

    if (interface == NexoMprisService._playerIface) {
      final handler = _service._handler;
      switch (name) {
        case 'LoopStatus':
          if (value is! DBusString) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          final mode = switch (value.value) {
            'None' => AudioServiceRepeatMode.none,
            'Track' => AudioServiceRepeatMode.one,
            'Playlist' => AudioServiceRepeatMode.all,
            _ => null,
          };
          if (mode == null) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          await handler.setRepeatMode(mode);
          return DBusMethodSuccessResponse();
        case 'Shuffle':
          if (value is! DBusBoolean) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          await handler.setShuffleMode(
            value.value
                ? AudioServiceShuffleMode.all
                : AudioServiceShuffleMode.none,
          );
          return DBusMethodSuccessResponse();
        case 'Rate':
          if (value is! DBusDouble) {
            return DBusMethodErrorResponse.invalidArgs();
          }
          await handler.setSpeed(value.value.clamp(0.5, 2.0));
          return DBusMethodSuccessResponse();
        case 'Volume':
          return DBusMethodSuccessResponse();
        default:
          if (_playerProperties().containsKey(name)) {
            return DBusMethodErrorResponse.propertyReadOnly();
          }
          return DBusMethodErrorResponse.unknownProperty();
      }
    }

    return DBusMethodErrorResponse.unknownInterface();
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async {
    if (interface == NexoMprisService._rootIface) {
      return DBusGetAllPropertiesResponse(_rootProperties());
    }
    if (interface == NexoMprisService._playerIface) {
      return DBusGetAllPropertiesResponse(_playerProperties());
    }
    return DBusMethodErrorResponse.unknownInterface();
  }
}
