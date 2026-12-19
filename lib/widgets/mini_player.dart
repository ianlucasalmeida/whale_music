// lib/widgets/mini_player.dart

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../screens/player_screen.dart';
import '../services/audio_handler.dart';
import 'glass_container.dart';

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

        final int songId = int.tryParse(mediaItem.id) ?? 0;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 12.0),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlayerScreen(audioHandler: audioHandler),
                  ),
                );
              },
              child: GlassContainer(
                borderRadius: 32.0,
                blur: 28.0,
                opacity: 0.58,
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                child: Row(
                  children: [
                    // Capa compacta com cantos suaves
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22.0),
                      child: QueryArtworkWidget(
                        id: songId,
                        type: ArtworkType.AUDIO,
                        artworkWidth: 44,
                        artworkHeight: 44,
                        artworkFit: BoxFit.cover,
                        nullArtworkWidget: Container(
                          width: 44,
                          height: 44,
                          color: Colors.white.withOpacity(0.08),
                          child: const Icon(
                            Icons.music_note,
                            color: Colors.white54,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Título e Artista
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mediaItem.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mediaItem.artist ?? 'Desconhecido',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.65),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Controles compactos (Play/Pause e Avançar)
                    StreamBuilder<bool>(
                      stream: audioHandler.playbackState
                          .map((state) => state.playing)
                          .distinct(),
                      builder: (context, playSnapshot) {
                        final playing = playSnapshot.data ?? false;
                        return IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: playing ? audioHandler.pause : audioHandler.play,
                        );
                      },
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                      onPressed: audioHandler.skipToNext,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}