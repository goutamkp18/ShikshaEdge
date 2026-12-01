import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/platform/platform_io.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/audio/audio_service.dart';
import '../../../services/bundles/bundle_manager_service.dart';
import '../../../shared/providers/app_providers.dart';

/// Offline chapter revision lecture player powered by independent optional audio bundles.
/// Never calls ElevenLabs API or requires internet access at runtime.
class RevisionAudioPlayer extends ConsumerStatefulWidget {
  final String classId;
  final String topicId;
  final String initialLanguage;

  const RevisionAudioPlayer({
    super.key,
    required this.classId,
    required this.topicId,
    this.initialLanguage = 'en',
  });

  @override
  ConsumerState<RevisionAudioPlayer> createState() => _RevisionAudioPlayerState();
}

class _RevisionAudioPlayerState extends ConsumerState<RevisionAudioPlayer> {
  final AudioService _audioService = AudioService();
  late String _selectedLang;
  bool _isAvailable = false;
  bool _isLoading = true;
  bool _hasAudioBundleInstalled = false;
  AudioBundleCatalogItem? _remoteAudioItem;
  bool _isOnline = false;

  @override
  void initState() {
    super.initState();
    _selectedLang = ['en', 'kn', 'hi'].contains(widget.initialLanguage)
        ? widget.initialLanguage
        : 'en';
    _loadAudioState(_selectedLang);
  }

  @override
  void didUpdateWidget(covariant RevisionAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topicId != widget.topicId || oldWidget.classId != widget.classId) {
      _audioService.stop();
      _loadAudioState(_selectedLang);
    }
  }

  Future<void> _loadAudioState(String lang) async {
    setState(() {
      _selectedLang = lang;
      _isLoading = true;
    });
    await _audioService.stop();

    final manager = ref.read(bundleManagerServiceProvider);
    final installedAudio = await manager.getInstalledAudioBundle(widget.classId);
    final mp3Path = await manager.resolveChapterAudioPath(
      classId: widget.classId,
      chapterId: widget.topicId,
      language: lang,
    );

    bool loaded = false;
    if (mp3Path != null && await localFileExists(mp3Path)) {
      loaded = await _audioService.loadFileAudio(mp3Path);
    }

    AudioBundleCatalogItem? remoteItem = _remoteAudioItem;
    bool online = _isOnline;
    if (!loaded && installedAudio == null) {
      online = await ref.read(connectivityServiceProvider).checkIsOnline();
      if (online && remoteItem == null) {
        try {
          remoteItem = await manager.fetchAudioBundleForClass(widget.classId);
        } catch (_) {}
      }
    }

    if (!mounted) return;
    setState(() {
      _hasAudioBundleInstalled = installedAudio != null;
      _isAvailable = loaded;
      _remoteAudioItem = remoteItem;
      _isOnline = online;
      _isLoading = false;
    });
  }

  Future<void> _startOptionalAudioDownload() async {
    final manager = ref.read(bundleManagerServiceProvider);
    try {
      final item = _remoteAudioItem ?? await manager.fetchAudioBundleForClass(widget.classId);
      if (item == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Optional audio bundle metadata is not published yet.')),
        );
        return;
      }
      await manager.downloadAndInstallAudioBundle(item);
      await _loadAudioState(_selectedLang);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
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
    final manager = ref.watch(bundleManagerServiceProvider);

    return ValueListenableBuilder<Map<String, AudioBundleProgress>>(
      valueListenable: manager.audioProgressNotifier,
      builder: (context, progressMap, _) {
        final dlProg = progressMap[widget.classId];
        final isDownloading = dlProg != null &&
            (dlProg.status == AudioBundleStatus.downloading ||
                dlProg.status == AudioBundleStatus.verifying ||
                dlProg.status == AudioBundleStatus.installing);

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
                      'Offline Audio Lectures',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _isAvailable
                          ? const Color(0xFFF0FDF4)
                          : (_hasAudioBundleInstalled ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _isAvailable
                            ? const Color(0xFF86EFAC)
                            : (_hasAudioBundleInstalled ? const Color(0xFFFECACA) : const Color(0xFFCBD5E1)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isAvailable
                              ? Icons.offline_pin_rounded
                              : (_hasAudioBundleInstalled ? Icons.error_outline_rounded : Icons.download_for_offline_outlined),
                          size: 12,
                          color: _isAvailable
                              ? AppColors.successGreen
                              : (_hasAudioBundleInstalled ? AppColors.errorRed : AppColors.secondaryText),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isAvailable
                              ? 'Offline Ready'
                              : (_hasAudioBundleInstalled ? 'Audio Unavailable' : 'Optional'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _isAvailable
                                ? AppColors.successGreen
                                : (_hasAudioBundleInstalled ? AppColors.errorRed : AppColors.secondaryText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (isDownloading) ...[
                LinearProgressIndicator(value: dlProg.progress > 0 ? dlProg.progress : null, minHeight: 5),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${dlProg.message} (${_formatBytes(dlProg.downloadedBytes)} / ${_formatBytes(dlProg.totalBytes)})',
                        style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                      ),
                    ),
                    TextButton(
                      onPressed: () => manager.cancelAudioDownload(widget.classId),
                      child: const Text('Cancel', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ] else if (_isLoading) ...[
                const LinearProgressIndicator(minHeight: 3),
              ] else if (!_hasAudioBundleInstalled && !_isAvailable) ...[
                Text(
                  _isOnline || _remoteAudioItem != null
                      ? 'Listen to this chapter in English, Kannada or Hindi.'
                          '${_remoteAudioItem != null ? ' (${_formatBytes(_remoteAudioItem!.fileSizeBytes)})' : ''}'
                      : 'Connect to the internet to download optional audio lectures.',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: _startOptionalAudioDownload,
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Download Audio Bundle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              ] else ...[
                // Language selector: English | ಕನ್ನಡ | हिन्दी
                Row(
                  children: [
                    for (final entry in const [('en', 'English'), ('kn', 'ಕನ್ನಡ'), ('hi', 'हिन्दी')]) ...[
                      Expanded(
                        child: InkWell(
                          onTap: () => _loadAudioState(entry.$1),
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
                if (!_isAvailable) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Audio Unavailable for this chapter/language.',
                          style: TextStyle(fontSize: 11, color: AppColors.errorRed),
                        ),
                      ),
                      TextButton(
                        onPressed: _startOptionalAudioDownload,
                        child: const Text('Repair Audio', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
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
                      );
                    },
                  ),
                ],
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
      },
    );
  }
}
