import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import '../../../core/theme/app_colors.dart';
import '../../../services/audio/audio_service.dart';

/// Offline chapter revision lecture player powered by local extracted MP3 files.
/// Never calls ElevenLabs API or requires internet access at runtime.
class RevisionAudioPlayer extends StatefulWidget {
  final String bundleLocalDir;
  final String classId;
  final String topicId;
  final String initialLanguage;

  const RevisionAudioPlayer({
    super.key,
    required this.bundleLocalDir,
    required this.classId,
    required this.topicId,
    this.initialLanguage = 'en',
  });

  @override
  State<RevisionAudioPlayer> createState() => _RevisionAudioPlayerState();
}

class _RevisionAudioPlayerState extends State<RevisionAudioPlayer> {
  final AudioService _audioService = AudioService();
  late String _selectedLang;
  bool _isAvailable = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedLang = ['en', 'kn', 'hi'].contains(widget.initialLanguage)
        ? widget.initialLanguage
        : 'en';
    _loadLanguageAudio(_selectedLang);
  }

  String _classFolder(String classId) {
    final numStr = classId.replaceAll('class_', '');
    return 'class_${numStr.padLeft(2, '0')}';
  }

  String _resolveLocalMp3Path(String lang) {
    final cf = _classFolder(widget.classId);
    return p.join(widget.bundleLocalDir, 'audio', cf, widget.topicId, '$lang.mp3');
  }

  Future<void> _loadLanguageAudio(String lang) async {
    setState(() {
      _selectedLang = lang;
      _isLoading = true;
    });
    await _audioService.stop();
    final path = _resolveLocalMp3Path(lang);
    final exists = await File(path).exists();
    bool loaded = false;
    if (exists) {
      loaded = await _audioService.loadFileAudio(path);
    }
    if (!mounted) return;
    setState(() {
      _isAvailable = loaded;
      _isLoading = false;
    });
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.headphones_rounded, color: AppColors.primaryIndigo, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Chapter Revision Lecture',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _isAvailable ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isAvailable ? const Color(0xFF86EFAC) : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isAvailable ? Icons.offline_pin_rounded : Icons.schedule_rounded,
                      size: 12,
                      color: _isAvailable ? AppColors.successGreen : AppColors.secondaryText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isAvailable ? 'Offline Ready' : 'Audio Pending',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _isAvailable ? AppColors.successGreen : AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Language selector: English | ಕನ್ನಡ | हिन्दी
          Row(
            children: [
              for (final entry in const [('en', 'English'), ('kn', 'ಕನ್ನಡ'), ('hi', 'हिन्दी')]) ...[
                Expanded(
                  child: InkWell(
                    onTap: () => _loadLanguageAudio(entry.$1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: _selectedLang == entry.$1 ? AppColors.primaryIndigo : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        entry.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _selectedLang == entry.$1 ? Colors.white : AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ),
                ),
                if (entry.$1 != 'hi') const SizedBox(width: 6),
              ],
            ],
          ),

          if (_isLoading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(minHeight: 3),
          ] else if (!_isAvailable) ...[
            const SizedBox(height: 10),
            const Text(
              'Offline lecture audio for this language is not included in this installed pack yet.',
              style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
            ),
          ] else ...[
            const SizedBox(height: 6),
            StreamBuilder<Duration>(
              stream: _audioService.positionStream,
              builder: (context, posSnap) {
                final pos = posSnap.data ?? Duration.zero;
                return StreamBuilder<Duration?>(
                  stream: _audioService.durationStream,
                  builder: (context, durSnap) {
                    final total = durSnap.data ?? Duration.zero;
                    final maxMs = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
                    final valMs = pos.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

                    return Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                          ),
                          child: Slider(
                            value: valMs,
                            max: maxMs,
                            activeColor: AppColors.primaryIndigo,
                            onChanged: (v) => _audioService.seek(Duration(milliseconds: v.toInt())),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(pos), style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                            Text(_formatDuration(total), style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 4),
            StreamBuilder<PlayerState>(
              stream: _audioService.playerStateStream,
              builder: (context, stateSnap) {
                final state = stateSnap.data;
                final isPlaying = state?.playing ?? false;
                final completed = state?.processingState == ProcessingState.completed;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back 10s',
                          icon: const Icon(Icons.replay_10_rounded, size: 22),
                          onPressed: () async {
                            final cur = _audioService.player.position;
                            final target = cur - const Duration(seconds: 10);
                            await _audioService.seek(target < Duration.zero ? Duration.zero : target);
                          },
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryIndigo,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            minimumSize: const Size(0, 36),
                          ),
                          onPressed: () async {
                            if (completed) {
                              await _audioService.replay();
                            } else if (isPlaying) {
                              await _audioService.pause();
                            } else {
                              await _audioService.play();
                            }
                          },
                          icon: Icon(
                            completed ? Icons.replay_rounded : (isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                            size: 18,
                          ),
                          label: Text(
                            completed ? 'Replay' : (isPlaying ? 'Pause' : 'Play'),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Forward 10s',
                          icon: const Icon(Icons.forward_10_rounded, size: 22),
                          onPressed: () async {
                            final cur = _audioService.player.position;
                            final total = _audioService.player.duration ?? cur;
                            final target = cur + const Duration(seconds: 10);
                            await _audioService.seek(target > total ? total : target);
                          },
                        ),
                        IconButton(
                          tooltip: 'Replay from start',
                          icon: const Icon(Icons.restart_alt_rounded, size: 20),
                          onPressed: () => _audioService.replay(),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Powered by ElevenLabs',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}
