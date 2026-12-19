  // lib/screens/genre_details_screen.dart

import 'dart:typed_data';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:palette_generator/palette_generator.dart';
import '../services/audio_handler.dart';
import '../widgets/favorite_button.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_options_sheet.dart';
import 'artist_details_screen.dart';
import 'player_screen.dart';

class GenreDetailsScreen extends StatefulWidget {
  final GenreModel genre;

  const GenreDetailsScreen({super.key, required this.genre});

  @override
  State<GenreDetailsScreen> createState() => _GenreDetailsScreenState();
}

class _GenreDetailsScreenState extends State<GenreDetailsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

  List<SongModel> _genreSongs = [];
  Map<String, List<SongModel>> _artistsMap = {};
  Color _dominantColor = const Color(0xFF0A192F);
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGenreData();
  }

  Color _normalizeBackgroundColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    final lightness = hsl.lightness.clamp(0.14, 0.32);
    final saturation = hsl.saturation.clamp(0.25, 0.72);
    return hsl.withLightness(lightness).withSaturation(saturation).toColor();
  }

  Future<void> _loadGenreData() async {
    final songs = await _audioQuery.queryAudiosFrom(
      AudiosFromType.GENRE_ID,
      widget.genre.id,
    );

    final cleanSongs =
        songs.where((s) => !s.data.contains('WhatsApp')).toList();

    final Map<String, List<SongModel>> groupedByArtist = {};
    for (final song in cleanSongs) {
      final artistName =
          (song.artist != null && song.artist!.trim().isNotEmpty)
              ? song.artist!
              : 'Desconhecido';
      groupedByArtist.putIfAbsent(artistName, () => []).add(song);
    }

    if (!mounted) return;
    setState(() {
      _genreSongs = cleanSongs;
      _artistsMap = groupedByArtist;
      _isLoading = false;
    });

    if (cleanSongs.isNotEmpty) {
      _extractPalette(cleanSongs.first.id);
    }
  }

  Future<void> _extractPalette(int songId) async {
    try {
      final Uint8List? artwork = await _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
        size: 400,
        quality: 80,
      );
      if (artwork == null) return;

      final palette = await PaletteGenerator.fromImageProvider(
        MemoryImage(artwork),
      );
      final extracted = palette.dominantColor?.color;
      if (mounted && extracted != null) {
        setState(() {
          _dominantColor = _normalizeBackgroundColor(extracted);
        });
      }
    } catch (_) {}
  }

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _playSongs(
    List<SongModel> songs, {
    int initialIndex = 0,
    bool shuffle = false,
    bool openPlayer = false,
  }) async {
    if (songs.isEmpty) return;

    await _audioHandler.setShuffleMode(
      shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    await _audioHandler.loadPlaylist(
      songs,
      initialIndex: initialIndex,
      autoPlay: true,
    );

    if (openPlayer && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PlayerScreen(audioHandler: _audioHandler),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color darkerShade = Color.lerp(_dominantColor, Colors.black, 0.58)!;
    final artistNames = _artistsMap.keys.toList();

    return Scaffold(
      backgroundColor: darkerShade,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.55, 1.0],
            colors: [
              _dominantColor,
              Color.lerp(_dominantColor, Colors.black, 0.34)!,
              darkerShade,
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
                      // Barra superior flutuante (sem overflow)
                      SliverAppBar(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        pinned: true,
                        leadingWidth: 64,
                        leading: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12.0),
                            child: GlassContainer(
                              borderRadius: 50,
                              opacity: 0.42,
                              hasShadow: false,
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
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
                        ),
                      ),

                      // Cabeçalho do Gênero
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                          child: Column(
                            children: [
                              Container(
                                width: 136,
                                height: 136,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  color: Colors.white.withOpacity(0.10),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.16),
                                    width: 0.8,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.35),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.style_rounded,
                                  color: Colors.white,
                                  size: 60,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                widget.genre.genre,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "${artistNames.length} artista${artistNames.length == 1 ? '' : 's'} • ${_genreSongs.length} música${_genreSongs.length == 1 ? '' : 's'}",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.62),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (_genreSongs.isNotEmpty) ...[
                                const SizedBox(height: 22),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    GlassContainer(
                                      borderRadius: 50,
                                      opacity: 0.35,
                                      hasShadow: false,
                                      child: SizedBox(
                                        width: 46,
                                        height: 46,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          icon: const Icon(
                                            Icons.shuffle_rounded,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                          tooltip: 'Reprodução aleatória',
                                          onPressed: () => _playSongs(
                                            _genreSongs,
                                            shuffle: true,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    ElevatedButton.icon(
                                      onPressed: () => _playSongs(
                                        _genreSongs,
                                        shuffle: false,
                                      ),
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

                      // Agrupamento por Artistas dentro do Gênero
                      if (artistNames.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                                child: Text(
                                  "Artistas neste gênero",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 132,
                                child: ListView.separated(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: artistNames.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 16),
                                  itemBuilder: (context, index) {
                                    final artistName = artistNames[index];
                                    final artistSongs =
                                        _artistsMap[artistName]!;
                                    final coverSongId = artistSongs.first.id;

                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ArtistDetailsScreen(
                                              artistName: artistName,
                                            ),
                                          ),
                                        );
                                      },
                                      child: SizedBox(
                                        width: 86,
                                        child: Column(
                                          children: [
                                            ClipOval(
                                              child: QueryArtworkWidget(
                                                id: coverSongId,
                                                type: ArtworkType.AUDIO,
                                                artworkWidth: 74,
                                                artworkHeight: 74,
                                                artworkFit: BoxFit.cover,
                                                size: 300,
                                                nullArtworkWidget: Container(
                                                  width: 74,
                                                  height: 74,
                                                  color: Colors.white
                                                      .withOpacity(0.08),
                                                  child: const Icon(
                                                    Icons.person_rounded,
                                                    color: Colors.white38,
                                                    size: 32,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              artistName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              "${artistSongs.length} faixa${artistSongs.length == 1 ? '' : 's'}",
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.55),
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),

                      // Lista de Músicas do Gênero
                      if (_genreSongs.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(20, 4, 20, 10),
                                child: Text(
                                  "Músicas",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              Divider(
                                height: 1,
                                thickness: 0.6,
                                indent: 20,
                                endIndent: 20,
                                color: Colors.white.withOpacity(0.14),
                              ),
                            ],
                          ),
                        ),

                      if (_genreSongs.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 100),
                              child: Text(
                                "Nenhuma música encontrada neste gênero.",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final song = _genreSongs[index];
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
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
                                    onTap: () => _playSongs(
                                      _genreSongs,
                                      initialIndex: index,
                                      openPlayer: true,
                                    ),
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
                            childCount: _genreSongs.length,
                          ),
                        ),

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