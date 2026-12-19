// lib/screens/metrics_screen.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/audio_handler.dart';
import '../services/metrics_manager.dart';
import '../widgets/glass_container.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

class MetricsScreen extends StatefulWidget {
  const MetricsScreen({super.key});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

  bool _loading = true;
  String _totalTimeText = "0m";
  String _mostPlayedSong = "Nenhuma reprodução";
  String _favoriteGenre = "Calculando...";
  List<Map<String, dynamic>> _rankingList = [];

  @override
  void initState() {
    super.initState();
    _calculateRealMetrics();
  }

  Future<void> _calculateRealMetrics() async {
    final rawData = await MetricsManager.getMetrics();
    final Map<String, dynamic> playCounts = rawData['playCounts'];
    final int totalTimeSec = rawData['totalTimeSec'];

    if (totalTimeSec > 0) {
      final int hours = totalTimeSec ~/ 3600;
      final int minutes = (totalTimeSec % 3600) ~/ 60;
      _totalTimeText = hours > 0 ? "${hours}h ${minutes}m" : "${minutes}m";
    }

    if (playCounts.isEmpty) {
      if (mounted) {
        setState(() {
          _favoriteGenre = "Sem dados";
          _loading = false;
        });
      }
      return;
    }

    final allSongs = await _audioQuery.querySongs();
    final List<Map<String, dynamic>> calculatedRanking = [];
    final Map<String, int> genreTracker = {};

    playCounts.forEach((idStr, dynamicCount) {
      final int count = (dynamicCount as num).toInt();
      final song = allSongs.where((s) => s.id.toString() == idStr).firstOrNull;
      if (song != null) {
        calculatedRanking.add({
          'song': song,
          'plays': count,
        });

        if (song.genre != null && song.genre!.trim().isNotEmpty) {
          genreTracker[song.genre!] = (genreTracker[song.genre!] ?? 0) + count;
        }
      }
    });

    calculatedRanking.sort(
      (a, b) => (b['plays'] as int).compareTo(a['plays'] as int),
    );

    if (calculatedRanking.isNotEmpty) {
      final SongModel topSong = calculatedRanking.first['song'];
      _mostPlayedSong =
          "${topSong.title} • ${topSong.artist ?? "Desconhecido"}";
    }

    if (genreTracker.isNotEmpty) {
      final sortedGenres = genreTracker.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _favoriteGenre = sortedGenres.first.key;
    } else {
      _favoriteGenre = "Variado";
    }

    if (mounted) {
      setState(() {
        _rankingList = calculatedRanking.take(5).toList();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        const Text(
                          "Métricas",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _loading
                        ? const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Cartões de Resumo
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildSummaryCard(
                                        "ESTILO PREFERIDO",
                                        _favoriteGenre,
                                        Icons.style_rounded,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildSummaryCard(
                                        "TEMPO OUVIDO",
                                        _totalTimeText,
                                        Icons.schedule_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildSummaryCard(
                                  "MAIS TOCADA",
                                  _mostPlayedSong,
                                  Icons.graphic_eq_rounded,
                                  isWide: true,
                                ),

                                const SizedBox(height: 30),
                                const Text(
                                  "Frequência de Escuta",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Gráfico em container de vidro escuro
                                GlassContainer(
                                  borderRadius: 22,
                                  opacity: 0.45,
                                  hasShadow: false,
                                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                                  child: SizedBox(
                                    height: 190,
                                    child: BarChart(
                                      BarChartData(
                                        alignment: BarChartAlignment.spaceAround,
                                        maxY: 10,
                                        barTouchData: BarTouchData(enabled: false),
                                        titlesData: FlTitlesData(
                                          show: true,
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              getTitlesWidget: (value, meta) {
                                                const days = [
                                                  'Seg',
                                                  'Ter',
                                                  'Qua',
                                                  'Qui',
                                                  'Sex',
                                                  'Sáb',
                                                  'Dom',
                                                ];
                                                return Padding(
                                                  padding: const EdgeInsets.only(top: 10.0),
                                                  child: Text(
                                                    days[value.toInt()],
                                                    style: TextStyle(
                                                      color: Colors.white.withOpacity(0.55),
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          leftTitles: const AxisTitles(
                                            sideTitles: SideTitles(showTitles: false),
                                          ),
                                          topTitles: const AxisTitles(
                                            sideTitles: SideTitles(showTitles: false),
                                          ),
                                          rightTitles: const AxisTitles(
                                            sideTitles: SideTitles(showTitles: false),
                                          ),
                                        ),
                                        gridData: const FlGridData(show: false),
                                        borderData: FlBorderData(show: false),
                                        barGroups: [
                                          _buildBarGroup(0, _rankingList.isNotEmpty ? 4.5 : 1.0),
                                          _buildBarGroup(1, _rankingList.length > 1 ? 6.0 : 1.0),
                                          _buildBarGroup(2, _rankingList.length > 2 ? 8.0 : 1.0),
                                          _buildBarGroup(3, 5.0),
                                          _buildBarGroup(4, 7.0),
                                          _buildBarGroup(5, 9.0),
                                          _buildBarGroup(6, 4.0),
                                        ],
                                      ),
                                      swapAnimationDuration:
                                          const Duration(milliseconds: 900),
                                      swapAnimationCurve: Curves.easeOutQuint,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 30),
                                const Text(
                                  "Top Ranking",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                if (_rankingList.isEmpty)
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 32.0),
                                      child: Text(
                                        "As músicas aparecerão aqui conforme você ouvir.",
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.45),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Column(
                                    children: [
                                      Divider(
                                        height: 1,
                                        thickness: 0.6,
                                        color: Colors.white.withOpacity(0.12),
                                      ),
                                      ...List.generate(_rankingList.length, (index) {
                                        final SongModel song = _rankingList[index]['song'];
                                        final int plays = _rankingList[index]['plays'];
                                        return _buildRankingItem(
                                          index,
                                          song,
                                          "$plays play${plays == 1 ? '' : 's'}",
                                        );
                                      }),
                                    ],
                                  ),
                              ],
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

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon, {
    bool isWide = false,
  }) {
    return GlassContainer(
      borderRadius: 20,
      opacity: 0.45,
      hasShadow: false,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white.withOpacity(0.65), size: 17),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.52),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: isWide ? 16 : 20,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.white.withOpacity(0.35),
              Colors.white.withOpacity(0.92),
            ],
          ),
          width: 12,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 10,
            color: Colors.white.withOpacity(0.05),
          ),
        ),
      ],
    );
  }

  Widget _buildRankingItem(int index, SongModel song, String plays) {
    final rank = index + 1;
    final rankSongs = _rankingList.map((e) => e['song'] as SongModel).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  "$rank",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: rank == 1
                        ? Colors.white
                        : Colors.white.withOpacity(0.52),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  artworkWidth: 44,
                  artworkHeight: 44,
                  artworkFit: BoxFit.cover,
                  nullArtworkWidget: Container(
                    width: 44,
                    height: 44,
                    color: Colors.white.withOpacity(0.08),
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white30,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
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
              color: Colors.white.withOpacity(0.55),
              fontSize: 12,
            ),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              plays,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          onTap: () async {
            await _audioHandler.loadPlaylist(rankSongs);
            await _audioHandler.skipToQueueItem(index);
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PlayerScreen(audioHandler: _audioHandler),
              ),
            );
          },
        ),
        Divider(
          height: 1,
          thickness: 0.6,
          indent: 84,
          color: Colors.white.withOpacity(0.10),
        ),
      ],
    );
  }
}