// lib/widgets/song_options_sheet.dart

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/playlist_manager.dart';
import 'favorite_button.dart';

class SongOptionsSheet {
  static void show(BuildContext context, SongModel song) async {
    final playlists = await PlaylistManager.getPlaylists();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cabeçalho com a música
              ListTile(
                leading: QueryArtworkWidget(id: song.id, type: ArtworkType.AUDIO, size: 100),
                title: Text(song.title, maxLines: 1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text(song.artist ?? "Desconhecido", maxLines: 1, style: const TextStyle(color: Colors.white54)),
                trailing: FavoriteButton(songId: song.id.toString()), // O botão de favorito aqui!
              ),
              const Divider(color: Colors.white24),
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("Adicionar à Playlist", style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
              // Lista de Playlists
              if (playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text("Nenhuma playlist criada. Vá na aba 'Sob Medida'.", style: TextStyle(color: Colors.white54)),
                )
              else
                ...playlists.keys.map((playlistName) {
                  return ListTile(
                    leading: const Icon(Icons.playlist_add, color: Colors.white),
                    title: Text(playlistName, style: const TextStyle(color: Colors.white)),
                    onTap: () async {
                      List<String> songs = playlists[playlistName]!;
                      if (!songs.contains(song.id.toString())) {
                        songs.add(song.id.toString());
                        await PlaylistManager.savePlaylist(playlistName, songs);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Adicionada à $playlistName")));
                      }
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
            ],
          ),
        );
      },
    );
  }
}