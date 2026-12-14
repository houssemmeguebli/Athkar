import 'package:flutter/material.dart';
// ignore: implementation_imports
import 'package:quran_library/src/audio/audio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/quran_global_audio.dart';
import '../screens/quran_audio_screen.dart';

class GlobalQuranMiniPlayer extends StatelessWidget {
  const GlobalQuranMiniPlayer({super.key});

  String _fmt(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) return '${d.inHours}:$mins:$secs';
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final audio = QuranGlobalAudio.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isDark
        ? const [Color(0xFF1E2220), Color(0xFF121413)]
        : const [Color(0xFF1A5C57), Color(0xFF0F3D3A)];
    const gold = AppColors.classicAccent;

    return ValueListenableBuilder<QuranGlobalTrack?>(
      valueListenable: audio.activeTrack,
      builder: (context, track, _) {
        if (track == null) return const SizedBox.shrink();
        final player = audio.activePlayer;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: gradient,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: gold.withValues(alpha: 0.55),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const QuranAudioScreen(),
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Live slim progress bar at top of card
                      if (player != null)
                        _LiveProgressLine(player: player, color: gold),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                        child: Row(
                          children: [
                            // Equalizer / Surah badge
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: gold.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: gold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: const Icon(
                                Icons.graphic_eq_rounded,
                                color: gold,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Surah + Reciter + Riwaya + Timestamp
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          track.surahName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: gold.withValues(alpha: 0.20),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          track.riwaya.arabicTitle,
                                          style: const TextStyle(
                                            color: gold,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${track.reciterName} • سورة ${track.surahNumber}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.78),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                      if (player != null)
                                        _LiveDurationText(
                                          player: player,
                                          fmt: _fmt,
                                          color: gold,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Previous Surah
                            IconButton(
                              tooltip: 'السورة السابقة',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 32),
                              onPressed: track.surahNumber > 1
                                  ? () => audio.stepSurah(-1)
                                  : null,
                              icon: Icon(
                                Icons.skip_previous_rounded,
                                color: track.surahNumber > 1
                                    ? Colors.white
                                    : Colors.white30,
                                size: 22,
                              ),
                            ),
                            // Play / Pause
                            ValueListenableBuilder<bool>(
                              valueListenable: audio.isBuffering,
                              builder: (_, buffering, __) {
                                if (buffering) {
                                  return const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: gold,
                                      ),
                                    ),
                                  );
                                }
                                return ValueListenableBuilder<bool>(
                                  valueListenable: audio.isPlaying,
                                  builder: (_, playing, __) {
                                    return GestureDetector(
                                      onTap: audio.togglePlayPause,
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: const BoxDecoration(
                                          color: gold,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: const Color(0xFF0F3D3A),
                                          size: 22,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                            // Next Surah
                            IconButton(
                              tooltip: 'السورة التالية',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 32),
                              onPressed: track.surahNumber < 114
                                  ? () => audio.stepSurah(1)
                                  : null,
                              icon: Icon(
                                Icons.skip_next_rounded,
                                color: track.surahNumber < 114
                                    ? Colors.white
                                    : Colors.white30,
                                size: 22,
                              ),
                            ),
                            // Stop
                            IconButton(
                              tooltip: 'إيقاف نهائي',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 30, minHeight: 30),
                              onPressed: audio.stop,
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white70,
                                size: 19,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiveProgressLine extends StatelessWidget {
  const _LiveProgressLine({required this.player, required this.color});

  final AudioPlayer player;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration?>(
      stream: player.durationStream,
      builder: (_, durSnap) {
        final total = durSnap.data?.inMilliseconds ?? 0;
        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (_, posSnap) {
            final pos = posSnap.data?.inMilliseconds ?? 0;
            final ratio = total > 0 ? (pos / total).clamp(0.0, 1.0) : 0.0;
            return LinearProgressIndicator(
              value: ratio,
              minHeight: 2.5,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            );
          },
        );
      },
    );
  }
}

class _LiveDurationText extends StatelessWidget {
  const _LiveDurationText({
    required this.player,
    required this.fmt,
    required this.color,
  });

  final AudioPlayer player;
  final String Function(Duration) fmt;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration?>(
      stream: player.durationStream,
      builder: (_, durSnap) {
        final dur = durSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (_, posSnap) {
            final pos = posSnap.data ?? Duration.zero;
            if (dur == Duration.zero) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                '${fmt(pos)}/${fmt(dur)}',
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
