/// Tracks cumulative quiz performance for a single concept/topic tied to a course and notes.
class WeakSpotModel {
  final String id;
  final String? courseId;
  final String? courseCode;
  final String topic;
  final List<String> documentIds;
  final List<String> documentTitles;
  final int attempts;
  final int correctCount;
  final String? lastMissedQuestion;
  final String? lastExplanation;
  final DateTime lastTestedAt;

  const WeakSpotModel({
    required this.id,
    this.courseId,
    this.courseCode,
    required this.topic,
    this.documentIds = const [],
    this.documentTitles = const [],
    required this.attempts,
    required this.correctCount,
    this.lastMissedQuestion,
    this.lastExplanation,
    required this.lastTestedAt,
  });

  /// Canonical storage key combining course scope and normalized topic name.
  static String buildId(String? courseId, String topic) {
    final normalizedTopic =
        topic.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return '${courseId ?? 'general'}::$normalizedTopic';
  }

  int get masteryPercent =>
      attempts <= 0 ? 0 : ((correctCount / attempts) * 100).round().clamp(0, 100);

  int get missedCount => (attempts - correctCount).clamp(0, attempts);

  bool get needsReview => masteryPercent < 70;

  bool get isMastered => attempts > 0 && masteryPercent >= 80;

  WeakSpotModel copyWith({
    String? id,
    String? courseId,
    String? courseCode,
    String? topic,
    List<String>? documentIds,
    List<String>? documentTitles,
    int? attempts,
    int? correctCount,
    String? lastMissedQuestion,
    String? lastExplanation,
    DateTime? lastTestedAt,
  }) {
    return WeakSpotModel(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      courseCode: courseCode ?? this.courseCode,
      topic: topic ?? this.topic,
      documentIds: documentIds ?? this.documentIds,
      documentTitles: documentTitles ?? this.documentTitles,
      attempts: attempts ?? this.attempts,
      correctCount: correctCount ?? this.correctCount,
      lastMissedQuestion: lastMissedQuestion ?? this.lastMissedQuestion,
      lastExplanation: lastExplanation ?? this.lastExplanation,
      lastTestedAt: lastTestedAt ?? this.lastTestedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'courseCode': courseCode,
        'topic': topic,
        'documentIds': documentIds,
        'documentTitles': documentTitles,
        'attempts': attempts,
        'correctCount': correctCount,
        'lastMissedQuestion': lastMissedQuestion,
        'lastExplanation': lastExplanation,
        'lastTestedAt': lastTestedAt.toIso8601String(),
      };

  factory WeakSpotModel.fromJson(Map<String, dynamic> json) {
    return WeakSpotModel(
      id: (json['id'] ?? '').toString(),
      courseId: json['courseId'] as String?,
      courseCode: json['courseCode'] as String?,
      topic: (json['topic'] ?? 'Course Concept').toString(),
      documentIds: (json['documentIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      documentTitles: (json['documentTitles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
      lastMissedQuestion: json['lastMissedQuestion'] as String?,
      lastExplanation: json['lastExplanation'] as String?,
      lastTestedAt: json['lastTestedAt'] != null
          ? DateTime.tryParse(json['lastTestedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
