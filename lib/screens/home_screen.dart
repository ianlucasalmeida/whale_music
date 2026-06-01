// lib/screens/home_screen.dart

import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/audio_handler.dart';
import 'player_screen.dart';
import 'album_details_screen.dart';
import 'search_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_options_sheet.dart';
import '../widgets/favorite_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final audioHandler = GetIt.instance<MyAudioHandler>();
  
  HomeViewType _currentView = HomeViewType.albums;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  List<SongModel> _songs = [];
  List<AlbumModel> _albums = [];
  List<ArtistModel> _artists = [];
  List<GenreModel> _genres = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
    requestPermissionsAndFetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void requestPermissionsAndFetch() async {
    final status = await Permission.audio.request();
    if (status.isGranted) {
      _songs = await _audioQuery.querySongs();
      _albums = await _audioQuery.queryAlbums(sortType: AlbumSortType.ARTIST);
      _artists = await _audioQuery.queryArtists();
      _genres = await _audioQuery.queryGenres();
      if (mounted) setState(() { _isLoading = false; });
    } else {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  void _showRandomArtist() {
    if (_artists.isEmpty) return;
    final random = Random();
    final artist = _artists[random.nextInt(_artists.length)];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Descubra este Artista!", style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 15),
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
                    color: Colors.white10,
                    child: const Icon(Icons.person, size: 60, color: Colors.white24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            Text(artist.artist, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text("${artist.numberOfTracks} Músicas • ${artist.numberOfAlbums} Álbuns", style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(context);
                List<SongModel> songs = await _audioQuery.queryAudiosFrom(AudiosFromType.ARTIST_ID, artist.id);
                if (songs.isNotEmpty) {
                  await audioHandler.loadPlaylist(songs);
                  await audioHandler.setShuffleMode(AudioServiceShuffleMode.all);
                  audioHandler.skipToQueueItem(0);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                }
              },
              child: const Text("Ouvir Agora", style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(audioHandler: audioHandler),
      backgroundColor: const Color(0xFF020C1B), // Cor de fallback
      body: Container(
        // Identidade Visual Ativada: Degradê azul escuro em todo o ecossistema
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A192F), // Azul Meia-Noite Profundo
              Color(0xFF020C1B), // Escuridão Azulada
            ],
          ),
        ),
        child: Stack(
          children: [
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SafeArea(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                Builder(
                                  builder: (context) => GlassContainer(
                                    borderRadius: 50,
                                    child: IconButton(
                                      icon: const Icon(Icons.menu, color: Colors.white),
                                      onPressed: () => Scaffold.of(context).openDrawer(),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                GlassContainer(
                                  borderRadius: 50,
                                  child: IconButton(
                                    icon: const Icon(Icons.casino, color: Colors.white),
                                    onPressed: _showRandomArtist,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: GlassContainer(
                              borderRadius: 16,
                              child: TextField(
                                controller: _searchController,
                                style: const TextStyle(color: Colors.white),
                                readOnly: true,
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
                                },
                                decoration: const InputDecoration(
                                  hintText: "Buscar músicas, álbuns, artistas...",
                                  hintStyle: TextStyle(color: Colors.white38),
                                  prefixIcon: Icon(Icons.search, color: Colors.white54),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                            ),
                          ),
                        ),

                        if (_searchQuery.isEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                              child: Text("Sugestão Aleatória", style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          SliverToBoxAdapter(child: _buildSuggestionCard()),
                        ],

                        _buildViewSelector(),
                        _buildCurrentFilteredView(),
                        
                        const SliverToBoxAdapter(child: SizedBox(height: 100)), 
                      ],
                    ),
                  ),
            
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

  Widget _buildViewSelector() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: HomeViewType.values.map((type) {
              final isSelected = _currentView == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: GestureDetector(
                  onTap: () => setState(() => _currentView = type),
                  child: Opacity(
                    opacity: isSelected ? 1.0 : 0.5,
                    child: GlassContainer(
                      borderRadius: 20,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: Text(
                          _getTypeLabel(type),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white60,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  String _getTypeLabel(HomeViewType type) {
    switch (type) {
      case HomeViewType.albums: return "Álbuns";
      case HomeViewType.artists: return "Artistas";
      case HomeViewType.songs: return "Músicas";
      case HomeViewType.genres: return "Gêneros";
    }
  }

  Widget _buildCurrentFilteredView() {
    final query = _searchQuery.toLowerCase();
    switch (_currentView) {
      case HomeViewType.albums:
        final filtered = _albums.where((a) => a.album.toLowerCase().contains(query)).toList();
        return _buildAlbumGrid(filtered);
      case HomeViewType.artists:
        final filtered = _artists.where((a) => a.artist.toLowerCase().contains(query)).toList();
        return _buildArtistList(filtered);
      case HomeViewType.songs:
        final filtered = _songs.where((s) => s.title.toLowerCase().contains(query) && !s.data.contains('WhatsApp')).toList();
        return _buildSongList(filtered);
      case HomeViewType.genres:
        final filtered = _genres.where((g) => g.genre.toLowerCase().contains(query)).toList();
        return _buildGenreList(filtered);
    }
  }

  Widget _buildSuggestionCard() {
    if (_songs.isEmpty) return const SizedBox.shrink();
    final cleanSongs = _songs.where((s) => !s.data.contains('WhatsApp')).toList();
    if (cleanSongs.isEmpty) return const SizedBox.shrink();
    final randomSong = cleanSongs[Random().nextInt(cleanSongs.length)];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GlassContainer(
        borderRadius: 16,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await audioHandler.loadPlaylist(cleanSongs);
            final index = cleanSongs.indexWhere((s) => s.id == randomSong.id);
            if (index != -1) audioHandler.skipToQueueItem(index);
            Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
          },
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: QueryArtworkWidget(
                    id: randomSong.id, 
                    type: ArtworkType.AUDIO, 
                    artworkWidth: 55, 
                    artworkHeight: 55,
                    nullArtworkWidget: Container(width: 55, height: 55, color: Colors.white10, child: const Icon(Icons.music_note, color: Colors.white30))
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(randomSong.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(randomSong.artist ?? "Desconhecido", style: const TextStyle(fontSize: 12, color: Colors.white60), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const Icon(Icons.play_circle_outline, size: 32, color: Colors.white70)
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlbumGrid(List<AlbumModel> albums) {
    if (albums.isEmpty) return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Nenhum álbum encontrado", style: TextStyle(color: Colors.white38)))));
    
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.75, 
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final album = albums[index];
          return GlassContainer(
            borderRadius: 16,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AlbumDetailsScreen(album: album))),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 1, 
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: QueryArtworkWidget(
                            id: album.id, 
                            type: ArtworkType.ALBUM, 
                            artworkFit: BoxFit.cover, 
                            artworkWidth: double.infinity, 
                            nullArtworkWidget: Container(
                              color: Colors.white.withOpacity(0.04), 
                              child: const Icon(Icons.music_note, color: Colors.white30, size: 50),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(album.album, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text(album.artist ?? "Desconhecido", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white54)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }, childCount: albums.length),
      ),
    );
  }

  Widget _buildSongList(List<SongModel> songs) {
    if (songs.isEmpty) return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Nenhuma música encontrada", style: TextStyle(color: Colors.white38)))));
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final song = songs[index];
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
                    nullArtworkWidget: Container(width: 48, height: 48, color: Colors.white10, child: const Icon(Icons.music_note, color: Colors.white30))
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
                  audioHandler.loadPlaylist(songs);
                  audioHandler.skipToQueueItem(index);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                },
              ),
            ),
          );
        }, childCount: songs.length),
      ),
    );
  }

  Widget _buildArtistList(List<ArtistModel> artists) {
    if (artists.isEmpty) return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Nenhum artista encontrado", style: TextStyle(color: Colors.white38)))));
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final artist = artists[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: GlassContainer(
              borderRadius: 14,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                leading: CircleAvatar(
                  backgroundColor: Colors.white10,
                  child: QueryArtworkWidget(
                    id: artist.id, 
                    type: ArtworkType.ARTIST,
                    nullArtworkWidget: const Icon(Icons.person, color: Colors.white30)
                  ),
                ),
                title: Text(artist.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                subtitle: Text("${artist.numberOfTracks} Músicas • ${artist.numberOfAlbums} Álbuns", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                onTap: () async {
                  List<SongModel> songs = await _audioQuery.queryAudiosFrom(AudiosFromType.ARTIST_ID, artist.id);
                  if (songs.isNotEmpty) {
                    audioHandler.loadPlaylist(songs);
                    audioHandler.skipToQueueItem(0);
                    Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                  }
                },
              ),
            ),
          );
        }, childCount: artists.length),
      ),
    );
  }

  Widget _buildGenreList(List<GenreModel> genres) {
    if (genres.isEmpty) return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Nenhum gênero encontrado", style: TextStyle(color: Colors.white38)))));
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final genre = genres[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: GlassContainer(
              borderRadius: 14,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                leading: const Icon(Icons.style, color: Colors.white30),
                title: Text(genre.genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                subtitle: Text("${genre.numOfSongs} Faixas", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                onTap: () async {
                  List<SongModel> songs = await _audioQuery.queryAudiosFrom(AudiosFromType.GENRE_ID, genre.id);
                  if (songs.isNotEmpty) {
                    audioHandler.loadPlaylist(songs);
                    audioHandler.skipToQueueItem(0);
                    Navigator.push(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                  }
                },
              ),
            ),
          );
        }, childCount: genres.length),
      ),
    );
  }
}

enum HomeViewType { albums, artists, songs, genres }