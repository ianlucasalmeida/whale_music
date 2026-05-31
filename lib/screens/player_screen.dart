// lib/screens/player_screen.dart

import 'dart:typed_data';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:just_audio/just_audio.dart';
import '../services/audio_handler.dart';
import '../widgets/audio_progress_bar.dart';
import '../widgets/glass_container.dart';
import '../widgets/favorite_button.dart';

class PlayerScreen extends StatefulWidget {
  final MyAudioHandler audioHandler;

  const PlayerScreen({super.key, required this.audioHandler});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  Color _dominantColor = const Color(0xFF1C1C1E);
  String? _currentMediaId;

  @override
  void initState() {
    super.initState();
    widget.audioHandler.mediaItem.listen((mediaItem) {
      if (mediaItem != null && mediaItem.id != _currentMediaId) {
        _currentMediaId = mediaItem.id;
        _updatePalette(mediaItem.id);
      }
    });
  }

  Future<void> _updatePalette(String id) async {
    try {
      final Uint8List? artwork = await OnAudioQuery().queryArtwork(
        int.parse(id),
        ArtworkType.AUDIO,
        size: 1000,
        quality: 100,
      );
      
      if (artwork != null) {
        final palette = await PaletteGenerator.fromImageProvider(MemoryImage(artwork));
        if (mounted) {
          setState(() {
            _dominantColor = palette.dominantColor?.color ?? const Color(0xFF1C1C1E);
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _dominantColor = const Color(0xFF1C1C1E));
    }
  }

  void _showPlaylist(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return GlassContainer(
              borderRadius: 30,
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    height: 5,
                    width: 50,
                    decoration: BoxDecoration(
                      color: Colors.white54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text("Fila de Reprodução", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: StreamBuilder<List<MediaItem>>(
                      stream: widget.audioHandler.queue,
                      builder: (context, snapshot) {
                        final queue = snapshot.data ?? [];
                        if (queue.isEmpty) return const Center(child: Text("Fila vazia", style: TextStyle(color: Colors.white54)));
                        
                        return ListView.builder(
                          controller: scrollController,
                          itemCount: queue.length,
                          itemBuilder: (context, index) {
                            final item = queue[index];
                            return ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: QueryArtworkWidget(
                                  id: int.parse(item.id),
                                  type: ArtworkType.AUDIO,
                                  size: 200,
                                  nullArtworkWidget: const Icon(Icons.music_note, color: Colors.white30),
                                ),
                              ),
                              title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                              subtitle: Text(item.artist ?? "Desconhecido", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54)),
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
    return Scaffold(
      extendBody: true, // Garante que a tela role livremente por trás de qualquer bottomNavigationBar
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 30),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _dominantColor.withOpacity(0.8),
              const Color(0xFF1C1C1E),
            ],
          ),
        ),
        child: StreamBuilder<MediaItem?>(
          stream: widget.audioHandler.mediaItem,
          builder: (context, snapshot) {
            final mediaItem = snapshot.data;
            if (mediaItem == null) return const Center(child: CircularProgressIndicator());

            return SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30.0),
                    child: GlassContainer(
                      borderRadius: 20,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: QueryArtworkWidget(
                          id: int.parse(mediaItem.id),
                          type: ArtworkType.AUDIO,
                          artworkFit: BoxFit.cover,
                          size: 1000,
                          quality: 100,
                          artworkWidth: double.infinity,
                          artworkHeight: double.infinity,
                          nullArtworkWidget: const Icon(Icons.music_note, size: 100, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Text(
                          mediaItem.title,
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          mediaItem.artist ?? "Desconhecido",
                          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 18),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: AudioProgressBar(audioHandler: widget.audioHandler),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 45), onPressed: widget.audioHandler.skipToPrevious),
                      const SizedBox(width: 20),
                      StreamBuilder<bool>(
                        stream: widget.audioHandler.playbackState.map((state) => state.playing),
                        builder: (context, snapshot) {
                          final playing = snapshot.data ?? false;
                          return GlassContainer(
                            borderRadius: 40,
                            child: IconButton(
                              icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 50),
                              onPressed: playing ? widget.audioHandler.pause : widget.audioHandler.play,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 20),
                      IconButton(icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 45), onPressed: widget.audioHandler.skipToNext),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      StreamBuilder<bool>(
                        stream: widget.audioHandler.isShufflingStream,
                        builder: (context, snapshot) {
                          final isShuffling = snapshot.data ?? false;
                          return IconButton(
                            icon: Icon(Icons.shuffle, color: isShuffling ? Colors.white : Colors.white38),
                            onPressed: () => widget.audioHandler.setShuffleMode(isShuffling ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all),
                          );
                        },
                      ),
                      
                      // O BOTÃO DE FAVORITO ENTRA AQUI, CENTRALIZADO ENTRE SHUFFLE E REPEAT
                      FavoriteButton(songId: mediaItem.id, size: 30),
                      
                      StreamBuilder<LoopMode>(
                        stream: widget.audioHandler.loopModeStream,
                        builder: (context, snapshot) {
                          final loopMode = snapshot.data ?? LoopMode.off;
                          IconData icon = loopMode == LoopMode.one ? Icons.repeat_one : Icons.repeat;
                          Color color = loopMode == LoopMode.off ? Colors.white38 : Colors.white;
                          
                          return IconButton(
                            icon: Icon(icon, color: color),
                            onPressed: () {
                              if (loopMode == LoopMode.off) widget.audioHandler.setRepeatMode(AudioServiceRepeatMode.all);
                              else if (loopMode == LoopMode.all) widget.audioHandler.setRepeatMode(AudioServiceRepeatMode.one);
                              else widget.audioHandler.setRepeatMode(AudioServiceRepeatMode.none);
                            },
                          );
                        },
                      ),
                    ],
                  ),
                  const Spacer(),
                  
                  // Base da tela: Saída de Áudio e Slider da Playlist
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // NOVO: Menu estilizado de Saída de Áudio
                        IconButton(
                          icon: const Icon(Icons.speaker_group, color: Colors.white54, size: 28),
                          tooltip: "Dispositivo de Áudio",
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: const Color(0xFF1C1C1E),
                              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                              builder: (context) {
                                return Padding(
                                  padding: const EdgeInsets.all(20.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text("Saída de Áudio Atual", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 20),
                                      // Fone Bluetooth (Simulação de UI Premium)
                                      ListTile(
                                        leading: const Icon(Icons.bluetooth_audio, color: Colors.blueAccent, size: 30),
                                        title: const Text("Dispositivo Bluetooth", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                        subtitle: const Text("Conectado • Bateria depende do sistema", style: TextStyle(color: Colors.white54)),
                                        trailing: const Icon(Icons.check_circle, color: Colors.blueAccent),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        tileColor: Colors.white.withOpacity(0.05),
                                      ),
                                      const SizedBox(height: 10),
                                      // Alto-falante do Celular
                                      ListTile(
                                        leading: const Icon(Icons.smartphone, color: Colors.white54, size: 30),
                                        title: const Text("Este Telefone", style: TextStyle(color: Colors.white54)),
                                        onTap: () => Navigator.pop(context),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        
                        GestureDetector(
                          onTap: () => _showPlaylist(context),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.keyboard_arrow_up, color: Colors.white70, size: 30),
                              Text("Lista", style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        
                        const SizedBox(width: 48), // Espaçador para centralizar a seta
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}