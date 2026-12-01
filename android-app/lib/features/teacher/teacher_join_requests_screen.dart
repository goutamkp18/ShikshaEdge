import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';

class TeacherJoinRequestsScreen extends ConsumerStatefulWidget {
  const TeacherJoinRequestsScreen({super.key});

  @override
  ConsumerState<TeacherJoinRequestsScreen> createState() =>
      _TeacherJoinRequestsScreenState();
}

class _TeacherJoinRequestsScreenState
    extends ConsumerState<TeacherJoinRequestsScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  SupabaseClient? _teacherClient;
  bool _isAuthenticating = false;
  bool _isLoadingRequests = false;
  String? _error;
  List<Map<String, dynamic>> _requests = [];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInTeacher() async {
    setState(() {
      _isAuthenticating = true;
      _error = null;
    });
    try {
      final url = await AppConfig.getSavedSupabaseUrl();
      final anonKey = await AppConfig.getSavedSupabaseAnonKey();
      if (url == null || anonKey == null) {
        throw Exception('Supabase not configured.');
      }
      final client = SupabaseClient(url, anonKey);
      await client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      _teacherClient = client;
      await _loadRequests();
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  Future<void> _loadRequests() async {
    final client = _teacherClient;
    if (client == null) return;
    setState(() {
      _isLoadingRequests = true;
      _error = null;
    });
    try {
      final res = await client.rpc('get_teacher_join_requests', params: {
        'p_status': 'pending',
      }).timeout(const Duration(seconds: 15));
      if (res is List) {
        _requests = res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } else {
        _requests = [];
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => _isLoadingRequests = false);
    }
  }

  Future<void> _review(String requestId, String decision, {String? reason}) async {
    final client = _teacherClient;
    if (client == null) return;
    try {
      final res = await client.rpc('review_classroom_join_request', params: {
        'p_request_id': requestId,
        'p_decision': decision,
        'p_rejection_reason': reason,
      }).timeout(const Duration(seconds: 15));
      final map = res is List && res.isNotEmpty
          ? Map<String, dynamic>.from(res.first)
          : (res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{});
      if (map['success'] != true) {
        throw Exception((map['error_message'] as String?) ?? 'Action failed.');
      }
      await _loadRequests();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decision == 'approved'
                ? 'Student approved and added to classroom.'
                : 'Join request rejected.',
          ),
          backgroundColor:
              decision == 'approved' ? AppColors.successGreen : AppColors.errorRed,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _promptReject(String requestId) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Join Request'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            hintText: 'Optional rejection reason',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              minimumSize: const Size(0, 40),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _review(requestId, 'rejected', reason: reasonCtrl.text.trim());
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _teacherClient == null
              ? 'Teacher Sign In'
              : 'Student Join Requests (${_requests.length})',
        ),
        actions: [
          if (_teacherClient != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _isLoadingRequests ? null : _loadRequests,
            ),
        ],
      ),
      body: SafeArea(
        child: _teacherClient == null
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sign in with your teacher account to review pending classroom join requests.',
                      style: TextStyle(fontSize: 14, color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Teacher Email',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: AppColors.errorRed)),
                    ],
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: _isAuthenticating ? null : _signInTeacher,
                      child: _isAuthenticating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Sign In as Teacher'),
                    ),
                  ],
                ),
              )
            : _isLoadingRequests
                ? const Center(child: CircularProgressIndicator())
                : _requests.isEmpty
                    ? const Center(
                        child: Text(
                          'No pending student join requests.',
                          style: TextStyle(fontSize: 15, color: AppColors.secondaryText),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _requests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, idx) {
                          final r = _requests[idx];
                          final reqId = r['request_id'].toString();
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (r['student_name'] ?? 'Student').toString(),
                                  style: const TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Classroom: ${r['classroom_name']} • ${(r['class_id'] ?? '').toString().toUpperCase().replaceAll('_', ' ')}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryIndigo),
                                ),
                                const SizedBox(height: 6),
                                Text('School: ${r['school_name'] ?? '-'}',
                                    style: const TextStyle(fontSize: 13)),
                                Text(
                                    'Address: ${r['school_address'] ?? '-'}, ${r['district'] ?? '-'}, ${r['state'] ?? '-'}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                                Text('Submitted: ${r['requested_at'] ?? ''}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.successGreen,
                                          minimumSize: const Size(0, 42),
                                        ),
                                        onPressed: () => _review(reqId, 'approved'),
                                        child: const Text('Accept Request'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.errorRed,
                                          side: const BorderSide(color: AppColors.errorRed),
                                          minimumSize: const Size(0, 42),
                                        ),
                                        onPressed: () => _promptReject(reqId),
                                        child: const Text('Reject Request'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
