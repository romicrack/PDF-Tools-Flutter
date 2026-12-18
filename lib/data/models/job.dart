import 'dart:convert';

class JobRecord {
  final int? id;
  final String type;
  final String status;
  final List<String> inputPaths;
  final Map<String, dynamic> options;
  final List<String> outputPaths;
  final double progress;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  const JobRecord({
    this.id,
    required this.type,
    required this.status,
    required this.inputPaths,
    this.options = const {},
    this.outputPaths = const [],
    this.progress = 0,
    this.errorMessage,
    required this.createdAt,
    this.startedAt,
    this.finishedAt,
  });

  JobRecord copyWith({
    int? id,
    String? type,
    String? status,
    List<String>? inputPaths,
    Map<String, dynamic>? options,
    List<String>? outputPaths,
    double? progress,
    String? errorMessage,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) {
    return JobRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      inputPaths: inputPaths ?? this.inputPaths,
      options: options ?? this.options,
      outputPaths: outputPaths ?? this.outputPaths,
      progress: progress ?? this.progress,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type,
    'status': status,
    'inputPaths': jsonEncode(inputPaths),
    'options': jsonEncode(options),
    'outputPaths': jsonEncode(outputPaths),
    'progress': progress,
    'errorMessage': errorMessage,
    'createdAt': createdAt.toIso8601String(),
    'startedAt': startedAt?.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
  };

  factory JobRecord.fromMap(Map<String, dynamic> map) {
    return JobRecord(
      id: map['id'] as int?,
      type: map['type'] as String,
      status: map['status'] as String,
      inputPaths: List<String>.from(
        jsonDecode(map['inputPaths'] as String? ?? '[]'),
      ),
      options: Map<String, dynamic>.from(
        jsonDecode(map['options'] as String? ?? '{}'),
      ),
      outputPaths: List<String>.from(
        jsonDecode(map['outputPaths'] as String? ?? '[]'),
      ),
      progress: (map['progress'] as num?)?.toDouble() ?? 0,
      errorMessage: map['errorMessage'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      startedAt: map['startedAt'] != null
          ? DateTime.parse(map['startedAt'] as String)
          : null,
      finishedAt: map['finishedAt'] != null
          ? DateTime.parse(map['finishedAt'] as String)
          : null,
    );
  }
}

class SettingEntry {
  final String key;
  final String value;
  const SettingEntry({required this.key, required this.value});
  Map<String, dynamic> toMap() => {'key': key, 'value': value};
  factory SettingEntry.fromMap(Map<String, dynamic> map) =>
      SettingEntry(key: map['key'] as String, value: map['value'] as String);
}
