// lib/widgets/song_options_sheet.dart

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/playlist_manager.dart';
import 'favorite_button.dart';
import 'glass_container.dart';

class SongOptionsSheet {
  static Future<void> show(BuildContext context, SongModel song) async {
    final playlists = await PlaylistManager.getPlaylists();
    if (!context.mounted) return;

    final songIdStr = song.id.toString();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
            child: GlassContainer(
              borderRadius: 28,
              blur: 28,
              opacity: 0.76,
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Alça superior
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  // Cabeçalho com a música
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: QueryArtworkWidget(
                        id: song.id,
                        type: ArtworkType.AUDIO,
                        artworkWidth: 48,
                        artworkHeight: 48,
                        artworkFit: BoxFit.cover,
                        size: 200,
                        nullArtworkWidget: Container(
                          width: 48,
                          height: 48,
                          color: Colors.white.withOpacity(0.08),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white38,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    subtitle: Text(
                      song.artist ?? "Desconhecido",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.58),
                        fontSize: 13,
                      ),
                    ),
                    trailing: FavoriteButton(songId: songIdStr, size: 24),
                  ),

                  Divider(
                    height: 16,
                    thickness: 0.6,
                    indent: 20,
                    endIndent: 20,
                    color: Colors.white.withOpacity(0.14),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                    child: Text(
                      "ADICIONAR À PLAYLIST",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.52),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),

                  // Lista de Playlists
                  if (playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Text(
                        "Nenhuma playlist criada. Crie uma na aba 'Sob Medida'.",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 14,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(sheetContext).size.height * 0.4,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: playlists.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          thickness: 0.6,
                          indent: 68,
                          endIndent: 20,
                          color: Colors.white.withOpacity(0.10),
                        ),
                        itemBuilder: (context, index) {
                          final playlistName = playlists.keys.elementAt(index);
                          final songs = List<String>.from(playlists[playlistName]!);
                          final alreadyAdded = songs.contains(songIdStr);

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 2,
                            ),
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                alreadyAdded
                                    ? Icons.playlist_add_check_rounded
                                    : Icons.playlist_add_rounded,
                                color: alreadyAdded
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.75),
                                size: 22,
                              ),
                            ),
                            title: Text(
                              playlistName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              "${songs.length} música${songs.length == 1 ? '' : 's'}",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 12,
                              ),
                            ),
                            trailing: alreadyAdded
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.white.withOpacity(0.7),
                                    size: 20,
                                  )
                                : null,
                            onTap: () async {
                              if (!alreadyAdded) {
                                songs.add(songIdStr);
                                await PlaylistManager.savePlaylist(
                                  playlistName,
                                  songs,
                                );
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: const Color(0xFF141824),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: Colors.white.withOpacity(0.14),
                                          width: 0.8,
                                        ),
                                      ),
                                      content: Text(
                                        "Adicionada à $playlistName",
                                        style: const TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  );
                                }
                              }
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}