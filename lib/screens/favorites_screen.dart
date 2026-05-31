// lib/screens/favorites_screen.dart

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/audio_handler.dart';
import '../widgets/glass_container.dart';
import '../widgets/favorite_button.dart';
import '../widgets/song_options_sheet.dart';
import 'player_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final audioHandler = GetIt.instance<MyAudioHandler>();
  List<SongModel> _favoriteSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favoriteIds = prefs.getStringList('whale_music_favorites') ?? [];
    
    if (favoriteIds.isEmpty) {
      setState(() {
        _favoriteSongs = [];
        _isLoading = false;
      });
      return;
    }

    final allSongs = await _audioQuery.querySongs();
    final favSongs = allSongs.where((song) => favoriteIds.contains(song.id.toString())).toList();

    setState(() {
      _favoriteSongs = favSongs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: GlassContainer(
          borderRadius: 50,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text("Músicas Curtidas", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.red.shade900.withOpacity(0.5), Colors.black],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _favoriteSongs.isEmpty
                  ? const Center(child: Text("Você ainda não curtiu nenhuma música.", style: TextStyle(color: Colors.white70)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _favoriteSongs.length,
                      itemBuilder: (context, index) {
                        final song = _favoriteSongs[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: GlassContainer(
                            borderRadius: 14,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: QueryArtworkWidget(
                                  id: song.id,
                                  type: ArtworkType.AUDIO,
                                  nullArtworkWidget: Container(width: 48, height: 48, color: Colors.white10, child: const Icon(Icons.music_note, color: Colors.white30)),
                                ),
                              ),
                              title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                              subtitle: Text(song.artist ?? "Desconhecido", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FavoriteButton(songId: song.id.toString(), size: 22),
                                  IconButton(
                                    icon: const Icon(Icons.more_vert, color: Colors.white70),
                                    onPressed: () => SongOptionsSheet.show(context, song),
                                  ),
                                ],
                              ),
                              onTap: () {
                                audioHandler.loadPlaylist(_favoriteSongs);
                                audioHandler.skipToQueueItem(index);
                                Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                              },
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}