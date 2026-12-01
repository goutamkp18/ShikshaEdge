/// Domain and application-wide constants for ShikshaEdge.
class AppConstants {
  AppConstants._();

  /// ShikshaEdge Phase 1 strictly supports Grades 3 through 8.
  static const List<int> supportedGrades = [3, 4, 5, 6, 7, 8];

  static const List<String> schoolTypes = [
    'Government',
    'Government Aided',
    'Private',
    'Kendriya Vidyalaya',
    'Jawahar Navodaya Vidyalaya',
    'Other',
  ];

  /// Offline session validity window before requiring online revalidation.
  static const Duration offlineSessionMaxAge = Duration(days: 14);

  /// BKT Mastery classification thresholds (0.0 - 1.0 scale, or 0 - 100%).
  static const double bktRemediationThreshold = 0.50;
  static const double bktPeerMentorThreshold = 0.85;

  /// Default BKT parameters when initializing a topic estimate.
  static const double bktDefaultPrior = 0.25;
  static const double bktDefaultLearn = 0.20;
  static const double bktDefaultGuess = 0.20;
  static const double bktDefaultSlip = 0.10;

  /// Synchronization retry limits.
  static const int maxSyncRetries = 5;
  static const Duration networkProbeTimeout = Duration(seconds: 6);
}
