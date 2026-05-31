// lib/widgets/audio_progress_bar.dart

import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import '../models/position_data.dart';
import '../services/audio_handler.dart';

class AudioProgressBar extends StatelessWidget {
  final MyAudioHandler audioHandler;

  const AudioProgressBar({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PositionData>(
      // Aqui consumimos aquele stream perfeito que criamos no Passo 1
      stream: audioHandler.positionDataStream,
      builder: (context, snapshot) {
        final positionData = snapshot.data ?? PositionData(Duration.zero, Duration.zero, Duration.zero);
        
        return ProgressBar(
          progress: positionData.position,
          buffered: positionData.bufferedPosition,
          total: positionData.duration,
          onSeek: audioHandler.seek,
          barHeight: 5.0,
          thumbRadius: 8.0,
          progressBarColor: Colors.white,
          baseBarColor: Colors.white.withOpacity(0.24),
          bufferedBarColor: Colors.white.withOpacity(0.24),
          thumbColor: Colors.white,
          timeLabelTextStyle: const TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.w600
          ),
        );
      },
    );
  }
}