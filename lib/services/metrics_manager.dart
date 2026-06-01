// lib/services/metrics_manager.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:on_audio_query/on_audio_query.dart';

class MetricsManager {
  static const String _playsKey = 'whale_music_plays';
  static const String _timeKey = 'whale_music_total_time'; // Tempo em segundos

  // Registra +1 play para a música e soma o tempo dela
  static Future<void> logPlay(SongModel song) async {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. Atualiza contagem de plays
    String? jsonString = prefs.getString(_playsKey);
    Map<String, dynamic> playCounts = jsonString != null ? jsonDecode(jsonString) : {};
    
    String songId = song.id.toString();
    playCounts[songId] = (playCounts[songId] ?? 0) + 1;
    await prefs.setString(_playsKey, jsonEncode(playCounts));

    // 2. Atualiza tempo total
    int currentTotalTime = prefs.getInt(_timeKey) ?? 0;
    int songDurationSec = (song.duration ?? 0) ~/ 1000;
    await prefs.setInt(_timeKey, currentTotalTime + songDurationSec);
  }

  // Busca os dados brutos (deixaremos os cálculos complexos para a tela visual)
  static Future<Map<String, dynamic>> getMetrics() async {
    final prefs = await SharedPreferences.getInstance();
    String? jsonString = prefs.getString(_playsKey);
    
    return {
      'playCounts': jsonString != null ? jsonDecode(jsonString) : {},
      'totalTimeSec': prefs.getInt(_timeKey) ?? 0,
    };
  }
}