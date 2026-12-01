// Domain models for ShikshaEdge offline-first architecture

class Student {
  final String id;
  final String? username;
  final String name;
  final String classId;
  final String preferredLanguage; // 'en', 'kn', 'hi'
  final String avatarId;
  final String? phoneNumber; // Contact info only (siblings may share)
  final String? schoolName;
  final String? schoolAddress;
  final String? district;
  final String? state;
  final String? classroomCode;
  final String? classroomId;
  final String? classroomName;
  final String? classroomSection;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final DateTime? updatedAt;

  Student({
    required this.id,
    this.username,
    required this.name,
    required this.classId,
    required this.preferredLanguage,
    required this.avatarId,
    this.phoneNumber,
    this.schoolName,
    this.schoolAddress,
    this.district,
    this.state,
    this.classroomCode,
    this.classroomId,
    this.classroomName,
    this.classroomSection,
    required this.createdAt,
    required this.lastActiveAt,
    this.updatedAt,
  });

  bool get hasApprovedClassroom =>
      (classroomId != null && classroomId!.trim().isNotEmpty) ||
      (classroomCode != null && classroomCode!.trim().isNotEmpty);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'name': name,
      'class_id': classId,
      'preferred_language': preferredLanguage,
      'avatar_id': avatarId,
      'phone_number': phoneNumber,
      'school_name': schoolName,
      'school_address': schoolAddress,
      'district': district,
      'state': state,
      'classroom_code': classroomCode,
      'classroom_id': classroomId,
      'classroom_name': classroomName,
      'classroom_section': classroomSection,
      'created_at': createdAt.toIso8601String(),
      'last_active_at': lastActiveAt.toIso8601String(),
      'updated_at': (updatedAt ?? lastActiveAt).toIso8601String(),
    };
  }

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] as String,
      username: map['username'] as String?,
      name: map['name'] as String,
      classId: map['class_id'] as String,
      preferredLanguage: map['preferred_language'] as String,
      avatarId: map['avatar_id'] as String,
      phoneNumber: map['phone_number'] as String?,
      schoolName: map['school_name'] as String?,
      schoolAddress: map['school_address'] as String?,
      district: map['district'] as String?,
      state: map['state'] as String?,
      classroomCode: map['classroom_code'] as String?,
      classroomId: map['classroom_id'] as String?,
      classroomName: map['classroom_name'] as String?,
      classroomSection: map['classroom_section'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      lastActiveAt: DateTime.parse(map['last_active_at'] as String),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'] as String)
          : null,
    );
  }

  Student copyWith({
    String? username,
    String? name,
    String? classId,
    String? preferredLanguage,
    String? avatarId,
    String? phoneNumber,
    String? schoolName,
    String? schoolAddress,
    String? district,
    String? state,
    String? classroomCode,
    String? classroomId,
    String? classroomName,
    String? classroomSection,
    bool clearClassroom = false,
    DateTime? lastActiveAt,
    DateTime? updatedAt,
  }) {
    return Student(
      id: id,
      username: username ?? this.username,
      name: name ?? this.name,
      classId: classId ?? this.classId,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      avatarId: avatarId ?? this.avatarId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      schoolName: schoolName ?? this.schoolName,
      schoolAddress: schoolAddress ?? this.schoolAddress,
      district: district ?? this.district,
      state: state ?? this.state,
      classroomCode: clearClassroom ? null : (classroomCode ?? this.classroomCode),
      classroomId: clearClassroom ? null : (classroomId ?? this.classroomId),
      classroomName: clearClassroom ? null : (classroomName ?? this.classroomName),
      classroomSection: clearClassroom ? null : (classroomSection ?? this.classroomSection),
      createdAt: createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum ClassroomEnrollmentStatus {
  notJoined,
  pending,
  approved,
  rejected,
  cancelled,
}

class ClassroomJoinRequestInfo {
  final String requestId;
  final String studentId;
  final String classroomId;
  final String classroomName;
  final String classId;
  final String? section;
  final String code;
  final String status; // 'pending', 'approved', 'rejected', 'cancelled'
  final DateTime requestedAt;
  final DateTime? reviewedAt;
  final String? rejectionReason;

  const ClassroomJoinRequestInfo({
    required this.requestId,
    required this.studentId,
    required this.classroomId,
    required this.classroomName,
    required this.classId,
    this.section,
    required this.code,
    required this.status,
    required this.requestedAt,
    this.reviewedAt,
    this.rejectionReason,
  });

  Map<String, dynamic> toMap() {
    return {
      'request_id': requestId,
      'student_id': studentId,
      'classroom_id': classroomId,
      'classroom_name': classroomName,
      'class_id': classId,
      'section': section,
      'code': code,
      'status': status,
      'requested_at': requestedAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'rejection_reason': rejectionReason,
    };
  }

  factory ClassroomJoinRequestInfo.fromMap(Map<String, dynamic> map, {String? fallbackStudentId}) {
    return ClassroomJoinRequestInfo(
      requestId: (map['request_id'] ?? map['id'] ?? '').toString(),
      studentId: (map['student_id'] ?? fallbackStudentId ?? '').toString(),
      classroomId: (map['classroom_id'] ?? '').toString(),
      classroomName: (map['classroom_name'] ?? 'Classroom').toString(),
      classId: (map['class_id'] ?? '').toString(),
      section: map['section'] as String?,
      code: (map['code'] ?? '').toString(),
      status: (map['status'] ?? 'pending').toString(),
      requestedAt: DateTime.tryParse((map['requested_at'] ?? '').toString()) ?? DateTime.now(),
      reviewedAt: map['reviewed_at'] != null
          ? DateTime.tryParse(map['reviewed_at'].toString())
          : null,
      rejectionReason: map['rejection_reason'] as String?,
    );
  }
}

class StudentEnrollmentState {
  final ClassroomEnrollmentStatus status;
  final String? classroomId;
  final String? classroomName;
  final String? classId;
  final String? section;
  final String? code;
  final ClassroomJoinRequestInfo? latestRequest;
  final bool isFromLocalCache;

  const StudentEnrollmentState({
    required this.status,
    this.classroomId,
    this.classroomName,
    this.classId,
    this.section,
    this.code,
    this.latestRequest,
    this.isFromLocalCache = false,
  });

  bool get isApproved => status == ClassroomEnrollmentStatus.approved;
}

class Subject {
  final String id;
  final String classId;
  final String name;
  final String nameKn;
  final String iconName;
  final String colorHex;
  final int orderIndex;

  Subject({
    required this.id,
    required this.classId,
    required this.name,
    required this.nameKn,
    required this.iconName,
    required this.colorHex,
    required this.orderIndex,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'class_id': classId,
      'name': name,
      'name_kn': nameKn,
      'icon_name': iconName,
      'color_hex': colorHex,
      'order_index': orderIndex,
    };
  }

  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'] as String,
      classId: map['class_id'] as String,
      name: map['name'] as String,
      nameKn: map['name_kn'] as String,
      iconName: map['icon_name'] as String,
      colorHex: map['color_hex'] as String,
      orderIndex: (map['order_index'] as num).toInt(),
    );
  }
}

