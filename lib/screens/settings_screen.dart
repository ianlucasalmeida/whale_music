// lib/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:whale_music/services/audio_handler.dart';
import 'package:whale_music/services/settings_manager.dart';
import 'package:whale_music/widgets/glass_container.dart';
import 'package:whale_music/widgets/mini_player.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final MyAudioHandler _audioHandler = GetIt.instance<MyAudioHandler>();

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
                          "Configurações",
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
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                      children: [
                        _buildSectionLabel("APARÊNCIA"),
                        const SizedBox(height: 10),
                        GlassContainer(
                          borderRadius: 20,
                          opacity: 0.45,
                          hasShadow: false,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: StreamBuilder<bool>(
                            stream: SettingsManager.dynamicColorStream,
                            builder: (context, snapshot) {
                              final useDynamicColor = snapshot.data ?? true;
                              return SwitchListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                secondary: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.palette_rounded,
                                    color: Colors.white.withOpacity(0.85),
                                    size: 20,
                                  ),
                                ),
                                title: const Text(
                                  "Cores Dinâmicas",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  "Adapta o fundo do player à cor dominante da capa do álbum.",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 12,
                                  ),
                                ),
                                activeColor: const Color(0xFF0A192F),
                                activeTrackColor: Colors.white,
                                inactiveThumbColor: Colors.white70,
                                inactiveTrackColor:
                                    Colors.white.withOpacity(0.14),
                                value: useDynamicColor,
                                onChanged: (_) {
                                  SettingsManager.toggleDynamicColor();
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 28),
                        _buildSectionLabel("SOBRE"),
                        const SizedBox(height: 10),
                        GlassContainer(
                          borderRadius: 20,
                          opacity: 0.45,
                          hasShadow: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Colors.white.withOpacity(0.85),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Whale Music",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Reprodutor de áudio local",
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.52),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}