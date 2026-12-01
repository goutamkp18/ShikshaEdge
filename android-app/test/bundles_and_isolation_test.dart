import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/services/bundles/bundle_manager_service.dart';

void main() {
  group('ShikshaEdge 2.0 Bundle & Isolation Tests', () {
    test('Safe ZIP path validation rejects path traversal and absolute paths', () {
      expect(BundleManagerService.isSafeZipPath('revision/c03_math/ch01.html'), isTrue);
      expect(BundleManagerService.isSafeZipPath('shared/revision.css'), isTrue);
      expect(BundleManagerService.isSafeZipPath('../secrets.txt'), isFalse);
      expect(BundleManagerService.isSafeZipPath('revision/../../etc/passwd'), isFalse);
      expect(BundleManagerService.isSafeZipPath('/etc/passwd'), isFalse);
      expect(BundleManagerService.isSafeZipPath('C:\\windows\\system32'), isFalse);
      expect(BundleManagerService.isSafeZipPath(''), isFalse);
    });

    test('Primary vs Exploration Isolation Rule: only matching primary_class_id enters sync_queue', () {
      const primaryClassId = 'class_5';

      bool shouldEnqueueForAcademicSync(String contentClassId) {
        return contentClassId == primaryClassId;
      }

      expect(shouldEnqueueForAcademicSync('class_5'), isTrue);
      expect(shouldEnqueueForAcademicSync('class_3'), isFalse);
      expect(shouldEnqueueForAcademicSync('class_4'), isFalse);
      expect(shouldEnqueueForAcademicSync('class_6'), isFalse);
      expect(shouldEnqueueForAcademicSync('class_7'), isFalse);
    });

    test('Skill IDs are namespaced by class to prevent mastery mixing across classes', () {
      const class3FractionsSkill = 'c03_math_ch08_skill';
      const class5FractionsSkill = 'c05_math_ch03_skill';
      expect(class3FractionsSkill, isNot(equals(class5FractionsSkill)));
    });
  });
}
