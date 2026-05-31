import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:get_it/get_it.dart';
import '../services/audio_handler.dart';
import '../widgets/glass_container.dart';
import 'player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final TextEditingController _searchController = TextEditingController();
  List<SongModel> _allSongs = [];
  List<SongModel> _foundSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllSongs();
  }

  Future<void> _loadAllSongs() async {
    final songs = await _audioQuery.querySongs();
    // Filtra audios indesejados (como os do WhatsApp)
    final cleanSongs = songs.where((s) => !s.data.contains('WhatsApp')).toList();
    setState(() {
      _allSongs = cleanSongs;
      _isLoading = false;
    });
  }

  void _runFilter(String enteredKeyword) {
    List<SongModel> results = [];
    if (enteredKeyword.isEmpty) {
      results = [];
    } else {
      results = _allSongs
          .where((song) => song.title.toLowerCase().contains(enteredKeyword.toLowerCase()) || 
                           (song.artist?.toLowerCase().contains(enteredKeyword.toLowerCase()) ?? false))
          .toList();
    }
    setState(() {
      _foundSongs = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: GlassContainer(
          borderRadius: 16,
          child: TextField(
            controller: _searchController,
            onChanged: (value) => _runFilter(value),
            style: const TextStyle(color: Colors.white),
            autofocus: true,
            decoration: const InputDecoration(
              hintText: "Qual música deseja ouvir?",
              hintStyle: TextStyle(color: Colors.white38),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _foundSongs.isNotEmpty
              ? ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _foundSongs.length,
                  itemBuilder: (context, index) {
                    final song = _foundSongs[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: GlassContainer(
                        borderRadius: 14,
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: QueryArtworkWidget(
                              id: song.id,
                              type: ArtworkType.AUDIO,
                              nullArtworkWidget: Container(
                                width: 48,
                                height: 48,
                                color: Colors.white10,
                                child: const Icon(Icons.music_note, color: Colors.white30),
                              ),
                            ),
                          ),
                          title: Text(song.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500), maxLines: 1),
                          subtitle: Text(song.artist ?? "Desconhecido", style: const TextStyle(color: Colors.white54, fontSize: 12), maxLines: 1),
                          onTap: () async {
                            final audioHandler = GetIt.instance<MyAudioHandler>();
                            await audioHandler.loadPlaylist(_foundSongs);
                            await audioHandler.skipToQueueItem(index);
                            Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => PlayerScreen(audioHandler: audioHandler)));
                          },
                        ),
                      ),
                    );
                  },
                )
              : Center(
                  child: Text(
                    _searchController.text.isEmpty ? "Digite para pesquisar" : "Nenhuma música encontrada",
                    style: const TextStyle(color: Colors.white38),
                  ),
                ),
    );
  }
}