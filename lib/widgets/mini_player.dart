// lib/widgets/mini_player.dart

import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/audio_handler.dart';
import 'glass_container.dart';
import 'favorite_button.dart'; // Importamos nosso novo botão
import '../screens/player_screen.dart';

class MiniPlayer extends StatelessWidget {
  final MyAudioHandler audioHandler;

  const MiniPlayer({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        if (mediaItem == null) return const SizedBox.shrink();

        return SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)),
              );
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 12.0),
              child: GlassContainer(
                borderRadius: 20,
                child: Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: QueryArtworkWidget(
                          id: int.parse(mediaItem.id),
                          type: ArtworkType.AUDIO,
                          artworkWidth: 48,
                          artworkHeight: 48,
                          artworkFit: BoxFit.cover,
                          size: 300,
                          nullArtworkWidget: Container(
                            width: 48,
                            height: 48,
                            color: Colors.white10,
                            child: const Icon(Icons.music_note, color: Colors.white54),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              mediaItem.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              mediaItem.artist ?? "Desconhecido",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      
                      // O NOVO BOTÃO DE FAVORITO FUNCIONAL ENTRA AQUI
                      FavoriteButton(songId: mediaItem.id, size: 24),
                      
                      StreamBuilder<bool>(
                        stream: audioHandler.playbackState.map((state) => state.playing),
                        builder: (context, playSnapshot) {
                          final playing = playSnapshot.data ?? false;
                          return IconButton(
                            icon: Icon(
                              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                            onPressed: playing ? audioHandler.pause : audioHandler.play,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}