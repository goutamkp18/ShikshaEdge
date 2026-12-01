import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';
import '../../core/database/database_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/providers/app_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  String? _startupError;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _startupError = null;
      });
    }

    try {
      debugPrint('[Startup] 1/5 Opening local SQLite database...');
      await DatabaseHelper.instance.database.timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Local database initialization timed out.'),
      );

      debugPrint('[Startup] 2/5 Running legacy demo curriculum cleanup...');
      await DatabaseHelper.instance.purgeLegacyDemoContent().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('Database cleanup timed out.'),
      );

      debugPrint('[Startup] 3/5 Loading SharedPreferences...');
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw TimeoutException('Preferences initialization timed out.'),
      );
      final onboardingDone = prefs.getBool(AppConfig.keyOnboardingCompleted) ?? false;

      debugPrint('[Startup] 4/5 Retrieving active student profile...');
      final activeStudent = await ref
          .read(studentRepositoryProvider)
          .getActiveStudent()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Student profile lookup timed out.'),
          );

      // Short pleasant delay to display brand identity
      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;

      final targetRoute = !onboardingDone
          ? '/onboarding'
          : (activeStudent == null ? '/register' : '/home');
      debugPrint('[Startup] 5/5 Startup complete. Navigating to $targetRoute');
      context.go(targetRoute);
    } catch (e, stack) {
      debugPrint('[Startup] Initialization failed: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _startupError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryIndigo,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.school_rounded,
                        size: 56,
                        color: AppColors.primaryIndigo,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'ShikshaEdge',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Offline-First Adaptive Learning',
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFFE0E7FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 40),
                  if (_isInitializing)
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  else if (_startupError != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.errorRed,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Startup Failed',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _startupError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _initializeApp,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Retry'),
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
  }
}
