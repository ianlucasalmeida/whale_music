// lib/services/audio_handler.dart

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/position_data.dart';
import 'metrics_manager.dart';

Future<MyAudioHandler> initAudioService() async {
  return await AudioService.init(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.ianalmeida.whalemusic.channel.audio',
      androidNotificationChannelName: 'Whale Music',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
}

class MyAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();

  final _isShuffling = BehaviorSubject<bool>.seeded(false);
  final _loopMode = BehaviorSubject<LoopMode>.seeded(LoopMode.off);

  String? _lastLoggedMediaId;

  Stream<bool> get isShufflingStream => _isShuffling.stream;
  Stream<LoopMode> get loopModeStream => _loopMode.stream;

  Stream<PositionData> get positionDataStream =>
      Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
        _player.positionStream,
        _player.bufferedPositionStream,
        _player.durationStream,
        (position, bufferedPosition, duration) => PositionData(
          position,
          bufferedPosition,
          duration ?? Duration.zero,
        ),
      );

  MyAudioHandler() {
    _init();
  }

  Future<void> _init() async {
    _listenToPlaybackEvents();
    _listenToSequenceState();
    await _restoreLastPlayedSong();
  }

  void _listenToPlaybackEvents() {
    _player.playbackEventStream.listen(
      (PlaybackEvent event) {
        final playing = _player.playing;
        final sequenceState = _player.sequenceState;

        // Calcula o índice real dentro da fila efetiva (respeitando o shuffle)
        int? effectiveIndex = event.currentIndex;
        if (sequenceState != null &&
            sequenceState.shuffleModeEnabled &&
            event.currentIndex != null) {
          final pos = sequenceState.shuffleIndices.indexOf(event.currentIndex!);
          if (pos != -1) effectiveIndex = pos;
        }

        playbackState.add(
          playbackState.value.copyWith(
            controls: [
              const MediaControl(
                androidIcon: 'drawable/ic_favorite',
                label: 'Curtir',
                action: MediaAction.custom,
              ),
              MediaControl.skipToPrevious,
              if (playing) MediaControl.pause else MediaControl.play,
              MediaControl.skipToNext,
            ],
            systemActions: const {
              MediaAction.seek,
              MediaAction.seekForward,
              MediaAction.seekBackward,
            },
            androidCompactActionIndices: const [1, 2, 3],
            processingState: const {
              ProcessingState.idle: AudioProcessingState.idle,
              ProcessingState.loading: AudioProcessingState.loading,
              ProcessingState.buffering: AudioProcessingState.buffering,
              ProcessingState.ready: AudioProcessingState.ready,
              ProcessingState.completed: AudioProcessingState.completed,
            }[_player.processingState]!,
            playing: playing,
            updatePosition: _player.position,
            bufferedPosition: _player.bufferedPosition,
            speed: _player.speed,
            queueIndex: effectiveIndex,
          ),
        );
      },
      onError: (Object e, StackTrace stackTrace) {
        print('Erro capturado no motor de áudio (Arquivo inacessível): $e');
        if (_player.hasNext) {
          skipToNext();
        }
      },
    );
  }

  void _listenToSequenceState() {
    // Fonte única da verdade: sequenceState sempre entrega a fila efetiva
    // (já ordenada conforme o shuffle) e o currentSource exato em reprodução.
    _player.sequenceStateStream.listen((SequenceState? sequenceState) {
      if (sequenceState == null) return;

      final effectiveSequence = sequenceState.effectiveSequence;
      if (effectiveSequence.isNotEmpty) {
        final newQueue =
            effectiveSequence.map((source) => source.tag as MediaItem).toList();
        queue.add(newQueue);
      }

      final currentItem = sequenceState.currentSource?.tag as MediaItem?;
      if (currentItem != null) {
        if (mediaItem.value?.id != currentItem.id) {
          mediaItem.add(currentItem);
          _saveLastPlayedSong(currentItem);
        }

        if (_lastLoggedMediaId != currentItem.id) {
          _lastLoggedMediaId = currentItem.id;
          final songMap = {
            '_id': int.tryParse(currentItem.id) ?? 0,
            'title': currentItem.title,
            'artist': currentItem.artist,
            'album': currentItem.album,
            'duration': currentItem.duration?.inMilliseconds ?? 0,
            '_data': currentItem.extras?['url'] ?? '',
          };
          MetricsManager.logPlay(SongModel(songMap));
        }
      }
    });
  }

  AudioSource _createAudioSource(MediaItem item) {
    final String path = (item.extras?['url'] as String?) ?? '';
    if (path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('content://') ||
        path.startsWith('file://')) {
      return AudioSource.uri(Uri.parse(path), tag: item);
    }
    // Usa AudioSource.file para caminhos locais com espaços/caracteres especiais
    return AudioSource.file(path, tag: item);
  }

  Future<void> _saveLastPlayedSong(MediaItem item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_track_id', item.id);
    await prefs.setString('last_track_title', item.title);
    await prefs.setString('last_track_artist', item.artist ?? 'Desconhecido');
    await prefs.setString('last_track_album', item.album ?? 'Desconhecido');
    await prefs.setString('last_track_artUri', item.artUri?.toString() ?? '');
    await prefs.setString('last_track_url', item.extras?['url'] ?? '');
    await prefs.setInt('last_track_duration', item.duration?.inMilliseconds ?? 0);
  }

  Future<void> _restoreLastPlayedSong() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('last_track_id');
    final url = prefs.getString('last_track_url') ?? '';
    if (id == null || url.isEmpty) return;

    final title = prefs.getString('last_track_title') ?? '';
    final artist = prefs.getString('last_track_artist') ?? 'Desconhecido';
    final album = prefs.getString('last_track_album') ?? 'Desconhecido';
    final artUriStr = prefs.getString('last_track_artUri') ?? '';
    final durationMs = prefs.getInt('last_track_duration') ?? 0;

    final restoredItem = MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: album,
      artUri: artUriStr.isNotEmpty ? Uri.parse(artUriStr) : null,
      duration: Duration(milliseconds: durationMs),
      extras: {'url': url},
    );

    mediaItem.add(restoredItem);
    _lastLoggedMediaId = restoredItem.id;

    try {
      final source = ConcatenatingAudioSource(
        children: [_createAudioSource(restoredItem)],
      );
      await _player.setAudioSource(source, initialIndex: 0);
      queue.add([restoredItem]);
    } catch (e) {
      print("Erro ao restaurar última faixa: $e");
    }
  }

  MediaItem _songToMediaItem(SongModel song) {
    return MediaItem(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist ?? "Desconhecido",
      album: song.album,
      duration: Duration(milliseconds: song.duration ?? 0),
      artUri:
          Uri.parse('content://media/external/audio/albumart/${song.albumId}'),
      extras: {'url': song.data},
    );
  }

  /// Carrega uma nova lista de reprodução de forma atômica, já iniciando
  /// exatamente na faixa [initialIndex] escolhida (mesmo com shuffle ativo).
  Future<void> loadPlaylist(
    List<SongModel> songs, {
    int initialIndex = 0,
    bool autoPlay = false,
  }) async {
    if (songs.isEmpty) return;

    final safeIndex = initialIndex.clamp(0, songs.length - 1);
    final mediaItems = songs.map(_songToMediaItem).toList();
    final audioSources = mediaItems.map(_createAudioSource).toList();

    try {
      final newSource = ConcatenatingAudioSource(children: audioSources);
      await _player.setAudioSource(
        newSource,
        initialIndex: safeIndex,
        initialPosition: Duration.zero,
      );

      // Se o modo aleatório estiver ligado, reembaralha mantendo a faixa atual
      if (_player.shuffleModeEnabled) {
        await _player.shuffle();
      }

      if (autoPlay) {
        await play();
      }
    } catch (e) {
      print("Erro ao carregar playlist: $e");
    }
  }

  @override
  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      print("Erro ao disparar o play: $e");
    }
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  /// Pula para o item [index] conforme exibido na fila atual (já considerando shuffle).
  @override
  Future<void> skipToQueueItem(int index) async {
    final sequenceState = _player.sequenceState;
    if (sequenceState == null) return;

    final effectiveLength = sequenceState.effectiveSequence.length;
    if (index < 0 || index >= effectiveLength) return;

    final int targetIndex = sequenceState.shuffleModeEnabled
        ? sequenceState.shuffleIndices[index]
        : index;

    try {
      await _player.seek(Duration.zero, index: targetIndex);
      await play();
    } catch (e) {
      print("Erro ao pular para o índice $index: $e");
      if (_player.hasNext) {
        await skipToNext();
      }
    }
  }

  @override
  Future<void> skipToNext() async {
    try {
      if (_player.hasNext) {
        await _player.seekToNext();
      }
    } catch (e) {
      print("Erro ao pular para a próxima faixa: $e");
    }
  }

  @override
  Future<void> skipToPrevious() async {
    try {
      if (_player.position > const Duration(seconds: 3)) {
        await _player.seek(Duration.zero);
      } else if (_player.hasPrevious) {
        await _player.seekToPrevious();
      } else {
        await _player.seek(Duration.zero);
      }
    } catch (e) {
      print("Erro ao voltar a faixa: $e");
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode == AudioServiceShuffleMode.all;
    if (enabled) {
      await _player.shuffle();
    }
    await _player.setShuffleModeEnabled(enabled);
    _isShuffling.add(enabled);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final LoopMode loopMode;
    switch (repeatMode) {
      case AudioServiceRepeatMode.one:
        loopMode = LoopMode.one;
        break;
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        loopMode = LoopMode.all;
        break;
      case AudioServiceRepeatMode.none:
        loopMode = LoopMode.off;
        break;
    }
    await _player.setLoopMode(loopMode);
    _loopMode.add(loopMode);
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }
}