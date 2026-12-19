// lib/screens/playlists_screen.dart

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:whale_music/screens/player_screen.dart';
import 'package:whale_music/services/audio_handler.dart';
import 'package:whale_music/services/playlist_manager.dart';
import 'package:whale_music/widgets/glass_container.dart';
import 'package:whale_music/widgets/mini_player.dart';

class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

  Map<String, List<String>> _playlists = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final playlists = await PlaylistManager.getPlaylists();
    if (!mounted) return;
    setState(() {
      _playlists = playlists;
      _isLoading = false;
    });
  }

  void _createNewPlaylist() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.14), width: 0.8),
        ),
        title: const Text(
          "Nova Playlist",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.3,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            hintText: "Nome da playlist",
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              "Cancelar",
              style: TextStyle(color: Colors.white.withOpacity(0.65)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF141418),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await PlaylistManager.createPlaylist(name);
                await _loadPlaylists();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              }
            },
            child: const Text(
              "Criar",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeletePlaylist(String name) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.14), width: 0.8),
        ),
        title: const Text(
          "Excluir playlist?",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "A playlist \"$name\" será removida. Suas músicas locais não serão apagadas.",
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              "Cancelar",
              style: TextStyle(color: Colors.white.withOpacity(0.65)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await PlaylistManager.deletePlaylist(name);
              await _loadPlaylists();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text(
              "Excluir",
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playPlaylist(List<String> songIds) async {
    if (songIds.isEmpty) return;
    final allSongs = await _audioQuery.querySongs();
    final playlistSongs = allSongs
        .where((s) => songIds.contains(s.id.toString()))
        .toList();

    if (playlistSongs.isNotEmpty) {
      await _audioHandler.loadPlaylist(playlistSongs);
      await _audioHandler.skipToQueueItem(0);
      if (!mounted) return;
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
    final playlistNames = _playlists.keys.toList();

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
                  // Cabeçalho flutuante
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
                    child: Row(
                      children: [
                        GlassContainer(
                          borderRadius: 50,
                          blur: 26,
                          opacity: 0.52,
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
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            "Sob Medida",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        GlassContainer(
                          borderRadius: 50,
                          blur: 26,
                          opacity: 0.52,
                          hasShadow: false,
                          child: IconButton(
                            icon: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                            tooltip: "Nova playlist",
                            onPressed: _createNewPlaylist,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          )
                        : playlistNames.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 90),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.queue_music_rounded,
                                        color: Colors.white.withOpacity(0.24),
                                        size: 52,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        "Nenhuma playlist criada ainda.",
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.55),
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      ElevatedButton.icon(
                                        onPressed: _createNewPlaylist,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor:
                                              const Color(0xFF141418),
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 24,
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(24),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 20,
                                        ),
                                        label: const Text(
                                          "Criar Playlist",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  const SizedBox(height: 8),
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
                                      itemCount: playlistNames.length,
                                      separatorBuilder: (_, __) => Divider(
                                        height: 1,
                                        thickness: 0.6,
                                        indent: 84,
                                        endIndent: 20,
                                        color: Colors.white.withOpacity(0.10),
                                      ),
                                      itemBuilder: (context, index) {
                                        final name = playlistNames[index];
                                        final songIds = _playlists[name] ?? [];
                                        final firstSongId = songIds.isNotEmpty
                                            ? int.tryParse(songIds.first)
                                            : null;

                                        return ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 20.0,
                                            vertical: 6.0,
                                          ),
                                          leading: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: firstSongId != null
                                                ? QueryArtworkWidget(
                                                    id: firstSongId,
                                                    type: ArtworkType.AUDIO,
                                                    artworkWidth: 50,
                                                    artworkHeight: 50,
                                                    artworkFit: BoxFit.cover,
                                                    nullArtworkWidget:
                                                        _buildFallbackCover(),
                                                  )
                                                : _buildFallbackCover(),
                                          ),
                                          title: Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(
                                            "${songIds.length} música${songIds.length == 1 ? '' : 's'}",
                                            style: TextStyle(
                                              color:
                                                  Colors.white.withOpacity(0.55),
                                              fontSize: 12,
                                            ),
                                          ),
                                          trailing: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: songIds.isNotEmpty
                                                  ? Colors.white
                                                  : Colors.white
                                                      .withOpacity(0.08),
                                              shape: BoxShape.circle,
                                            ),
                                            child: IconButton(
                                              padding: EdgeInsets.zero,
                                              icon: Icon(
                                                Icons.play_arrow_rounded,
                                                color: songIds.isNotEmpty
                                                    ? const Color(0xFF141418)
                                                    : Colors.white30,
                                                size: 22,
                                              ),
                                              onPressed: songIds.isNotEmpty
                                                  ? () => _playPlaylist(songIds)
                                                  : null,
                                            ),
                                          ),
                                          onTap: () => _playPlaylist(songIds),
                                          onLongPress: () =>
                                              _confirmDeletePlaylist(name),
                                        );
                                      },
                                    ),
                                  ),
                                ],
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

  Widget _buildFallbackCover() {
    return Container(
      width: 50,
      height: 50,
      color: Colors.white.withOpacity(0.08),
      child: const Icon(
        Icons.queue_music_rounded,
        color: Colors.white54,
        size: 24,
      ),
    );
  }
}