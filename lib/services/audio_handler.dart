// lib/services/audio_handler.dart

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/position_data.dart';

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
  final _player = AudioPlayer();
  final _playlist = ConcatenatingAudioSource(children: []);

  final _isShuffling = BehaviorSubject<bool>.seeded(false);
  final _loopMode = BehaviorSubject<LoopMode>.seeded(LoopMode.off);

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
    try {
      await _player.setAudioSource(_playlist);
    } catch (e) {
      print("Erro ao inicializar o player: $e");
    }
    _listenToPlaybackEvents();
    _listenToSequenceState();
    await _restoreLastPlayedSong(); // Restaura o estado ao iniciar
  }

  void _listenToPlaybackEvents() {
    _player.playbackEventStream.listen((PlaybackEvent event) {
      final playing = _player.playing;
      playbackState.add(playbackState.value.copyWith(
        controls: [
          // Adicionando o botão customizado de curtir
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
        // Oculta o botão de curtir no modo compacto para não apertar o layout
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
        queueIndex: event.currentIndex,
      ));
    });
  }

  void _listenToSequenceState() {
    _player.sequenceStateStream.listen((SequenceState? sequenceState) {
      final sequence = sequenceState?.effectiveSequence;
      if (sequence == null || sequence.isEmpty) return;
      final newQueue = sequence.map((source) => source.tag as MediaItem).toList();
      queue.add(newQueue);
    });

    _player.currentIndexStream.listen((index) {
      final playlist = queue.value;
      if (index != null && playlist.isNotEmpty && index < playlist.length) {
        final item = playlist[index];
        mediaItem.add(item);
        _saveLastPlayedSong(item); // Salva localmente sempre que mudar
      }
    });
  }

  // Persistência local da última música (Atualizada com a arte e o álbum)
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
    if (id != null) {
      final title = prefs.getString('last_track_title') ?? '';
      final artist = prefs.getString('last_track_artist') ?? 'Desconhecido';
      final album = prefs.getString('last_track_album') ?? 'Desconhecido';
      final artUriStr = prefs.getString('last_track_artUri') ?? '';
      final url = prefs.getString('last_track_url') ?? '';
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
      
      // Monta uma playlist de segurança contendo apenas ela para o mini player conseguir dar play inicial
      final source = AudioSource.uri(Uri.parse(url), tag: restoredItem);
      await _playlist.clear();
      await _playlist.add(source);
      queue.add([restoredItem]);
    }
  }

  MediaItem _songToMediaItem(SongModel song) {
    return MediaItem(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist ?? "Desconhecido",
      album: song.album,
      duration: Duration(milliseconds: song.duration ?? 0),
      // O truque para forçar a capa na notificação e tela de bloqueio nativa do Android:
      artUri: Uri.parse('content://media/external/audio/albumart/${song.albumId}'),
      extras: {'url': song.data},
    );
  }

  Future<void> loadPlaylist(List<SongModel> songs) async {
    final mediaItems = songs.map(_songToMediaItem).toList();
    final audioSources = mediaItems.map((item) {
      return AudioSource.uri(Uri.parse(item.extras!['url']), tag: item);
    }).toList();

    await _playlist.clear();
    await _playlist.addAll(audioSources);
    queue.add(mediaItems);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    await _player.seek(Duration.zero, index: index);
    play();
  }

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode == AudioServiceShuffleMode.all;
    await _player.setShuffleModeEnabled(enabled);
    _isShuffling.add(enabled);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final loopMode = LoopMode.values.firstWhere(
        (e) => e.toString().split('.').last == repeatMode.name,
        orElse: () => LoopMode.off);
    await _player.setLoopMode(loopMode);
    _loopMode.add(loopMode);
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }
}