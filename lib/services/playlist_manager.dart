// lib/services/playlist_manager.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PlaylistManager {
  // A "chave" secreta onde o celular vai guardar o cofre de playlists
  static const String _key = 'whale_music_playlists';

  // 1. Pega todas as playlists salvas
  static Future<Map<String, List<String>>> getPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_key);
    
    if (jsonString == null) return {};

    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      // Converte de volta para o formato que o Flutter entende
      return decoded.map((key, value) => MapEntry(key, List<String>.from(value)));
    } catch (e) {
      return {};
    }
  }

  // 2. Cria uma nova playlist vazia
  static Future<void> createPlaylist(String name) async {
    final playlists = await getPlaylists();
    if (!playlists.containsKey(name)) {
      playlists[name] = [];
      await _saveAll(playlists);
    }
  }

  // 3. A FUNÇÃO QUE FALTAVA: Salva ou atualiza as músicas de uma playlist específica
  static Future<void> savePlaylist(String name, List<String> songIds) async {
    final playlists = await getPlaylists();
    playlists[name] = songIds;
    await _saveAll(playlists);
  }

  // 4. Exclui uma playlist inteira
  static Future<void> deletePlaylist(String name) async {
    final playlists = await getPlaylists();
    if (playlists.containsKey(name)) {
      playlists.remove(name);
      await _saveAll(playlists);
    }
  }

  // Função interna de segurança: converte tudo pra JSON e grava no disco
  static Future<void> _saveAll(Map<String, List<String>> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(playlists);
    await prefs.setString(_key, jsonString);
  }
}