class Topic {
  final String id;
  final String subjectId;
  final String title;
  final String titleKn;
  final String description;
  final String descriptionKn;
  final int orderIndex;
  final String? revisionPage;

  Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.titleKn,
    required this.description,
    required this.descriptionKn,
    required this.orderIndex,
    this.revisionPage,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subject_id': subjectId,
      'title': title,
      'title_kn': titleKn,
      'description': description,
      'description_kn': descriptionKn,
      'order_index': orderIndex,
      'revision_page': revisionPage,
    };
  }

  factory Topic.fromMap(Map<String, dynamic> map) {
    return Topic(
      id: map['id'] as String,
      subjectId: map['subject_id'] as String,
      title: map['title'] as String,
      titleKn: map['title_kn'] as String,
      description: (map['description'] as String?) ?? '',
      descriptionKn: (map['description_kn'] as String?) ?? '',
      orderIndex: (map['order_index'] as num).toInt(),
      revisionPage: map['revision_page'] as String?,
    );
  }
}

class Skill {
  final String id;
  final String topicId;
  final String name;
  final String nameKn;
  final double initialMastery;

  Skill({
    required this.id,
    required this.topicId,
    required this.name,
    required this.nameKn,
    this.initialMastery = 0.30,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'topic_id': topicId,
      'name': name,
      'name_kn': nameKn,
      'initial_mastery': initialMastery,
    };
  }

  factory Skill.fromMap(Map<String, dynamic> map) {
    return Skill(
      id: map['id'] as String,
      topicId: map['topic_id'] as String,
      name: map['name'] as String,
      nameKn: map['name_kn'] as String,
      initialMastery: (map['initial_mastery'] as num?)?.toDouble() ?? 0.30,
    );
  }
}

class Lesson {
  final String id;
  final String topicId;
  final String skillId;
  final String title;
  final String titleKn;
  final String contentJson;
  final String? audioEnPath;
  final String? audioKnPath;
  final int orderIndex;

  Lesson({
    required this.id,
    required this.topicId,
    required this.skillId,
    required this.title,
    required this.titleKn,
    required this.contentJson,
    this.audioEnPath,
    this.audioKnPath,
    this.orderIndex = 1,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'topic_id': topicId,
      'skill_id': skillId,
      'title': title,
      'title_kn': titleKn,
      'content_json': contentJson,
      'audio_en_path': audioEnPath,
      'audio_kn_path': audioKnPath,
      'order_index': orderIndex,
    };
  }

