// lib/screens/favorites_screen.dart

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/audio_handler.dart';
import '../widgets/favorite_button.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_options_sheet.dart';
import 'player_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

  List<SongModel> _favoriteSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favoriteIds =
        prefs.getStringList('whale_music_favorites') ?? [];

    if (favoriteIds.isEmpty) {
      if (!mounted) return;
      setState(() {
        _favoriteSongs = [];
        _isLoading = false;
      });
      return;
    }

    final allSongs = await _audioQuery.querySongs();
    final favSongs = allSongs
        .where((song) => favoriteIds.contains(song.id.toString()))
        .toList();

    if (!mounted) return;
    setState(() {
      _favoriteSongs = favSongs;
      _isLoading = false;
    });
  }

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _playAll({bool shuffle = false}) async {
    if (_favoriteSongs.isEmpty) return;
    await _audioHandler.loadPlaylist(_favoriteSongs);
    await _audioHandler.setShuffleMode(
      shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    await _audioHandler.skipToQueueItem(0);
    await _audioHandler.play();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09060A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.55, 1.0],
            colors: [
              Color(0xFF4A0E1C),
              Color(0xFF1F0810),
              Color(0xFF09060A),
            ],
          ),
        ),
        child: Stack(
          children: [
            _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Barra superior flutuante limpa
                      SliverAppBar(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        pinned: true,
                        leadingWidth: 64,
                        leading: Padding(
                          padding: const EdgeInsets.only(
                            left: 16.0,
                            top: 6.0,
                            bottom: 6.0,
                          ),
                          child: GlassContainer(
                            borderRadius: 50,
                            opacity: 0.42,
                            hasShadow: false,
                            child: IconButton(
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ),
                      ),

                      // Cabeçalho de Favoritos
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                          child: Column(
                            children: [
                              Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFD9385A),
                                      Color(0xFF7A1229),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.4),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 68,
                                ),
                              ),
                              const SizedBox(height: 22),
                              const Text(
                                "Músicas Curtidas",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "${_favoriteSongs.length} música${_favoriteSongs.length == 1 ? '' : 's'}",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: 13,
                                ),
                              ),
                              if (_favoriteSongs.isNotEmpty) ...[
                                const SizedBox(height: 22),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    GlassContainer(
                                      borderRadius: 50,
                                      opacity: 0.35,
                                      hasShadow: false,
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.shuffle_rounded,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                        tooltip: 'Reprodução aleatória',
                                        onPressed: () =>
                                            _playAll(shuffle: true),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    ElevatedButton.icon(
                                      onPressed: () => _playAll(shuffle: false),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor:
                                            const Color(0xFF141418),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 34,
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(30),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 24,
                                      ),
                                      label: const Text(
                                        "Play",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Lista de músicas curtidas ou estado vazio
                      if (_favoriteSongs.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 100),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.favorite_border_rounded,
                                    color: Colors.white.withOpacity(0.24),
                                    size: 48,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    "Você ainda não curtiu nenhuma música.",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final song = _favoriteSongs[index];
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (index == 0)
                                    Divider(
                                      height: 1,
                                      thickness: 0.6,
                                      indent: 20,
                                      endIndent: 20,
                                      color: Colors.white.withOpacity(0.14),
                                    ),
                                  ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20.0,
                                      vertical: 2.0,
                                    ),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: QueryArtworkWidget(
                                        id: song.id,
                                        type: ArtworkType.AUDIO,
                                        artworkWidth: 46,
                                        artworkHeight: 46,
                                        artworkFit: BoxFit.cover,
                                        nullArtworkWidget: Container(
                                          width: 46,
                                          height: 46,
                                          color: Colors.white.withOpacity(0.08),
                                          child: const Icon(
                                            Icons.music_note_rounded,
                                            color: Colors.white30,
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
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    subtitle: Text(
                                      "${song.artist ?? "Desconhecido"} • ${_formatDuration(song.duration)}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.58),
                                        fontSize: 12,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        FavoriteButton(
                                          songId: song.id.toString(),
                                          size: 20,
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          icon: Icon(
                                            Icons.more_vert_rounded,
                                            color:
                                                Colors.white.withOpacity(0.75),
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              SongOptionsSheet.show(
                                            context,
                                            song,
                                          ),
                                        ),
                                      ],
                                    ),
                                    onTap: () async {
                                      await _audioHandler
                                          .loadPlaylist(_favoriteSongs);
                                      await _audioHandler
                                          .skipToQueueItem(index);
                                      if (!context.mounted) return;
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => PlayerScreen(
                                            audioHandler: _audioHandler,
                                          ),
                                        ),
                                      );
                                    },
                                    onLongPress: () =>
                                        SongOptionsSheet.show(context, song),
                                  ),
                                  Divider(
                                    height: 1,
                                    thickness: 0.6,
                                    indent: 80,
                                    endIndent: 20,
                                    color: Colors.white.withOpacity(0.10),
                                  ),
                                ],
                              );
                            },
                            childCount: _favoriteSongs.length,
                          ),
                        ),

                      // Espaço inferior para o MiniPlayer flutuante
                      const SliverToBoxAdapter(child: SizedBox(height: 110)),
                    ],
                  ),

            // MiniPlayer flutuante
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MiniPlayer(audioHandler: _audioHandler),
            ),
          ],
        ),
      ),
    );
  }
}