import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/core/theme/app_theme.dart';
import 'package:shikshaedge/features/offline_sync/screens/generate_progress_qr_screen.dart';
import 'package:shikshaedge/models/qr_sync_payload.dart';
import 'package:shikshaedge/models/qr_transfer_result.dart';

StudentQrBundle _makeBundle(int chunkCount) {
  final now = DateTime.utc(2026, 12, 2, 4, 0);
  final env = QrSyncEnvelope.signed(
    syncId: 'sync-nav-$chunkCount',
    senderApp: QrSyncEnvelope.studentAppId,
    senderId: 'stu-1',
    audience: 'teacher',
    classroomId: 'cls-1',
    createdAt: now,
    expiresAt: now.add(const Duration(hours: 24)),
    dataType: QrSyncDataType.studentLearningSync,
    records: const {'student': {'id': 'stu-1', 'name': 'Ananya'}},
  );
  final chunks = [
    for (int i = 1; i <= chunkCount; i++)
      QrChunkPacket(
        syncId: env.syncId,
        chunkNumber: i,
        totalChunks: chunkCount,
        payloadSegment: 'SEG_$i',
        segmentSha256: 'abc$i',
        envelopeSha256: env.integritySha256,
      ),
  ];
  return StudentQrBundle(
    envelope: env,
    chunks: chunks,
    studentName: 'Ananya',
    grade: 5,
    classroomLabel: 'Class 5A',
    learningProgressCount: 1,
    completedLessonsCount: 1,
    assessmentsCount: chunkCount * 10,
    masteryCount: 1,
  );
}

Widget _wrap(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  testWidgets('total_chunks == 1 hides Previous/Next QR navigation controls', (tester) async {
    await tester.pumpWidget(_wrap(GenerateProgressQrScreen(initialBundleForTest: _makeBundle(1))));
    await tester.pumpAndSettle();

    expect(find.text('Previous QR'), findsNothing);
    expect(find.text('Next QR'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Fullscreen QR'), findsOneWidget);
  });

  testWidgets('total_chunks == 2, 3, and 5 render navigation, disable bounds, and share state with fullscreen', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final count in [2, 3, 5]) {
      final bundle = _makeBundle(count);
      await tester.pumpWidget(_wrap(GenerateProgressQrScreen(key: ValueKey(count), initialBundleForTest: bundle)));
      await tester.pumpAndSettle();

      expect(find.text('QR 1 of $count'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      final prevBtn = tester.widget<OutlinedButton>(
        find.ancestor(of: find.text('Previous QR'), matching: find.byType(OutlinedButton)),
      );
      final nextBtn = tester.widget<OutlinedButton>(
        find.ancestor(of: find.text('Next QR'), matching: find.byType(OutlinedButton)),
      );
      expect(prevBtn.onPressed, isNull);
      expect(nextBtn.onPressed, isNotNull);

      // Navigate to QR 2 on normal screen
      await tester.ensureVisible(find.text('Next QR'));
      await tester.tap(find.text('Next QR'));
      await tester.pumpAndSettle();
      expect(find.text('QR 2 of $count'), findsOneWidget);

      // Open Fullscreen QR: shares QR 2 state and has navigation controls
      await tester.ensureVisible(find.text('Fullscreen QR'));
      await tester.tap(find.text('Fullscreen QR'));
      await tester.pumpAndSettle();

      expect(find.text('QR 2 of $count'), findsNWidgets(3)); // normal nav + fullscreen header + fullscreen nav
      final fsNext = find.text('Next QR').last;
      if (count > 2) {
        await tester.tap(fsNext);
        await tester.pumpAndSettle();
        expect(find.text('QR 3 of $count'), findsNWidgets(3));
      }

      // Close fullscreen and verify normal screen kept the shared chunk index
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text(count > 2 ? 'QR 3 of $count' : 'QR 2 of $count'), findsOneWidget);
    }

    // Verify Next QR is disabled on last chunk (QR 5 of 5)
    await tester.ensureVisible(find.text('Next QR'));
    await tester.tap(find.text('Next QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next QR'));
    await tester.pumpAndSettle();
    expect(find.text('QR 5 of 5'), findsOneWidget);

    final lastNextBtn = tester.widget<OutlinedButton>(
      find.ancestor(of: find.text('Next QR'), matching: find.byType(OutlinedButton)),
    );
    expect(lastNextBtn.onPressed, isNull);
  });
}