  factory Lesson.fromMap(Map<String, dynamic> map) {
    return Lesson(
      id: map['id'] as String,
      topicId: map['topic_id'] as String,
      skillId: map['skill_id'] as String,
      title: map['title'] as String,
      titleKn: map['title_kn'] as String,
      contentJson: map['content_json'] as String,
      audioEnPath: map['audio_en_path'] as String?,
      audioKnPath: map['audio_kn_path'] as String?,
      orderIndex: (map['order_index'] as num?)?.toInt() ?? 1,
    );
  }
}

class QuestionOption {
  final String id;
  final String questionId;
  final String optionText;
  final String optionTextKn;
  final String? optionTextHi;
  final bool isCorrect;
  final int orderIndex;

  QuestionOption({
    required this.id,
    required this.questionId,
    required this.optionText,
    required this.optionTextKn,
    this.optionTextHi,
    required this.isCorrect,
    required this.orderIndex,
  });

  String localizedText(String lang) {
    if (lang == 'kn') return optionTextKn;
    if (lang == 'hi') return (optionTextHi != null && optionTextHi!.isNotEmpty) ? optionTextHi! : optionText;
    return optionText;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question_id': questionId,
      'option_text': optionText,
      'option_text_kn': optionTextKn,
      'option_text_hi': optionTextHi,
      'is_correct': isCorrect ? 1 : 0,
      'order_index': orderIndex,
    };
  }

  factory QuestionOption.fromMap(Map<String, dynamic> map) {
    return QuestionOption(
      id: map['id'] as String,
      questionId: map['question_id'] as String,
      optionText: map['option_text'] as String,
      optionTextKn: map['option_text_kn'] as String,
      optionTextHi: map['option_text_hi'] as String?,
      isCorrect: (map['is_correct'] as int) == 1,
      orderIndex: (map['order_index'] as num).toInt(),
    );
  }
}

class Question {
  final String id;
  final String topicId;
  final String skillId;
  final String difficulty; // 'easy', 'medium', 'hard'
  final String questionText;
  final String questionTextKn;
  final String? questionTextHi;
  final String? illustrationType;
  final String? illustrationData;
  final String explanation;
  final String explanationKn;
  final String? explanationHi;
  final String hint;
  final String hintKn;
  final String? hintHi;
  final String? audioEnPath;
  final String? audioKnPath;
  final List<QuestionOption> options;

  Question({
    required this.id,
    required this.topicId,
    required this.skillId,
    required this.difficulty,
    required this.questionText,
    required this.questionTextKn,
    this.questionTextHi,
    this.illustrationType,
    this.illustrationData,
    required this.explanation,
    required this.explanationKn,
    this.explanationHi,
    required this.hint,
    required this.hintKn,
    this.hintHi,
    this.audioEnPath,
    this.audioKnPath,
    this.options = const [],
  });

  bool hasTranslation(String lang) {
    if (lang == 'hi') return questionTextHi != null && questionTextHi!.isNotEmpty;
    return true;
  }

  String localizedQuestion(String lang) {
    if (lang == 'kn') return questionTextKn;
    if (lang == 'hi' && questionTextHi != null && questionTextHi!.isNotEmpty) return questionTextHi!;
    return questionText;
  }

  String localizedHint(String lang) {
    if (lang == 'kn') return hintKn;
    if (lang == 'hi' && hintHi != null && hintHi!.isNotEmpty) return hintHi!;
    return hint;
  }

  String localizedExplanation(String lang) {
    if (lang == 'kn') return explanationKn;
    if (lang == 'hi' && explanationHi != null && explanationHi!.isNotEmpty) return explanationHi!;
    return explanation;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'topic_id': topicId,
      'skill_id': skillId,
      'difficulty': difficulty,
      'question_text': questionText,
      'question_text_kn': questionTextKn,
      'question_text_hi': questionTextHi,
      'illustration_type': illustrationType,
      'illustration_data': illustrationData,
      'explanation': explanation,
      'explanation_kn': explanationKn,
      'explanation_hi': explanationHi,
      'hint': hint,
      'hint_kn': hintKn,
      'hint_hi': hintHi,
      'audio_en_path': audioEnPath,
      'audio_kn_path': audioKnPath,
    };
  }

  factory Question.fromMap(Map<String, dynamic> map, [List<QuestionOption> options = const []]) {
    return Question(
      id: map['id'] as String,
      topicId: map['topic_id'] as String,
      skillId: map['skill_id'] as String,
      difficulty: map['difficulty'] as String,
      questionText: map['question_text'] as String,
      questionTextKn: map['question_text_kn'] as String,
      questionTextHi: map['question_text_hi'] as String?,
      illustrationType: map['illustration_type'] as String?,
      illustrationData: map['illustration_data'] as String?,
      explanation: map['explanation'] as String,
      explanationKn: map['explanation_kn'] as String,
      explanationHi: map['explanation_hi'] as String?,
      hint: map['hint'] as String,
      hintKn: map['hint_kn'] as String,
      hintHi: map['hint_hi'] as String?,
      audioEnPath: map['audio_en_path'] as String?,
      audioKnPath: map['audio_kn_path'] as String?,
      options: options,
    );
  }
}

