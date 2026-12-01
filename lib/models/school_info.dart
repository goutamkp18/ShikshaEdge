class SchoolInfo {
  const SchoolInfo({
    required this.id,
    required this.name,
    this.location,
    this.district,
    this.state,
    this.schoolType,
    this.contactNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? location;
  final String? district;
  final String? state;
  final String? schoolType;
  final String? contactNumber;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get formattedAddress {
    final parts = [
      if (location != null && location!.trim().isNotEmpty) location!.trim(),
      if (district != null && district!.trim().isNotEmpty) district!.trim(),
      if (state != null && state!.trim().isNotEmpty) state!.trim(),
    ];
    return parts.join(', ');
  }

  factory SchoolInfo.fromJson(Map<String, dynamic> json) {
    return SchoolInfo(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      location: json['location'] as String?,
      district: json['district'] as String?,
      state: json['state'] as String?,
      schoolType: json['school_type'] as String?,
      contactNumber: json['contact_number'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'district': district,
      'state': state,
      'school_type': schoolType,
      'contact_number': contactNumber,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
