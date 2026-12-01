import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../services/classroom/classroom_service.dart';
import '../../shared/providers/app_providers.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();

  String _selectedLanguage = 'en';
  String _selectedAvatar = 'avatar_owl';
  bool _isLoading = false;
  bool _isVerifying = false;

  ClassroomVerificationResult? _verificationResult;

  final List<Map<String, String>> _avatars = const [
    {'id': 'avatar_owl', 'label': '🦉 Wise Owl'},
    {'id': 'avatar_lion', 'label': '🦁 Brave Lion'},
    {'id': 'avatar_elephant', 'label': '🐘 Strong Elephant'},
    {'id': 'avatar_fox', 'label': '🦊 Quick Fox'},
    {'id': 'avatar_rocket', 'label': '🚀 Explorer'},
    {'id': 'avatar_star', 'label': '🌟 Bright Star'},
  ];

  Future<void> _verifyClassroom() async {
    final rawCode = _codeController.text.trim();
    if (rawCode.isEmpty) {
      setState(() {
        _verificationResult = ClassroomVerificationResult(
          valid: false,
          normalizedCode: '',
          errorMessage: 'Please enter your teacher\'s classroom code.',
        );
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _verificationResult = null;
    });

    final classroomService = ref.read(classroomServiceProvider);
    final res = await classroomService.verifyClassroomCode(rawCode);

    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      _verificationResult = res;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_verificationResult == null || !_verificationResult!.valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please verify a valid classroom code before continuing.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final classroomService = ref.read(classroomServiceProvider);
      await classroomService.registerAndEnrollStudent(
        name: _nameController.text,
        verifiedCode: _verificationResult!.normalizedCode,
        preferredLanguage: _selectedLanguage,
        avatarId: _selectedAvatar,
      );

      ref.read(localeProvider.notifier).setLocale(_selectedLanguage);
      ref.read(activeViewClassIdProvider.notifier).state = null;
      await ref.read(activeStudentProvider.notifier).refresh();

      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isVerified = _verificationResult?.valid == true;
    final canSubmit = !_isLoading && !_isVerifying && isVerified && _nameController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.translate('create_profile')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school_outlined, color: AppColors.primaryIndigo, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Enter your teacher\'s classroom code. Your academic class (Classes 3–7) is assigned automatically.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryIndigo.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Name field
                Text(
                  loc.translate('student_name'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: loc.translate('enter_name'),
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter student name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Mandatory Classroom Code + Verify Button
                const Text(
                  'Classroom Code *',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (_) {
                          if (_verificationResult != null) {
                            setState(() => _verificationResult = null);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'e.g. KA-CLS5-A',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(Icons.qr_code_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Classroom code is required';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _verifyClassroom,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isVerifying
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Verify\nClassroom', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),

                // Classroom Verification Status Card
                if (_verificationResult != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isVerified ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isVerified ? AppColors.successGreen : AppColors.errorRed,
                      ),
                    ),
                    child: isVerified
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.verified_rounded, color: AppColors.successGreen, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Classroom Verified',
                                    style: TextStyle(fontWeight: FontWeight.w800, color: Colors.green.shade800),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Classroom: ${_verificationResult!.classroomName ?? _verificationResult!.normalizedCode}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Assigned Class: ${_verificationResult!.classId!.toUpperCase().replaceAll('_', ' ')}${_verificationResult!.section != null && _verificationResult!.section!.isNotEmpty ? ' • Section ${_verificationResult!.section}' : ''}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryIndigo),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.errorRed, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _verificationResult!.errorMessage ?? 'Invalid classroom code.',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.errorRed),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
                const SizedBox(height: 20),

                // Preferred Language
                Text(
                  loc.translate('select_language'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildLanguageChip('en', 'English'),
                    const SizedBox(width: 10),
                    _buildLanguageChip('kn', 'ಕನ್ನಡ'),
                    const SizedBox(width: 10),
                    _buildLanguageChip('hi', 'हिन्दी'),
                  ],
                ),
                const SizedBox(height: 20),

                // Avatar Selection
                Text(
                  loc.translate('select_avatar'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _avatars.map((av) {
                    final isSelected = _selectedAvatar == av['id'];
                    return InkWell(
                      onTap: () => setState(() => _selectedAvatar = av['id']!),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryIndigo.withOpacity(0.12) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? AppColors.primaryIndigo : const Color(0xFFE2E8F0),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          av['label']!,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? AppColors.primaryIndigo : AppColors.primaryText,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 32),

                // Submit Button (Disabled until classroom is verified)
                ElevatedButton(
                  onPressed: canSubmit ? _submit : null,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(loc.translate('save_profile')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageChip(String code, String label) {
    final isSelected = _selectedLanguage == code;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedLanguage = code),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryIndigo : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primaryIndigo : const Color(0xFFCBD5E1),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.primaryText,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
