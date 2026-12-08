/// One whiteboard snapshot inside a session, already warped to the same flat view.
class BoardSnapshot {
  const BoardSnapshot({
    required this.id,
    required this.imagePath,
    required this.capturedAt,
    this.addedCount = 0,
    this.erasedCount = 0,
    this.diffPath,
  });

  factory BoardSnapshot.fromJson(Map<String, dynamic> json) => BoardSnapshot(
        id: json['id'] as String,
        imagePath: json['imagePath'] as String,
        capturedAt: DateTime.parse(json['capturedAt'] as String),
        addedCount: (json['addedCount'] as num?)?.toInt() ?? 0,
        erasedCount: (json['erasedCount'] as num?)?.toInt() ?? 0,
        diffPath: json['diffPath'] as String?,
      );

  final String id;
  final String imagePath;
  final DateTime capturedAt;
  final int addedCount;
  final int erasedCount;
  final String? diffPath;

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'capturedAt': capturedAt.toIso8601String(),
        'addedCount': addedCount,
        'erasedCount': erasedCount,
        'diffPath': diffPath,
      };
}

/// A named whiteboard: an ordered set of snapshots of the same board.
class BoardSession {
  const BoardSession({
    required this.id,
    required this.title,
    required this.createdAt,
    this.snapshots = const [],
  });

  factory BoardSession.fromJson(Map<String, dynamic> json) => BoardSession(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Board',
        createdAt: DateTime.parse(json['createdAt'] as String),
        snapshots: [
          for (final snapshot in (json['snapshots'] as List<dynamic>? ?? const []))
            BoardSnapshot.fromJson(snapshot as Map<String, dynamic>),
        ],
      );

  final String id;
  final String title;
  final DateTime createdAt;
  final List<BoardSnapshot> snapshots;

  int get shotCount => snapshots.length;

  BoardSnapshot? get last => snapshots.isEmpty ? null : snapshots.last;

  BoardSession copyWith({String? title, List<BoardSnapshot>? snapshots}) => BoardSession(
        id: id,
        title: title ?? this.title,
        createdAt: createdAt,
        snapshots: snapshots ?? this.snapshots,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'snapshots': [for (final snapshot in snapshots) snapshot.toJson()],
      };
}
