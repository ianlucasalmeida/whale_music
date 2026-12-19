// lib/screens/home_screen.dart

import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/audio_handler.dart';
import '../widgets/app_drawer.dart';
import '../widgets/favorite_button.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_options_sheet.dart';
import 'album_details_screen.dart';
import 'artist_details_screen.dart';
import 'genre_details_screen.dart';
import 'player_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final audioHandler = GetIt.instance<MyAudioHandler>();

  HomeViewType _currentView = HomeViewType.albums;

  List<SongModel> _songs = [];
  List<AlbumModel> _albums = [];
  List<ArtistModel> _artists = [];
  List<GenreModel> _genres = [];
  SongModel? _randomSuggestion;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    requestPermissionsAndFetch();
  }

  Future<void> requestPermissionsAndFetch() async {
    final status = await Permission.audio.request();
    if (status.isGranted) {
      final songs = await _audioQuery.querySongs();
      final albums =
          await _audioQuery.queryAlbums(sortType: AlbumSortType.ARTIST);
      final artists = await _audioQuery.queryArtists();
      final genres = await _audioQuery.queryGenres();

      final cleanSongs =
          songs.where((s) => !s.data.contains('WhatsApp')).toList();
      final suggestion = cleanSongs.isNotEmpty
          ? cleanSongs[Random().nextInt(cleanSongs.length)]
          : null;

      if (mounted) {
        setState(() {
          _songs = cleanSongs;
          _albums = albums;
          _artists = artists;
          _genres = genres;
          _randomSuggestion = suggestion;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _showRandomArtist() {
    if (_artists.isEmpty) return;
    final artist = _artists[Random().nextInt(_artists.length)];

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.12), width: 0.8),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Descubra este Artista",
              style: TextStyle(
                color: Colors.white.withOpacity(0.65),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              width: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(60),
                child: QueryArtworkWidget(
                  id: artist.id,
                  type: ArtworkType.ARTIST,
                  artworkFit: BoxFit.cover,
                  nullArtworkWidget: Container(
                    color: Colors.white.withOpacity(0.08),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 56,
                      color: Colors.white30,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              artist.artist,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              "${artist.numberOfTracks} músicas • ${artist.numberOfAlbums} álbuns",
              style: TextStyle(
                color: Colors.white.withOpacity(0.55),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ArtistDetailsScreen(
                          artistName: artist.artist,
                          artistId: artist.id,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    "Ver Artista",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF141418),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    final songs = await _audioQuery.queryAudiosFrom(
                      AudiosFromType.ARTIST_ID,
                      artist.id,
                    );
                    if (songs.isNotEmpty) {
                      await audioHandler.setShuffleMode(
                        AudioServiceShuffleMode.all,
                      );
                      await audioHandler.loadPlaylist(
                        songs,
                        initialIndex: 0,
                        autoPlay: true,
                      );
                      if (!mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              PlayerScreen(audioHandler: audioHandler),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    "Ouvir Agora",
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getTypeLabel(HomeViewType type) {
    switch (type) {
      case HomeViewType.albums:
        return "Álbuns";
      case HomeViewType.artists:
        return "Artistas";
      case HomeViewType.songs:
        return "Músicas";
      case HomeViewType.genres:
        return "Gêneros";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(audioHandler: audioHandler),
      backgroundColor: const Color(0xFF020C1B),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A192F),
              Color(0xFF020C1B),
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
                      // Barra de navegação flutuante em pílula (estilo Apple)
                      SliverAppBar(
                        floating: true,
                        snap: true,
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        automaticallyImplyLeading: false,
                        toolbarHeight: 74,
                        titleSpacing: 16,
                        title: Row(
                          children: [
                            // Pílula central: Menu + Abas + Busca
                            Expanded(
                              child: GlassContainer(
                                borderRadius: 30,
                                blur: 26,
                                opacity: 0.55,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    Builder(
                                      builder: (context) => IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.menu_rounded,
                                          color: Colors.white,
                                          size: 21,
                                        ),
                                        onPressed: () =>
                                            Scaffold.of(context).openDrawer(),
                                      ),
                                    ),
                                    Expanded(
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        physics: const BouncingScrollPhysics(),
                                        child: Row(
                                          children:
                                              HomeViewType.values.map((type) {
                                            final isSelected =
                                                _currentView == type;
                                            return GestureDetector(
                                              onTap: () => setState(
                                                () => _currentView = type,
                                              ),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 220,
                                                ),
                                                curve: Curves.easeOut,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 2,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? Colors.white
                                                          .withOpacity(0.18)
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  _getTypeLabel(type),
                                                  style: TextStyle(
                                                    color: isSelected
                                                        ? Colors.white
                                                        : Colors.white
                                                            .withOpacity(0.68),
                                                    fontSize: 13,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.search_rounded,
                                        color: Colors.white,
                                        size: 21,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const SearchScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Botão circular independente (Artista Aleatório)
                            GlassContainer(
                              borderRadius: 50,
                              blur: 26,
                              opacity: 0.55,
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.casino_rounded,
                                    color: Colors.white,
                                    size: 21,
                                  ),
                                  tooltip: 'Descobrir artista',
                                  onPressed: _showRandomArtist,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Card de Sugestão Aleatória (apenas na aba principal de Álbuns)
                      if (_currentView == HomeViewType.albums &&
                          _randomSuggestion != null) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                            child: Text(
                              "Sugestão para agora",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: _buildSuggestionCard()),
                      ],

                      // Título da seção atual
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                          child: Text(
                            _getTypeLabel(_currentView),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                      ),

                      _buildCurrentView(),

                      // Espaço inferior para o MiniPlayer flutuante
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

  Widget _buildCurrentView() {
    switch (_currentView) {
      case HomeViewType.albums:
        return _buildAlbumGrid(_albums);
      case HomeViewType.artists:
        return _buildArtistList(_artists);
      case HomeViewType.songs:
        return _buildSongList(_songs);
      case HomeViewType.genres:
        return _buildGenreList(_genres);
    }
  }

  Widget _buildSuggestionCard() {
    final song = _randomSuggestion!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: GlassContainer(
        borderRadius: 18,
        opacity: 0.42,
        hasShadow: false,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            final index = _songs.indexWhere((s) => s.id == song.id);
            await audioHandler.loadPlaylist(
              _songs,
              initialIndex: index != -1 ? index : 0,
              autoPlay: true,
            );
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PlayerScreen(audioHandler: audioHandler),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: QueryArtworkWidget(
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    artworkWidth: 54,
                    artworkHeight: 54,
                    artworkFit: BoxFit.cover,
                    nullArtworkWidget: Container(
                      width: 54,
                      height: 54,
                      color: Colors.white.withOpacity(0.08),
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white38,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        song.artist ?? "Desconhecido",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.62),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF141418),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlbumGrid(List<AlbumModel> albums) {
    if (albums.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              "Nenhum álbum encontrado",
              style: TextStyle(color: Colors.white38),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 18,
          crossAxisSpacing: 16,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final album = albums[index];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AlbumDetailsScreen(album: album),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.32),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: QueryArtworkWidget(
                        id: album.id,
                        type: ArtworkType.ALBUM,
                        artworkFit: BoxFit.cover,
                        artworkWidth: double.infinity,
                        artworkHeight: double.infinity,
                        nullArtworkWidget: Container(
                          color: Colors.white.withOpacity(0.06),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white30,
                            size: 48,
                          ),
                        ),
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
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  album.artist ?? "Desconhecido",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
              ],
            ),
          );
        }, childCount: albums.length),
      ),
    );
  }

  Widget _buildSongList(List<SongModel> songs) {
    if (songs.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              "Nenhuma música encontrada",
              style: TextStyle(color: Colors.white38),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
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
                color: Colors.white.withOpacity(0.12),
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
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 12,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FavoriteButton(songId: song.id.toString(), size: 20),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white.withOpacity(0.7),
                      size: 20,
                    ),
                    onPressed: () => SongOptionsSheet.show(context, song),
                  ),
                ],
              ),
              onTap: () async {
                await audioHandler.loadPlaylist(
                  songs,
                  initialIndex: index,
                  autoPlay: true,
                );
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        PlayerScreen(audioHandler: audioHandler),
                  ),
                );
              },
              onLongPress: () => SongOptionsSheet.show(context, song),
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
      }, childCount: songs.length),
    );
  }

  Widget _buildArtistList(List<ArtistModel> artists) {
    if (artists.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              "Nenhum artista encontrado",
              style: TextStyle(color: Colors.white38),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final artist = artists[index];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (index == 0)
              Divider(
                height: 1,
                thickness: 0.6,
                indent: 20,
                endIndent: 20,
                color: Colors.white.withOpacity(0.12),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 4.0,
              ),
              leading: CircleAvatar(
                radius: 23,
                backgroundColor: Colors.white.withOpacity(0.08),
                child: ClipOval(
                  child: QueryArtworkWidget(
                    id: artist.id,
                    type: ArtworkType.ARTIST,
                    artworkWidth: 46,
                    artworkHeight: 46,
                    artworkFit: BoxFit.cover,
                    nullArtworkWidget: const Icon(
                      Icons.person_rounded,
                      color: Colors.white38,
                    ),
                  ),
                ),
              ),
              title: Text(
                artist.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                "${artist.numberOfTracks} músicas • ${artist.numberOfAlbums} álbuns",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 12,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.35),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArtistDetailsScreen(
                      artistName: artist.artist,
                      artistId: artist.id,
                    ),
                  ),
                );
              },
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
      }, childCount: artists.length),
    );
  }

  Widget _buildGenreList(List<GenreModel> genres) {
    if (genres.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              "Nenhum gênero encontrado",
              style: TextStyle(color: Colors.white38),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final genre = genres[index];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (index == 0)
              Divider(
                height: 1,
                thickness: 0.6,
                indent: 20,
                endIndent: 20,
                color: Colors.white.withOpacity(0.12),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 4.0,
              ),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.style_rounded,
                  color: Colors.white54,
                  size: 22,
                ),
              ),
              title: Text(
                genre.genre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                "${genre.numOfSongs} faixas",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 12,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.35),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GenreDetailsScreen(genre: genre),
                  ),
                );
              },
            ),
            Divider(
              height: 1,
              thickness: 0.6,
              indent: 78,
              endIndent: 20,
              color: Colors.white.withOpacity(0.10),
            ),
          ],
        );
      }, childCount: genres.length),
    );
  }
}

enum HomeViewType { albums, artists, songs, genres }