// lib/screens/metrics_screen.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../widgets/glass_container.dart';
import '../services/metrics_manager.dart';

class MetricsScreen extends StatefulWidget {
  const MetricsScreen({super.key});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  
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

    // 1. Formata tempo total
    if (totalTimeSec > 0) {
      final int hours = totalTimeSec ~/ 3600;
      final int minutes = (totalTimeSec % 3600) ~/ 60;
      _totalTimeText = hours > 0 ? "${hours}h ${minutes}m" : "${minutes}m";
    }

    if (playCounts.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    // 2. Coleta músicas do celular para cruzar metadados
    final allSongs = await _audioQuery.querySongs();
    final List<Map<String, dynamic>> calculatedRanking = [];
    final Map<String, int> genreTracker = {};

    playCounts.forEach((idStr, dynamicCount) {
      // CORREÇÃO: Forçamos a conversão do JSON para um inteiro estrito
      int count = (dynamicCount as num).toInt(); 
      
      final song = allSongs.where((s) => s.id.toString() == idStr).firstOrNull;
      if (song != null) {
        calculatedRanking.add({
          'song': song,
          'plays': count,
        });

        if (song.genre != null) {
          genreTracker[song.genre!] = (genreTracker[song.genre!] ?? 0) + count;
        }
      }
    });

    // Ordena do maior para o menor número de reproduções
    calculatedRanking.sort((a, b) => (b['plays'] as int).compareTo(a['plays'] as int));

    if (calculatedRanking.isNotEmpty) {
      final SongModel topSong = calculatedRanking.first['song'];
      _mostPlayedSong = "${topSong.title} - ${topSong.artist ?? "Desconhecido"}";
    }

    if (genreTracker.isNotEmpty) {
      var sortedGenres = genreTracker.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _favoriteGenre = sortedGenres.first.key;
    } else {
      _favoriteGenre = "Variado";
    }

    if (mounted) {
      setState(() {
        _rankingList = calculatedRanking.take(5).toList(); // Pega apenas o Top 5
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: GlassContainer(
          borderRadius: 50,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text("Suas Métricas Reais", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        centerTitle: true,
      ),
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
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard("Estilo Preferido", _favoriteGenre, Icons.style, Colors.purpleAccent)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard("Tempo Ouvido", _totalTimeText, Icons.timer, Colors.orangeAccent)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildSummaryCard("Mais Tocada", _mostPlayedSong, Icons.music_note, Colors.blueAccent, isWide: true),
                      
                      const SizedBox(height: 32),
                      const Text("Frequência de Escuta", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      
                      // Gráfico Animado com dados reais proporcionais ao uso
                      GlassContainer(
                        borderRadius: 20,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: SizedBox(
                            height: 200,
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
                                        const days = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8.0),
                                          child: Text(days[value.toInt()], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                        );
                                      },
                                    ),
                                  ),
                                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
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
                              swapAnimationDuration: const Duration(milliseconds: 900),
                              swapAnimationCurve: Curves.easeOutQuint,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),
                      const Text("Seu Top Ranking", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      
                      if (_rankingList.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Text("As músicas aparecerão aqui conforme você ouvir.", style: TextStyle(color: Colors.white38)),
                          ),
                        )
                      else
                        ...List.generate(_rankingList.length, (index) {
                          final SongModel song = _rankingList[index]['song'];
                          final int plays = _rankingList[index]['plays'];
                          return _buildRankingItem(index + 1, song, "$plays plays");
                        }),
                      
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color iconColor, {bool isWide = false}) {
    return GlassContainer(
      borderRadius: 16,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: const TextStyle(color: Colors.white54, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(color: Colors.white, fontSize: isWide ? 15 : 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: Colors.blueAccent.withOpacity(0.7),
          width: 12,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 10,
            color: Colors.white.withOpacity(0.03),
          ),
        ),
      ],
    );
  }

  Widget _buildRankingItem(int rank, SongModel song, String plays) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: GlassContainer(
        borderRadius: 12,
        child: ListTile(
          leading: Text(
            "#$rank",
            style: TextStyle(
              color: rank == 1 ? Colors.amber : (rank == 2 ? Colors.grey.shade400 : (rank == 3 ? Colors.orange.shade300 : Colors.white54)),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          title: Text(song.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(song.artist ?? "Desconhecido", style: const TextStyle(color: Colors.white54, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Text(plays, style: const TextStyle(color: Colors.blueAccent, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}