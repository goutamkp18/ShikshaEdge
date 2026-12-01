import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class TeacherRegistrationScreen extends ConsumerStatefulWidget {
  const TeacherRegistrationScreen({super.key});

  @override
  ConsumerState<TeacherRegistrationScreen> createState() =>
      _TeacherRegistrationScreenState();
}

class _ExampleSchool {
  const _ExampleSchool({
    required this.name,
    required this.location,
    required this.district,
    required this.state,
    required this.schoolType,
  });

  final String name;
  final String location;
  final String district;
  final String state;
  final String schoolType;
}

const List<_ExampleSchool> _exampleSchools = [
  _ExampleSchool(
    name: 'Pragnya English Medium School',
    location: 'Kalaburagi, Karnataka',
    district: 'Kalaburagi',
    state: 'Karnataka',
    schoolType: 'Private Unaided',
  ),
  _ExampleSchool(
    name: 'Kendriya Vidyalaya No. 1',
    location: 'Malleswaram, Bengaluru',
    district: 'Bengaluru Urban',
    state: 'Karnataka',
    schoolType: 'Kendriya Vidyalaya',
  ),
  _ExampleSchool(
    name: 'Government Model Higher Primary School',
    location: 'Vijayanagar, Mysuru',
    district: 'Mysuru',
    state: 'Karnataka',
    schoolType: 'Government',
  ),
  _ExampleSchool(
    name: 'Jawahar Navodaya Vidyalaya',
    location: 'Dharwad, Karnataka',
    district: 'Dharwad',
    state: 'Karnataka',
    schoolType: 'JNV / Navodaya',
  ),
  _ExampleSchool(
    name: 'Delhi Public School',
    location: 'Hadapsar, Pune',
    district: 'Pune',
    state: 'Maharashtra',
    schoolType: 'Private Unaided',
  ),
];

const List<String> _exampleDistricts = [
  'Kalaburagi',
  'Bengaluru Urban',
  'Mysuru',
  'Dharwad',
  'Pune',
  'Other',
];

const List<String> _exampleStates = [
  'Karnataka',
  'Maharashtra',
  'Telangana',
  'Tamil Nadu',
  'Other',
];

