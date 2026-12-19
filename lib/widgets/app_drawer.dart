// lib/widgets/app_drawer.dart

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:whale_music/screens/favorites_screen.dart';
import 'package:whale_music/screens/metrics_screen.dart';
import 'package:whale_music/screens/playlists_screen.dart';
import 'package:whale_music/screens/settings_screen.dart';
import 'package:whale_music/services/audio_handler.dart';

class AppDrawer extends StatelessWidget {
  final MyAudioHandler audioHandler;
  const AppDrawer({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: 285,
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28.0, sigmaY: 28.0),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D131F).withOpacity(0.78),
              border: Border(
                right: BorderSide(
                  color: Colors.white.withOpacity(0.14),
                  width: 0.8,
                ),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.06),
                  Colors.white.withOpacity(0.01),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho minimalista sem bloco opaco
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 24, 20, 20),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                              width: 0.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.graphic_eq_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Whale Music',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Biblioteca Local',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.52),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    thickness: 0.6,
                    indent: 20,
                    endIndent: 20,
                    color: Colors.white.withOpacity(0.12),
                  ),
                  const SizedBox(height: 12),

                  // Navegação principal
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildDrawerItem(
                          context: context,
                          icon: Icons.home_rounded,
                          label: 'Início',
                          isActive: true,
                          onTap: () => Navigator.pop(context),
                        ),
                        _buildDrawerItem(
                          context: context,
                          icon: Icons.favorite_rounded,
                          label: 'Favoritos',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const FavoritesScreen(),
                              ),
                            );
                          },
                        ),
                        _buildDrawerItem(
                          context: context,
                          icon: Icons.bar_chart_rounded,
                          label: 'Métricas',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const MetricsScreen(),
                              ),
                            );
                          },
                        ),
                        _buildDrawerItem(
                          context: context,
                          icon: Icons.queue_music_rounded,
                          label: 'Sob Medida',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const PlaylistsScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  // Rodapé fixo para Configurações
                  Divider(
                    height: 1,
                    thickness: 0.6,
                    indent: 20,
                    endIndent: 20,
                    color: Colors.white.withOpacity(0.12),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: _buildDrawerItem(
                      context: context,
                      icon: Icons.settings_rounded,
                      label: 'Configurações',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? Colors.white.withOpacity(0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        leading: Icon(
          icon,
          color: isActive ? Colors.white : Colors.white.withOpacity(0.72),
          size: 22,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.88),
            fontSize: 15,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
            letterSpacing: -0.2,
          ),
        ),
        trailing: isActive
            ? null
            : Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.28),
                size: 20,
              ),
        onTap: onTap,
      ),
    );
  }
}