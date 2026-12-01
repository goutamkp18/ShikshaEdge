import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../services/classroom/classroom_service.dart';
import '../../shared/providers/app_providers.dart';

class _PresetSchool {
  const _PresetSchool({
    required this.name,
    required this.location,
    required this.district,
    required this.state,
  });

  final String name;
  final String location;
  final String district;
  final String state;
}

const List<_PresetSchool> _presetSchools = [
  _PresetSchool(
    name: 'Pragnya English Medium School',
    location: 'Kalaburagi, Karnataka',
    district: 'Kalaburagi',
    state: 'Karnataka',
  ),
  _PresetSchool(
    name: 'Kendriya Vidyalaya No. 1',
    location: 'Malleswaram, Bengaluru',
    district: 'Bengaluru Urban',
    state: 'Karnataka',
  ),
  _PresetSchool(
    name: 'Government Model Higher Primary School',
    location: 'Vijayanagar, Mysuru',
    district: 'Mysuru',
    state: 'Karnataka',
  ),
  _PresetSchool(
    name: 'Jawahar Navodaya Vidyalaya',
    location: 'Dharwad, Karnataka',
    district: 'Dharwad',
    state: 'Karnataka',
  ),
  _PresetSchool(
    name: 'Delhi Public School',
    location: 'Hadapsar, Pune',
    district: 'Pune',
    state: 'Maharashtra',
  ),
];

const List<String> _presetDistricts = [
  'Kalaburagi',
  'Bengaluru Urban',
  'Mysuru',
  'Dharwad',
  'Pune',
  'Other',
];