class _TeacherRegistrationScreenState
    extends ConsumerState<TeacherRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _schoolNameCtrl = TextEditingController();
  final _schoolAddressCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();

  String? _selectedPresetSchool;
  String? _selectedDistrictOption;
  String? _selectedStateOption;
  String? _selectedSchoolType;
  final Set<int> _selectedGrades = {3, 4, 5};
  bool _obscurePassword = true;
  bool _submitted = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _schoolNameCtrl.dispose();
    _schoolAddressCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGrades.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one grade (Grades 3–8).'),
        ),
      );
      return;
    }

    await ref.read(authControllerProvider.notifier).registerTeacher(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          contactNumber: _phoneCtrl.text.trim(),
          schoolName: _schoolNameCtrl.text.trim(),
          schoolLocation: _schoolAddressCtrl.text.trim(),
          district: _districtCtrl.text.trim(),
          stateName: _stateCtrl.text.trim(),
          schoolType: _selectedSchoolType,
          gradesTaught: _selectedGrades.toList()..sort(),
        );

    final err = ref.read(authControllerProvider).errorMessage;
    if (err == null && mounted) {
      setState(() => _submitted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final conn = ref.watch(connectivityProvider);

    if (_submitted) {
      return Scaffold(
        appBar: AppBar(title: const Text('Registration Submitted')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  size: 64,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Registration Awaiting Approval',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your registration for ${_schoolNameCtrl.text.trim()} has been submitted with a pending status.\n\nAn administrator must review and approve your request before you can access the Teacher Portal. You will receive a welcome and activation email once approved.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () => context.go('/welcome'),
                  child: const Text('Return to Welcome Screen'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Registration')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!conn.isOnline) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.wifi_off_rounded,
                            color: AppTheme.warningAmber),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Internet connection required. Teacher registration cannot be submitted offline.',
                            style: TextStyle(
                              color: AppTheme.warningAmber,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'Personal Information',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter your full name (min 2 characters).'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    final email = v?.trim() ?? '';
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number *',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final phone = v?.trim() ?? '';
                    if (phone.length < 7 || phone.length > 20) {
                      return 'Enter a valid phone number (7–20 digits).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Password *',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Password must be at least 8 characters.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPasswordCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password *',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (v) => v != _passwordCtrl.text
                      ? 'Passwords do not match.'
                      : null,
                ),
                const SizedBox(height: 22),
                const Text(
                  'School Information',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedPresetSchool,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Select School *',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  items: [
                    ..._exampleSchools.map(
                      (s) => DropdownMenuItem(
                        value: s.name,
                        child: Text(
                          s.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const DropdownMenuItem(
                      value: '__other__',
                      child: Text('Other (Enter manually)'),
                    ),
                  ],
                  validator: (v) =>
                      v == null ? 'Please select a school or Other.' : null,
                  onChanged: (v) {
                    setState(() {
                      _selectedPresetSchool = v;
                      if (v == null || v == '__other__') {
                        _schoolNameCtrl.clear();
                        _schoolAddressCtrl.clear();
                        _districtCtrl.clear();
                        _stateCtrl.clear();
                        _selectedDistrictOption = null;
                        _selectedStateOption = null;
                        _selectedSchoolType = null;
                      } else {
                        final match = _exampleSchools.firstWhere(
                          (s) => s.name == v,
                        );
                        _schoolNameCtrl.text = match.name;
                        _schoolAddressCtrl.text = match.location;
                        _districtCtrl.text = match.district;
                        _stateCtrl.text = match.state;
                        _selectedDistrictOption = match.district;
                        _selectedStateOption = match.state;
                        _selectedSchoolType = match.schoolType;
                      }
                    });
                  },
                ),
                if (_selectedPresetSchool == '__other__') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _schoolNameCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'School Name *',
                      prefixIcon: Icon(Icons.apartment_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'School name is mandatory.'
                        : null,
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _schoolAddressCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'School Address / Location *',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter the school address or location.'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedDistrictOption,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'District *',
                        ),
                        items: _exampleDistricts
                            .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(d, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        validator: (v) => v == null ? 'Required' : null,
                        onChanged: (v) {
                          setState(() {
                            _selectedDistrictOption = v;
                            if (v != null && v != 'Other') {
                              _districtCtrl.text = v;
                            } else {
                              _districtCtrl.clear();
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStateOption,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'State *',
                        ),
                        items: _exampleStates
                            .map((st) => DropdownMenuItem(
                                  value: st,
                                  child:
                                      Text(st, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        validator: (v) => v == null ? 'Required' : null,
                        onChanged: (v) {
                          setState(() {
                            _selectedStateOption = v;
                            if (v != null && v != 'Other') {
                              _stateCtrl.text = v;
                            } else {
                              _stateCtrl.clear();
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
                if (_selectedDistrictOption == 'Other' ||
                    _selectedStateOption == 'Other') ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_selectedDistrictOption == 'Other')
                        Expanded(
                          child: TextFormField(
                            controller: _districtCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Enter District *',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      if (_selectedDistrictOption == 'Other' &&
                          _selectedStateOption == 'Other')
                        const SizedBox(width: 12),
                      if (_selectedStateOption == 'Other')
                        Expanded(
                          child: TextFormField(
                            controller: _stateCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Enter State *',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedSchoolType,
                  decoration: const InputDecoration(
                    labelText: 'School Type',
                    prefixIcon: Icon(Icons.domain_outlined),
                  ),
                  items: AppConstants.schoolTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSchoolType = v),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Grades Taught (Grades 3–8 Only) *',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.supportedGrades.map((grade) {
                    final selected = _selectedGrades.contains(grade);
                    return FilterChip(
                      label: Text('Grade $grade'),
                      selected: selected,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedGrades.add(grade);
                          } else {
                            _selectedGrades.remove(grade);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                if (authState.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      authState.errorMessage!,
                      style: const TextStyle(
                        color: AppTheme.errorRed,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: authState.isLoading ? null : _submit,
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit Registration Request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
