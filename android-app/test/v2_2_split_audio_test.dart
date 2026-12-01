import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/services/bundles/bundle_manager_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShikshaEdge 2.1 Split Optional Audio Bundles', () {
    test('AudioBundleCatalogItem & InstalledAudioBundleInfo parse metadata accurately', () {
      final cat = AudioBundleCatalogItem.fromMap({
        'bundle_id': 'bundle_class_03_audio_v1_2',
        'class_id': 'class_3',
        'version': '1.2.0',
        'compatible_curriculum_version': '1.2.0',
        'storage_path': 'class_03/v1.2.0/audio/class_03_audio.zip',
        'file_size_bytes': 15523608,
        'extracted_size_bytes': 15734385,
        'sha256_hash': 'abc123',
        'audio_count': 78,
        'supported_languages': ['en', 'kn', 'hi'],
        'status': 'published',
      });

      expect(cat.bundleId, 'bundle_class_03_audio_v1_2');
      expect(cat.classId, 'class_3');
      expect(cat.audioCount, 78);
      expect(cat.supportedLanguages, ['en', 'kn', 'hi']);

      final installed = InstalledAudioBundleInfo.fromMap({
        'class_id': 'class_3',
        'bundle_id': 'bundle_class_03_audio_v1_2',
        'version': '1.2.0',
        'compatible_curriculum_version': '1.2.0',
        'sha256_hash': 'abc123',
        'file_size_bytes': 15523608,
        'extracted_size_bytes': 15734385,
        'audio_count': 78,
        'local_dir': '/tmp/audio_bundles/class_3',
        'installed_at': '2026-12-01T15:00:00Z',
      });
      expect(installed.audioCount, 78);
      expect(installed.localDir, '/tmp/audio_bundles/class_3');
    });

    test('isAudioCompatibleWithCurriculum enforces class match and curriculum presence', () async {
      final manager = BundleManagerService();
      final audio = InstalledAudioBundleInfo(
        classId: 'class_3',
        bundleId: 'bundle_class_03_audio_v1_2',
        version: '1.2.0',
        compatibleCurriculumVersion: '1.2.0',
        sha256Hash: 'abc',
        fileSizeBytes: 100,
        extractedSizeBytes: 200,
        audioCount: 78,
        localDir: '/nonexistent/audio/class_3',
        installedAt: '2026-12-01T00:00:00Z',
      );
      final curr3 = InstalledBundleInfo(
        classId: 'class_3',
        bundleId: 'bundle_class_03_v1_2',
        version: '1.2.0',
        sha256Hash: 'def',
        fileSizeBytes: 135346,
        localDir: '/nonexistent/curr/class_3',
        chapterCount: 26,
        questionCount: 390,
        curriculumCoverage: 'Complete',
        includedSubjects: const ['Mathematics'],
        status: 'installed',
        installedAt: '2026-12-01T00:00:00Z',
      );
      final curr4 = InstalledBundleInfo(
        classId: 'class_4',
        bundleId: 'bundle_class_04_v1_2',
        version: '1.2.0',
        sha256Hash: 'ghi',
        fileSizeBytes: 65334,
        localDir: '/nonexistent/curr/class_4',
        chapterCount: 12,
        questionCount: 180,
        curriculumCoverage: 'Part 1',
        includedSubjects: const ['Mathematics'],
        status: 'installed',
        installedAt: '2026-12-01T00:00:00Z',
      );

      expect(await manager.isAudioCompatibleWithCurriculum(audio, null), isFalse);
      expect(await manager.isAudioCompatibleWithCurriculum(audio, curr4), isFalse);
      expect(await manager.isAudioCompatibleWithCurriculum(audio, curr3), isTrue);
    });

    test('AudioBundleProgress tracks all download states and unsafe ZIP paths are rejected', () {
      expect(BundleManagerService.isSafeZipPath('audio/class_03/c03_math_ch01/en.mp3'), isTrue);
      expect(BundleManagerService.isSafeZipPath('../evil.mp3'), isFalse);
      expect(BundleManagerService.isSafeZipPath('/abs/evil.mp3'), isFalse);
      expect(BundleManagerService.isSafeZipPath('C:\\evil.mp3'), isFalse);

      const prog = AudioBundleProgress(
        status: AudioBundleStatus.downloading,
        progress: 0.5,
        downloadedBytes: 512,
        totalBytes: 1024,
        message: 'Downloading 50%...',
      );
      expect(prog.status, AudioBundleStatus.downloading);
      expect(prog.progress, 0.5);
    });
  });
}