const List<String> _presetStates = [
  'Karnataka',
  'Maharashtra',
  'Telangana',
  'Tamil Nadu',
  'Other',
];

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _schoolNameController = TextEditingController();
  final _schoolAddressController = TextEditingController();
  final _districtController = TextEditingController();
  final _stateController = TextEditingController();

  bool _isSignInMode = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String? _selectedClassId; // 'class_3' .. 'class_7'
  String? _selectedPresetSchool;
  String? _selectedDistrictOption;
  String? _selectedStateOption;
  String _selectedLanguage = 'en';
  String _selectedAvatar = 'avatar_owl';
  String? _errorMessage;

  static const List<Map<String, String>> _grades = [
    {'id': 'class_3', 'label': 'Grade 3'},
    {'id': 'class_4', 'label': 'Grade 4'},
    {'id': 'class_5', 'label': 'Grade 5'},
    {'id': 'class_6', 'label': 'Grade 6'},
    {'id': 'class_7', 'label': 'Grade 7'},
  ];

  static const List<Map<String, String>> _avatars = [
    {'id': 'avatar_owl', 'label': '🦉 Wise Owl'},
    {'id': 'avatar_lion', 'label': '🦁 Brave Lion'},
    {'id': 'avatar_elephant', 'label': '🐘 Strong Elephant'},
    {'id': 'avatar_fox', 'label': '🦊 Quick Fox'},
    {'id': 'avatar_rocket', 'label': '🚀 Explorer'},
    {'id': 'avatar_star', 'label': '🌟 Bright Star'},
  ];

  bool get _areRequiredFieldsFilled {
    final usernameFilled = _usernameController.text.trim().isNotEmpty;
    final passFilled = _passwordController.text.isNotEmpty;
    if (_isSignInMode) {
      return usernameFilled && passFilled;
    }
    return _nameController.text.trim().isNotEmpty &&
        _phoneController.text.trim().isNotEmpty &&
        usernameFilled &&
        passFilled &&
        _confirmPasswordController.text.isNotEmpty &&
        _schoolNameController.text.trim().isNotEmpty &&
        _schoolAddressController.text.trim().isNotEmpty &&
        _districtController.text.trim().isNotEmpty &&
        _stateController.text.trim().isNotEmpty;
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 2),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      setState(() => _errorMessage = 'Please fix the highlighted fields above.');
      return;
    }
    if (!_isSignInMode && _selectedClassId == null) {
      setState(() => _errorMessage = 'Please select your academic grade (Grades 3–7).');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final classroomService = ref.read(classroomServiceProvider);
      if (_isSignInMode) {
        await classroomService.signInStudentWithUsername(
          username: _usernameController.text,
          password: _passwordController.text,
        );
      } else {
        await classroomService.registerStudentWithUsername(
          username: _usernameController.text,
          password: _passwordController.text,
          fullName: _nameController.text,
          phoneNumber: _phoneController.text,
          schoolName: _schoolNameController.text,
          schoolAddress: _schoolAddressController.text,
          district: _districtController.text,
          state: _stateController.text,
          classId: _selectedClassId!,
          preferredLanguage: _selectedLanguage,
          avatarId: _selectedAvatar,
        );
      }

      ref.read(localeProvider.notifier).setLocale(_selectedLanguage);
      ref.read(activeViewClassIdProvider.notifier).state = null;
      await ref.read(activeStudentProvider.notifier).refresh();

      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _schoolNameController.dispose();
    _schoolAddressController.dispose();
    _districtController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSignInMode ? 'Student Sign In' : 'Student Registration'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primaryIndigo.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school_outlined, color: AppColors.primaryIndigo, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isSignInMode
                              ? 'Sign in with your unique username and password.'
                              : 'Create your student account with a unique username. After login, enter your teacher\'s classroom code on the dashboard.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryIndigo.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Register')),
                        selected: !_isSignInMode,
                        onSelected: (_) => setState(() {
                          _isSignInMode = false;
                          _errorMessage = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Sign In')),
                        selected: _isSignInMode,
                        onSelected: (_) => setState(() {
                          _isSignInMode = true;
                          _errorMessage = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                const Text(
                  'Personal & Account Information',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryIndigo,
                  ),
                ),
                const SizedBox(height: 12),

                if (!_isSignInMode) ...[
                  const Text('Full Name *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputDecoration(
                      hint: 'Enter your full name',
                      icon: Icons.person_outline_rounded,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Full name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  const Text('Phone Number (Contact Info) *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text(
                    'Used for school contact only (siblings may share a parent\'s number).',
                    style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      hint: '10-digit parent/student contact number',
                      icon: Icons.phone_android_rounded,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Phone number is required';
                      }
                      if (ClassroomService.normalizeIndianPhone(val) == null) {
                        return 'Enter a valid 10-digit Indian phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                ],

                const Text('Unique Username *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _usernameController,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: _inputDecoration(
                    hint: 'e.g. ananya_5a',
                    icon: Icons.alternate_email_rounded,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Username is required';
                    }
                    if (!ClassroomService.isValidUsername(val)) {
                      return '3–30 chars: letters, numbers, _ or .';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                const Text('Password *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: _inputDecoration(
                    hint: 'Minimum 6 characters',
                    icon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Password is required';
                    }
                    if (val.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                if (!_isSignInMode) ...[
                  const Text('Confirm Password *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    decoration: _inputDecoration(
                      hint: 'Re-enter your password',
                      icon: Icons.lock_reset_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                            _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please confirm your password';
                      }
                      if (val != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'School Information',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryIndigo,
                    ),
                  ),
                  const SizedBox(height: 12),

                  const Text('Select School *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPresetSchool,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      hint: 'Choose your school or Other',
                      icon: Icons.school_outlined,
                    ),
                    items: [
                      ..._presetSchools.map(
                        (s) => DropdownMenuItem(
                          value: s.name,
                          child: Text(s.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const DropdownMenuItem(
                        value: '__other__',
                        child: Text('Other (Enter manually)'),
                      ),
                    ],
                    validator: (v) => v == null ? 'Please select a school or Other' : null,
                    onChanged: (v) {
                      setState(() {
                        _selectedPresetSchool = v;
                        if (v == null || v == '__other__') {
                          _schoolNameController.clear();
                          _schoolAddressController.clear();
                          _districtController.clear();
                          _stateController.clear();
                          _selectedDistrictOption = null;
                          _selectedStateOption = null;
                        } else {
                          final match = _presetSchools.firstWhere((s) => s.name == v);
                          _schoolNameController.text = match.name;
                          _schoolAddressController.text = match.location;
                          _districtController.text = match.district;
                          _stateController.text = match.state;
                          _selectedDistrictOption = match.district;
                          _selectedStateOption = match.state;
                        }
                      });
                    },
                  ),
                  if (_selectedPresetSchool == '__other__') ...[
                    const SizedBox(height: 14),
                    const Text('School Name *',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _schoolNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputDecoration(
                        hint: 'Enter your school name',
                        icon: Icons.account_balance_rounded,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'School name is required';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 14),

                  const Text('School Address / Location *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _schoolAddressController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputDecoration(
                      hint: 'Village, town, or school locality',
                      icon: Icons.location_on_outlined,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'School address is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('District *',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedDistrictOption,
                              isExpanded: true,
                              decoration: _inputDecoration(
                                hint: 'District',
                                icon: Icons.map_outlined,
                              ),
                              items: _presetDistricts
                                  .map(
                                    (d) => DropdownMenuItem(
                                      value: d,
                                      child: Text(d, overflow: TextOverflow.ellipsis),
                                    ),
                                  )
                                  .toList(),
                              validator: (v) => v == null ? 'Required' : null,
                              onChanged: (v) {
                                setState(() {
                                  _selectedDistrictOption = v;
                                  if (v != null && v != 'Other') {
                                    _districtController.text = v;
                                  } else {
                                    _districtController.clear();
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('State *',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedStateOption,
                              isExpanded: true,
                              decoration: _inputDecoration(
                                hint: 'State',
                                icon: Icons.flag_outlined,
                              ),
                              items: _presetStates
                                  .map(
                                    (st) => DropdownMenuItem(
                                      value: st,
                                      child: Text(st, overflow: TextOverflow.ellipsis),
                                    ),
                                  )
                                  .toList(),
                              validator: (v) => v == null ? 'Required' : null,
                              onChanged: (v) {
                                setState(() {
                                  _selectedStateOption = v;
                                  if (v != null && v != 'Other') {
                                    _stateController.text = v;
                                  } else {
                                    _stateController.clear();
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_selectedDistrictOption == 'Other' ||
                      _selectedStateOption == 'Other') ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (_selectedDistrictOption == 'Other')
                          Expanded(
                            child: TextFormField(
                              controller: _districtController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _inputDecoration(
                                hint: 'Enter District *',
                                icon: Icons.map_outlined,
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty) ? 'Required' : null,
                            ),
                          ),
                        if (_selectedDistrictOption == 'Other' &&
                            _selectedStateOption == 'Other')
                          const SizedBox(width: 12),
                        if (_selectedStateOption == 'Other')
                          Expanded(
                            child: TextFormField(
                              controller: _stateController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _inputDecoration(
                                hint: 'Enter State *',
                                icon: Icons.flag_outlined,
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty) ? 'Required' : null,
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),

                  const Text('Academic Grade *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text(
                    'Select one grade (Grades 3–7 supported).',
                    style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _grades.map((g) {
                      final isSelected = _selectedClassId == g['id'];
                      return ChoiceChip(
                        label: Text(
                          g['label']!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : AppColors.primaryText,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primaryIndigo,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.primaryIndigo : const Color(0xFFCBD5E1),
                        ),
                        onSelected: (_) => setState(() => _selectedClassId = g['id']),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  const Text(
                    'Preferred Language',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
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

                  const Text(
                    'Choose Avatar',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _avatars.map((av) {
                      final isSelected = _selectedAvatar == av['id'];
                      return InkWell(
                        onTap: () => setState(() => _selectedAvatar = av['id']!),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryIndigo.withValues(alpha: 0.12)
                                : Colors.white,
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
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.errorRed),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: AppColors.errorRed, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: AppColors.errorRed,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: (!_isLoading && _areRequiredFieldsFilled) ? _submit : null,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(_isSignInMode ? 'Sign In' : 'Create Student Account'),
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
