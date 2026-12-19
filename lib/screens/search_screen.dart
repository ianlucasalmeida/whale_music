// lib/screens/search_screen.dart

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/audio_handler.dart';
import '../widgets/favorite_button.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_options_sheet.dart';
import 'player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();
  final TextEditingController _searchController = TextEditingController();

  List<SongModel> _allSongs = [];
  List<SongModel> _foundSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllSongs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllSongs() async {
    final songs = await _audioQuery.querySongs();
    final cleanSongs = songs.where((s) => !s.data.contains('WhatsApp')).toList();
    if (!mounted) return;
    setState(() {
      _allSongs = cleanSongs;
      _isLoading = false;
    });
  }

  void _runFilter(String enteredKeyword) {
    final query = enteredKeyword.trim().toLowerCase();
    final List<SongModel> results = query.isEmpty
        ? []
        : _allSongs.where((song) {
            final title = song.title.toLowerCase();
            final artist = (song.artist ?? '').toLowerCase();
            final album = (song.album ?? '').toLowerCase();
            return title.contains(query) ||
                artist.contains(query) ||
                album.contains(query);
          }).toList();

    setState(() {
      _foundSongs = results;
    });
  }

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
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
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Cabeçalho flutuante: Voltar circular + Pílula de busca
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 12.0),
                    child: Row(
                      children: [
                        GlassContainer(
                          borderRadius: 50,
                          blur: 26,
                          opacity: 0.55,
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
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 30,
                            blur: 26,
                            opacity: 0.55,
                            hasShadow: false,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _runFilter,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                              cursorColor: Colors.white,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: "Músicas, artistas ou álbuns...",
                                hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.45),
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: Colors.white.withOpacity(0.65),
                                  size: 21,
                                ),
                                suffixIcon: hasQuery
                                    ? IconButton(
                                        icon: Icon(
                                          Icons.close_rounded,
                                          color: Colors.white.withOpacity(0.7),
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          _runFilter('');
                                        },
                                      )
                                    : null,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Corpo: Loading, Resultados em lista limpa ou Estado vazio
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          )
                        : _foundSongs.isNotEmpty
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                                    child: Text(
                                      "${_foundSongs.length} resultado${_foundSongs.length == 1 ? '' : 's'}",
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    thickness: 0.6,
                                    indent: 20,
                                    endIndent: 20,
                                    color: Colors.white.withOpacity(0.12),
                                  ),
                                  Expanded(
                                    child: ListView.separated(
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.only(bottom: 110),
                                      itemCount: _foundSongs.length,
                                      separatorBuilder: (_, __) => Divider(
                                        height: 1,
                                        thickness: 0.6,
                                        indent: 80,
                                        endIndent: 20,
                                        color: Colors.white.withOpacity(0.10),
                                      ),
                                      itemBuilder: (context, index) {
                                        final song = _foundSongs[index];
                                        return ListTile(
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
                                              FavoriteButton(
                                                songId: song.id.toString(),
                                                size: 20,
                                              ),
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                icon: Icon(
                                                  Icons.more_vert_rounded,
                                                  color: Colors.white.withOpacity(0.7),
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    SongOptionsSheet.show(context, song),
                                              ),
                                            ],
                                          ),
                                          onTap: () async {
                                            await _audioHandler.loadPlaylist(_foundSongs);
                                            await _audioHandler.skipToQueueItem(index);
                                            if (!context.mounted) return;
                                            Navigator.pushReplacement(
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
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 80),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        hasQuery
                                            ? Icons.search_off_rounded
                                            : Icons.search_rounded,
                                        color: Colors.white.withOpacity(0.22),
                                        size: 48,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        hasQuery
                                            ? "Nenhuma música encontrada"
                                            : "Digite para pesquisar na biblioteca",
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.45),
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                  ),
                ],
              ),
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