class Attempt {
  final String id;
  final String studentId;
  final String questionId;
  final String topicId;
  final String skillId;
  final String selectedOptionId;
  final bool isCorrect;
  final String difficulty;
  final double masteryBefore;
  final double masteryAfter;
  final DateTime answeredAt;
  final DateTime createdAt;
  final String? contentClassId;

  Attempt({
    required this.id,
    required this.studentId,
    required this.questionId,
    required this.topicId,
    required this.skillId,
    required this.selectedOptionId,
    required this.isCorrect,
    required this.difficulty,
    required this.masteryBefore,
    required this.masteryAfter,
    required this.answeredAt,
    required this.createdAt,
    this.contentClassId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'student_id': studentId,
      'question_id': questionId,
      'topic_id': topicId,
      'skill_id': skillId,
      'selected_option_id': selectedOptionId,
      'is_correct': isCorrect ? 1 : 0,
      'difficulty': difficulty,
      'mastery_before': masteryBefore,
      'mastery_after': masteryAfter,
      'answered_at': answeredAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'content_class_id': contentClassId,
    };
  }

  factory Attempt.fromMap(Map<String, dynamic> map) {
    return Attempt(
      id: map['id'] as String,
      studentId: map['student_id'] as String,
      questionId: map['question_id'] as String,
      topicId: map['topic_id'] as String,
      skillId: map['skill_id'] as String,
      selectedOptionId: map['selected_option_id'] as String,
      isCorrect: (map['is_correct'] as int) == 1,
      difficulty: map['difficulty'] as String,
      masteryBefore: (map['mastery_before'] as num).toDouble(),
      masteryAfter: (map['mastery_after'] as num).toDouble(),
      answeredAt: DateTime.parse(map['answered_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      contentClassId: map['content_class_id'] as String?,
    );
  }
}

class MasteryRecord {
  final String id;
  final String studentId;
  final String skillId;
  final double masteryProbability;
  final int attemptsCount;
  final int correctCount;
  final DateTime lastUpdatedAt;

  MasteryRecord({
    required this.id,
    required this.studentId,
    required this.skillId,
    required this.masteryProbability,
    required this.attemptsCount,
    required this.correctCount,
    required this.lastUpdatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'student_id': studentId,
      'skill_id': skillId,
      'mastery_probability': masteryProbability,
      'attempts_count': attemptsCount,
      'correct_count': correctCount,
      'last_updated_at': lastUpdatedAt.toIso8601String(),
    };
  }

  factory MasteryRecord.fromMap(Map<String, dynamic> map) {
    return MasteryRecord(
      id: map['id'] as String,
      studentId: map['student_id'] as String,
      skillId: map['skill_id'] as String,
      masteryProbability: (map['mastery_probability'] as num).toDouble(),
      attemptsCount: (map['attempts_count'] as int?) ?? 0,
      correctCount: (map['correct_count'] as int?) ?? 0,
      lastUpdatedAt: DateTime.parse(map['last_updated_at'] as String),
    );
  }
}

class SyncQueueItem {
  final String id;
  final String entityType; // 'attempt', 'mastery', 'student_profile', 'lesson_progress'
  final String entityId;
  final String payloadJson;
  final DateTime createdAt;
  final int retryCount;
  final DateTime? lastAttemptAt;
  final String status; // 'pending', 'syncing', 'synced', 'failed'

  SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.payloadJson,
    required this.createdAt,
    this.retryCount = 0,
    this.lastAttemptAt,
    this.status = 'pending',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'entity_type': entityType,
      'entity_id': entityId,
      'payload_json': payloadJson,
      'created_at': createdAt.toIso8601String(),
      'retry_count': retryCount,
      'last_attempt_at': lastAttemptAt?.toIso8601String(),
      'status': status,
    };
  }

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    return SyncQueueItem(
      id: map['id'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as String,
      payloadJson: map['payload_json'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastAttemptAt: map['last_attempt_at'] != null ? DateTime.parse(map['last_attempt_at'] as String) : null,
      status: (map['status'] as String?) ?? 'pending',
    );
  }
}
