// lib/screens/artist_details_screen.dart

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
import 'player_screen.dart';

class ArtistDetailsScreen extends StatefulWidget {
  final String artistName;
  final int? artistId;

  const ArtistDetailsScreen({
    super.key,
    required this.artistName,
    this.artistId,
  });

  @override
  State<ArtistDetailsScreen> createState() => _ArtistDetailsScreenState();
}

class _ArtistDetailsScreenState extends State<ArtistDetailsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

  List<SongModel> _artistSongs = [];
  Map<String, List<SongModel>> _albumsMap = {};
  Color _dominantColor = const Color(0xFF0A192F);
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArtistData();
  }

  Color _normalizeBackgroundColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    final lightness = hsl.lightness.clamp(0.14, 0.32);
    final saturation = hsl.saturation.clamp(0.25, 0.72);
    return hsl.withLightness(lightness).withSaturation(saturation).toColor();
  }

  Future<void> _loadArtistData() async {
    final allSongs = await _audioQuery.querySongs();
    final targetName = widget.artistName.trim().toLowerCase();

    final songs = allSongs.where((s) {
      if (s.data.contains('WhatsApp')) return false;
      return (s.artist ?? '').trim().toLowerCase() == targetName;
    }).toList();

    final Map<String, List<SongModel>> albums = {};
    for (final song in songs) {
      final albumName = (song.album != null && song.album!.trim().isNotEmpty)
          ? song.album!
          : 'Singles';
      albums.putIfAbsent(albumName, () => []).add(song);
    }

    if (!mounted) return;
    setState(() {
      _artistSongs = songs;
      _albumsMap = albums;
      _isLoading = false;
    });

    if (songs.isNotEmpty) {
      _extractPalette(songs.first.id);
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
    final albumNames = _albumsMap.keys.toList();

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

                      // Cabeçalho do Artista
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                          child: Column(
                            children: [
                              Container(
                                width: 156,
                                height: 156,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.42),
                                      blurRadius: 30,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: _buildArtistAvatar(),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                widget.artistName,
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
                                "${albumNames.length} álbum${albumNames.length == 1 ? '' : 'ns'} • ${_artistSongs.length} música${_artistSongs.length == 1 ? '' : 's'}",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.62),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (_artistSongs.isNotEmpty) ...[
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
                                            _artistSongs,
                                            shuffle: true,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    ElevatedButton.icon(
                                      onPressed: () => _playSongs(
                                        _artistSongs,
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

                      // Carrossel de Álbuns do Artista
                      if (albumNames.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                                child: Text(
                                  "Álbuns",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 196,
                                child: ListView.separated(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: albumNames.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 14),
                                  itemBuilder: (context, index) {
                                    final albumTitle = albumNames[index];
                                    final albumSongs = _albumsMap[albumTitle]!;
                                    final coverSongId = albumSongs.first.id;

                                    return GestureDetector(
                                      onTap: () => _playSongs(
                                        albumSongs,
                                        initialIndex: 0,
                                        openPlayer: true,
                                      ),
                                      child: SizedBox(
                                        width: 132,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: QueryArtworkWidget(
                                                id: coverSongId,
                                                type: ArtworkType.AUDIO,
                                                artworkWidth: 132,
                                                artworkHeight: 132,
                                                artworkFit: BoxFit.cover,
                                                size: 400,
                                                nullArtworkWidget: Container(
                                                  width: 132,
                                                  height: 132,
                                                  color: Colors.white
                                                      .withOpacity(0.08),
                                                  child: const Icon(
                                                    Icons.album_rounded,
                                                    color: Colors.white30,
                                                    size: 42,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              albumTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              "${albumSongs.length} faixa${albumSongs.length == 1 ? '' : 's'}",
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.55),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 18),
                            ],
                          ),
                        ),

                      // Título da seção de músicas
                      if (_artistSongs.isNotEmpty)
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

                      // Lista de Músicas
                      if (_artistSongs.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 100),
                              child: Text(
                                "Nenhuma música encontrada para este artista.",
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
                              final song = _artistSongs[index];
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
                                      "${song.album ?? "Single"} • ${_formatDuration(song.duration)}",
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
                                      _artistSongs,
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
                            childCount: _artistSongs.length,
                          ),
                        ),

                      // Espaço para o MiniPlayer flutuante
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

  Widget _buildArtistAvatar() {
    if (_artistSongs.isNotEmpty) {
      return QueryArtworkWidget(
        id: _artistSongs.first.id,
        type: ArtworkType.AUDIO,
        artworkWidth: 156,
        artworkHeight: 156,
        artworkFit: BoxFit.cover,
        size: 600,
        nullArtworkWidget: _buildAvatarFallback(),
      );
    }
    if (widget.artistId != null) {
      return QueryArtworkWidget(
        id: widget.artistId!,
        type: ArtworkType.ARTIST,
        artworkWidth: 156,
        artworkHeight: 156,
        artworkFit: BoxFit.cover,
        size: 600,
        nullArtworkWidget: _buildAvatarFallback(),
      );
    }
    return _buildAvatarFallback();
  }

  Widget _buildAvatarFallback() {
    return Container(
      width: 156,
      height: 156,
      color: Colors.white.withOpacity(0.10),
      child: const Icon(
        Icons.person_rounded,
        color: Colors.white54,
        size: 68,
      ),
    );
  }
}