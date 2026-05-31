// lib/widgets/favorite_button.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoriteButton extends StatefulWidget {
  final String songId;
  final double size;

  const FavoriteButton({
    super.key, 
    required this.songId, 
    this.size = 28,
  });

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  bool _isFavorite = false;
  final String _prefsKey = 'whale_music_favorites';

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  // Atualiza o botão instantaneamente se a música mudar (ex: pulou de faixa)
  @override
  void didUpdateWidget(covariant FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId) {
      _checkFavoriteStatus();
    }
  }

  Future<void> _checkFavoriteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(_prefsKey) ?? [];
    if (mounted) {
      setState(() {
        _isFavorite = favorites.contains(widget.songId);
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(_prefsKey) ?? [];
    
    setState(() {
      if (favorites.contains(widget.songId)) {
        favorites.remove(widget.songId);
        _isFavorite = false;
      } else {
        favorites.add(widget.songId);
        _isFavorite = true;
      }
    });
    
    // Salva permanentemente no celular
    await prefs.setStringList(_prefsKey, favorites);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        _isFavorite ? Icons.favorite : Icons.favorite_border,
        color: _isFavorite ? Colors.redAccent : Colors.white70,
        size: widget.size,
      ),
      onPressed: _toggleFavorite,
    );
  }
}