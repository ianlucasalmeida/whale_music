// lib/main.dart

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'services/audio_handler.dart';
import 'screens/home_screen.dart';

void main() async {
  // Garante que os componentes nativos do Android estão prontos
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o motor de áudio e registra globalmente
  final audioHandler = await initAudioService();
  GetIt.instance.registerSingleton<MyAudioHandler>(audioHandler);

  runApp(const WhaleMusicApp());
}

class WhaleMusicApp extends StatelessWidget {
  const WhaleMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Whale Music',
      debugShowCheckedModeBanner: false, // Remove a faixa "Debug" do canto
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121214),
      ),
      // Passa o controle visual 100% para o HomeScreen correto
      home: const HomeScreen(),
    );
  }
}