// lib/screens/album_details_screen.dart

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:whale_music/helpers/color_helper.dart';
import 'package:whale_music/screens/artist_details_screen.dart';
import 'package:whale_music/screens/player_screen.dart';
import 'package:whale_music/services/audio_handler.dart';
import 'package:whale_music/services/service_locator.dart';
import 'package:whale_music/widgets/glass_container.dart';
import 'package:whale_music/widgets/mini_player.dart';
import 'package:whale_music/widgets/song_options_sheet.dart';

class AlbumDetailsScreen extends StatefulWidget {
  final AlbumModel album;
  const AlbumDetailsScreen({super.key, required this.album});

  @override
  State<AlbumDetailsScreen> createState() => _AlbumDetailsScreenState();
}

class _AlbumDetailsScreenState extends State<AlbumDetailsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler audioHandler = getIt<MyAudioHandler>();

  Color _dominantColor = const Color(0xFF0A192F);
  late Future<List<SongModel>> _songsFuture;
  late Future<List<AlbumModel>> _otherAlbumsFuture;

  @override
  void initState() {
    super.initState();
    _songsFuture = _audioQuery.queryAudiosFrom(
      AudiosFromType.ALBUM_ID,
      widget.album.id,
    );
    _otherAlbumsFuture = _fetchOtherAlbumsByArtist();
    _updateColor();
  }

  Future<void> _updateColor() async {
    final artwork = await _audioQuery.queryArtwork(
      widget.album.id,
      ArtworkType.ALBUM,
      size: 600,
      quality: 85,
    );
    if (artwork != null && mounted) {
      final color = await ColorHelper.getDominantColor(MemoryImage(artwork));
      setState(() {
        _dominantColor = _normalizeBackgroundColor(color);
      });
    }
  }

  // Garante contraste legível para textos brancos mesmo em capas muito claras
  Color _normalizeBackgroundColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    final lightness = hsl.lightness.clamp(0.16, 0.36);
    final saturation = hsl.saturation.clamp(0.25, 0.78);
    return hsl.withLightness(lightness).withSaturation(saturation).toColor();
  }

  Future<List<AlbumModel>> _fetchOtherAlbumsByArtist() async {
    if (widget.album.artistId == null) return [];
    final allAlbums = await _audioQuery.queryAlbums();
    return allAlbums
        .where(
          (album) =>
              album.artistId == widget.album.artistId &&
              album.id != widget.album.id,
        )
        .toList();
  }

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _playAlbum({bool shuffle = false}) async {
    final songs = await _songsFuture;
    if (songs.isEmpty) return;

    await audioHandler.setShuffleMode(
      shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    await audioHandler.loadPlaylist(
      songs,
      initialIndex: 0,
      autoPlay: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color darkerShade = Color.lerp(_dominantColor, Colors.black, 0.42)!;

    return Scaffold(
      backgroundColor: darkerShade,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.65, 1.0],
            colors: [
              _dominantColor,
              Color.lerp(_dominantColor, Colors.black, 0.22)!,
              darkerShade,
            ],
          ),
        ),
        child: Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Barra superior flutuante limpa (sem overflow)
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

                // Cabeçalho do Álbum
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 28.0),
                    child: Column(
                      children: [
                        Container(
                          width: 230,
                          height: 230,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.38),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: QueryArtworkWidget(
                              id: widget.album.id,
                              type: ArtworkType.ALBUM,
                              artworkWidth: 230,
                              artworkHeight: 230,
                              artworkFit: BoxFit.cover,
                              size: 800,
                              quality: 95,
                              nullArtworkWidget: Container(
                                color: Colors.white.withOpacity(0.08),
                                child: const Icon(
                                  Icons.music_note_rounded,
                                  size: 84,
                                  color: Colors.white38,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Título do álbum
                        Text(
                          widget.album.album,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Artista clicável (abre ArtistDetailsScreen)
                        if (widget.album.artist != null)
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ArtistDetailsScreen(
                                    artistName: widget.album.artist!,
                                    artistId: widget.album.artistId,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    widget.album.artist!,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.85),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white.withOpacity(0.6),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 4),

                        // Contagem de faixas
                        Text(
                          "${widget.album.numOfSongs} música${widget.album.numOfSongs == 1 ? '' : 's'}",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.58),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Linha de Ações (sem overflow)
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
                                  onPressed: () => _playAlbum(shuffle: true),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            ElevatedButton.icon(
                              onPressed: () => _playAlbum(shuffle: false),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF141418),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 34,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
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
                            const SizedBox(width: 14),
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
                                    Icons.queue_music_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  tooltip: 'Abrir reprodutor',
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => PlayerScreen(
                                          audioHandler: audioHandler,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Lista de faixas limpa
                FutureBuilder<List<SongModel>>(
                  future: _songsFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Center(
                            child:
                                CircularProgressIndicator(color: Colors.white),
                          ),
                        ),
                      );
                    }

                    final songs = snapshot.data!;
                    if (songs.isEmpty) {
                      return const SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Text(
                              "Nenhuma música encontrada neste álbum.",
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      );
                    }

                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final song = songs[index];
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
                                leading: SizedBox(
                                  width: 28,
                                  child: Text(
                                    "${index + 1}",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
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
                                  song.artist ?? "Desconhecido",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.62),
                                    fontSize: 12,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _formatDuration(song.duration),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        Icons.more_vert_rounded,
                                        color: Colors.white.withOpacity(0.75),
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          SongOptionsSheet.show(context, song),
                                    ),
                                  ],
                                ),
                                onTap: () async {
                                  await audioHandler.loadPlaylist(
                                    songs,
                                    initialIndex: index,
                                    autoPlay: true,
                                  );
                                  if (!context.mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PlayerScreen(
                                        audioHandler: audioHandler,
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
                                indent: 64,
                                endIndent: 20,
                                color: Colors.white.withOpacity(0.12),
                              ),
                            ],
                          );
                        },
                        childCount: songs.length,
                      ),
                    );
                  },
                ),

                // Seção "Mais deste artista"
                FutureBuilder<List<AlbumModel>>(
                  future: _otherAlbumsFuture,
                  builder: (context, snapshot) {
                    final otherAlbums = snapshot.data ?? [];
                    if (otherAlbums.isEmpty) {
                      return const SliverToBoxAdapter(child: SizedBox.shrink());
                    }

                    return SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 32, 20, 14),
                            child: Text(
                              "Mais deste artista",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 215,
                            child: ListView.builder(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20.0),
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: otherAlbums.length,
                              itemBuilder: (context, index) {
                                final album = otherAlbums[index];
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AlbumDetailsScreen(album: album),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: 148,
                                    margin: EdgeInsets.only(
                                      right: index == otherAlbums.length - 1
                                          ? 0
                                          : 14,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: QueryArtworkWidget(
                                            id: album.id,
                                            type: ArtworkType.ALBUM,
                                            artworkWidth: 148,
                                            artworkHeight: 148,
                                            artworkFit: BoxFit.cover,
                                            size: 400,
                                            quality: 85,
                                            nullArtworkWidget: Container(
                                              width: 148,
                                              height: 148,
                                              color: Colors.white
                                                  .withOpacity(0.08),
                                              child: const Icon(
                                                Icons.music_note_rounded,
                                                size: 46,
                                                color: Colors.white30,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          album.album,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "${album.numOfSongs} música${album.numOfSongs == 1 ? '' : 's'}",
                                          style: TextStyle(
                                            color:
                                                Colors.white.withOpacity(0.58),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Espaço inferior para a lista rolar livremente por trás do MiniPlayer flutuante
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),

            // MiniPlayer em pílula flutuante
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MiniPlayer(audioHandler: audioHandler),
            ),
          ],
        ),
      ),
    );
  }
}