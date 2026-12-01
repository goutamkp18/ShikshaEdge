import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class RejectedStatusScreen extends ConsumerWidget {
  const RejectedStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).profile;
    final isSuspended = profile?.approvalStatus.value == 'suspended';

    return Scaffold(
      appBar: AppBar(
        title: Text(isSuspended ? 'Account Suspended' : 'Registration Rejected'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.cancel_outlined,
                size: 68,
                color: AppTheme.errorRed,
              ),
              const SizedBox(height: 18),
              Text(
                isSuspended
                    ? 'Account Temporarily Suspended'
                    : 'Registration Not Approved',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                profile?.rejectionReason != null &&
                        profile!.rejectionReason!.isNotEmpty
                    ? 'Reason: ${profile.rejectionReason}'
                    : 'Your teacher registration request was not approved by the administrator. Please contact your school administrator for assistance.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              OutlinedButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                child: const Text('Return to Welcome Screen'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
