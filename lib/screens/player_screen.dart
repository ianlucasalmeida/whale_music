// lib/screens/player_screen.dart

import 'dart:async';
import 'dart:typed_data';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:palette_generator/palette_generator.dart';
import '../services/audio_handler.dart';
import '../widgets/audio_progress_bar.dart';
import '../widgets/favorite_button.dart';
import '../widgets/glass_container.dart';

class PlayerScreen extends StatefulWidget {
  final MyAudioHandler audioHandler;

  const PlayerScreen({super.key, required this.audioHandler});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  StreamSubscription<MediaItem?>? _mediaItemSubscription;

  Color _dominantColor = const Color(0xFF0A192F);
  String? _currentMediaId;

  @override
  void initState() {
    super.initState();
    _mediaItemSubscription = widget.audioHandler.mediaItem.listen((mediaItem) {
      if (mediaItem != null && mediaItem.id != _currentMediaId) {
        _currentMediaId = mediaItem.id;
        _updatePalette(mediaItem.id);
      }
    });
  }

  @override
  void dispose() {
    _mediaItemSubscription?.cancel();
    super.dispose();
  }

  Color _normalizeBackgroundColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    final lightness = hsl.lightness.clamp(0.16, 0.36);
    final saturation = hsl.saturation.clamp(0.25, 0.78);
    return hsl.withLightness(lightness).withSaturation(saturation).toColor();
  }

  Future<void> _updatePalette(String id) async {
    final int? parsedId = int.tryParse(id);
    if (parsedId == null) return;

    try {
      final Uint8List? artwork = await _audioQuery.queryArtwork(
        parsedId,
        ArtworkType.AUDIO,
        size: 600,
        quality: 85,
      );

      if (artwork != null) {
        final palette = await PaletteGenerator.fromImageProvider(
          MemoryImage(artwork),
        );
        final extracted = palette.dominantColor?.color;
        if (mounted && extracted != null) {
          setState(() {
            _dominantColor = _normalizeBackgroundColor(extracted);
          });
        }
      } else if (mounted) {
        setState(() => _dominantColor = const Color(0xFF0A192F));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _dominantColor = const Color(0xFF0A192F));
      }
    }
  }

  void _showAudioOutputSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: GlassContainer(
            borderRadius: 28,
            blur: 28,
            opacity: 0.72,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Text(
                  "Saída de Áudio",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: const Icon(
                    Icons.bluetooth_audio_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  title: const Text(
                    "Dispositivo Bluetooth",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    "Gerenciado pelo sistema",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.55),
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: Colors.white.withOpacity(0.10),
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Icon(
                    Icons.smartphone_rounded,
                    color: Colors.white.withOpacity(0.65),
                    size: 26,
                  ),
                  title: Text(
                    "Este Telefone",
                    style: TextStyle(color: Colors.white.withOpacity(0.85)),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPlaylist(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return GlassContainer(
              borderRadius: 30,
              blur: 30,
              opacity: 0.75,
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    height: 4,
                    width: 44,
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "A seguir",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    thickness: 0.6,
                    color: Colors.white.withOpacity(0.12),
                  ),
                  Expanded(
                    child: StreamBuilder<List<MediaItem>>(
                      stream: widget.audioHandler.queue,
                      builder: (context, snapshot) {
                        final queue = snapshot.data ?? [];
                        if (queue.isEmpty) {
                          return const Center(
                            child: Text(
                              "Fila vazia",
                              style: TextStyle(color: Colors.white54),
                            ),
                          );
                        }

                        return ListView.separated(
                          controller: scrollController,
                          physics: const BouncingScrollPhysics(),
                          itemCount: queue.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            thickness: 0.6,
                            indent: 76,
                            endIndent: 20,
                            color: Colors.white.withOpacity(0.10),
                          ),
                          itemBuilder: (context, index) {
                            final item = queue[index];
                            final isCurrent = item.id == _currentMediaId;
                            final itemId = int.tryParse(item.id) ?? 0;

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 2,
                              ),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: QueryArtworkWidget(
                                  id: itemId,
                                  type: ArtworkType.AUDIO,
                                  artworkWidth: 44,
                                  artworkHeight: 44,
                                  artworkFit: BoxFit.cover,
                                  size: 200,
                                  nullArtworkWidget: Container(
                                    width: 44,
                                    height: 44,
                                    color: Colors.white.withOpacity(0.08),
                                    child: const Icon(
                                      Icons.music_note_rounded,
                                      color: Colors.white38,
                                    ),
                                  ),
                                ),
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                item.artist ?? "Desconhecido",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 12,
                                ),
                              ),
                              trailing: isCurrent
                                  ? const Icon(
                                      Icons.equalizer_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () {
                                widget.audioHandler.skipToQueueItem(index);
                                Navigator.pop(context);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color darkerShade = Color.lerp(_dominantColor, Colors.black, 0.45)!;

    return Scaffold(
      backgroundColor: darkerShade,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.6, 1.0],
            colors: [
              _dominantColor,
              Color.lerp(_dominantColor, Colors.black, 0.24)!,
              darkerShade,
            ],
          ),
        ),
        child: StreamBuilder<MediaItem?>(
          stream: widget.audioHandler.mediaItem,
          builder: (context, snapshot) {
            final mediaItem = snapshot.data;
            if (mediaItem == null) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }

            final int songId = int.tryParse(mediaItem.id) ?? 0;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    // Topo minimalista: botão circular para recolher + nome do álbum
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                      child: Row(
                        children: [
                          GlassContainer(
                            borderRadius: 50,
                            opacity: 0.35,
                            hasShadow: false,
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "TOCANDO AGORA",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                if (mediaItem.album != null &&
                                    mediaItem.album!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    mediaItem.album!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.88),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 40),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Capa limpa com sombra difusa e leve escala no play/pause
                    StreamBuilder<bool>(
                      stream: widget.audioHandler.playbackState
                          .map((state) => state.playing)
                          .distinct(),
                      builder: (context, playSnapshot) {
                        final playing = playSnapshot.data ?? false;
                        return AnimatedScale(
                          scale: playing ? 1.0 : 0.93,
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 340),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.42),
                                  blurRadius: 34,
                                  offset: const Offset(0, 18),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: QueryArtworkWidget(
                                  id: songId,
                                  type: ArtworkType.AUDIO,
                                  artworkFit: BoxFit.cover,
                                  size: 1000,
                                  quality: 100,
                                  artworkWidth: double.infinity,
                                  artworkHeight: double.infinity,
                                  nullArtworkWidget: Container(
                                    color: Colors.white.withOpacity(0.08),
                                    child: const Icon(
                                      Icons.music_note_rounded,
                                      size: 96,
                                      color: Colors.white38,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const Spacer(),

                    // Título, Artista e Favorito
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mediaItem.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                mediaItem.artist ?? "Desconhecido",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.72),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GlassContainer(
                          borderRadius: 50,
                          opacity: 0.32,
                          hasShadow: false,
                          padding: const EdgeInsets.all(6),
                          child: FavoriteButton(songId: mediaItem.id, size: 24),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Barra de progresso
                    AudioProgressBar(audioHandler: widget.audioHandler),

                    const SizedBox(height: 20),

                    // Controles principais (Play/Pause branco sólido de alto contraste)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                          onPressed: widget.audioHandler.skipToPrevious,
                        ),
                        const SizedBox(width: 28),
                        StreamBuilder<bool>(
                          stream: widget.audioHandler.playbackState
                              .map((state) => state.playing)
                              .distinct(),
                          builder: (context, playSnapshot) {
                            final playing = playSnapshot.data ?? false;
                            return GestureDetector(
                              onTap: playing
                                  ? widget.audioHandler.pause
                                  : widget.audioHandler.play,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.25),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: const Color(0xFF141418),
                                  size: 42,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 28),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                          onPressed: widget.audioHandler.skipToNext,
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // Dock inferior em pílula translúcida (Shuffle, Repeat, Saída, Fila)
                    GlassContainer(
                      borderRadius: 32,
                      blur: 24,
                      opacity: 0.42,
                      hasShadow: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          StreamBuilder<bool>(
                            stream: widget.audioHandler.isShufflingStream,
                            builder: (context, shuffleSnapshot) {
                              final isShuffling = shuffleSnapshot.data ?? false;
                              return IconButton(
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  color: isShuffling
                                      ? Colors.white
                                      : Colors.white.withOpacity(0.45),
                                  size: 22,
                                ),
                                onPressed: () =>
                                    widget.audioHandler.setShuffleMode(
                                  isShuffling
                                      ? AudioServiceShuffleMode.none
                                      : AudioServiceShuffleMode.all,
                                ),
                              );
                            },
                          ),
                          StreamBuilder<LoopMode>(
                            stream: widget.audioHandler.loopModeStream,
                            builder: (context, loopSnapshot) {
                              final loopMode =
                                  loopSnapshot.data ?? LoopMode.off;
                              final icon = loopMode == LoopMode.one
                                  ? Icons.repeat_one_rounded
                                  : Icons.repeat_rounded;
                              final color = loopMode == LoopMode.off
                                  ? Colors.white.withOpacity(0.45)
                                  : Colors.white;

                              return IconButton(
                                icon: Icon(icon, color: color, size: 22),
                                onPressed: () {
                                  if (loopMode == LoopMode.off) {
                                    widget.audioHandler.setRepeatMode(
                                      AudioServiceRepeatMode.all,
                                    );
                                  } else if (loopMode == LoopMode.all) {
                                    widget.audioHandler.setRepeatMode(
                                      AudioServiceRepeatMode.one,
                                    );
                                  } else {
                                    widget.audioHandler.setRepeatMode(
                                      AudioServiceRepeatMode.none,
                                    );
                                  }
                                },
                              );
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.speaker_group_rounded,
                              color: Colors.white.withOpacity(0.75),
                              size: 22,
                            ),
                            tooltip: "Dispositivo de Áudio",
                            onPressed: () => _showAudioOutputSheet(context),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.queue_music_rounded,
                              color: Colors.white.withOpacity(0.75),
                              size: 24,
                            ),
                            tooltip: "Fila de Reprodução",
                            onPressed: () => _showPlaylist(context),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}