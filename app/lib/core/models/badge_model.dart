/// A badge definition plus its unlock rule. Rules are evaluated in
/// `GamificationService` so the UI never decides anything.
enum BadgeRule {
  firstScan,
  tenScans,
  tenShadows,
  tenDoodles,
  fiveBoards,
  highScore,
  streakWeek,
}

class BadgeModel {
  const BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.rule,
    required this.target,
    this.unlockedAt,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) => BadgeModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        rule: BadgeRule.values.firstWhere(
          (r) => r.name == json['rule'],
          orElse: () => BadgeRule.firstScan,
        ),
        target: (json['target'] as num?)?.toInt() ?? 1,
        unlockedAt:
            json['unlockedAt'] == null ? null : DateTime.tryParse(json['unlockedAt'] as String),
      );

  final String id;
  final String name;
  final String description;
  final BadgeRule rule;
  final int target;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;

  BadgeModel copyWith({DateTime? unlockedAt}) => BadgeModel(
        id: id,
        name: name,
        description: description,
        rule: rule,
        target: target,
        unlockedAt: unlockedAt ?? this.unlockedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'rule': rule.name,
        'target': target,
        'unlockedAt': unlockedAt?.toIso8601String(),
      };

  /// The catalogue, in display order. Unlock dates live in storage.
  static const List<BadgeModel> catalogue = [
    BadgeModel(
      id: 'steady_hands',
      name: 'Steady Hands',
      description: 'Ten scans without retaking',
      rule: BadgeRule.tenScans,
      target: 10,
    ),
    BadgeModel(
      id: 'shadow_slayer',
      name: 'Shadow Slayer',
      description: 'Ten shadows wiped away',
      rule: BadgeRule.tenShadows,
      target: 10,
    ),
    BadgeModel(
      id: 'doodle_master',
      name: 'Doodle Master',
      description: 'Turn ten doodles into stickers',
      rule: BadgeRule.tenDoodles,
      target: 10,
    ),
    BadgeModel(
      id: 'glare_dodger',
      name: 'Glare Dodger',
      description: 'Five scans scoring 90 or more',
      rule: BadgeRule.highScore,
      target: 5,
    ),
    BadgeModel(
      id: 'board_boss',
      name: 'Board Boss',
      description: 'Track five whiteboard sessions',
      rule: BadgeRule.fiveBoards,
      target: 5,
    ),
    BadgeModel(
      id: 'page_turner',
      name: 'Page Turner',
      description: 'Scan seven days in a row',
      rule: BadgeRule.streakWeek,
      target: 7,
    ),
  ];
}
