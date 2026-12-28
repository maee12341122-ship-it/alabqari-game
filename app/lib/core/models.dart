class GameLevel {
  const GameLevel({
    required this.id,
    required this.number,
    required this.title,
    required this.difficulty,
    required this.content,
    this.contentVersion = 1,
  });

  final String id;
  final int number;
  final String title;
  final String difficulty;
  final Map<String, dynamic> content;
  final int contentVersion;

  /// User-facing title. Legacy treasure-code content is now presented as a
  /// picture assembly puzzle without changing stable stage identifiers/data.
  String get displayTitle => content['kind'] == 'code_breaker'
      ? 'تركيب الصورة $number'
      : title;

  factory GameLevel.fromJson(Map<String, dynamic> json) => GameLevel(
        id: json['id'] as String,
        number: json['level_number'] as int,
        title: json['title_ar'] as String,
        difficulty: json['difficulty'] as String,
        content: Map<String, dynamic>.from(json['content'] as Map),
        contentVersion: (json['content_version'] as num?)?.toInt() ?? 1,
      );
}

class GameWorld {
  const GameWorld({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.modeKey,
    required this.levels,
    this.coverAssetPath,
  });

  final String id;
  final String slug;
  final String title;
  final String description;
  final String modeKey;
  final List<GameLevel> levels;
  final String? coverAssetPath;

  factory GameWorld.fromJson(Map<String, dynamic> json) => GameWorld(
        id: json['id'] as String,
        slug: json['slug'] as String,
        title: json['title_ar'] as String,
        description: json['description_ar'] as String,
        modeKey: json['mode_key'] as String,
        coverAssetPath: json['cover_asset_path'] as String?,
        levels: ((json['levels'] as List)
              .map((item) => GameLevel.fromJson(
                  Map<String, dynamic>.from(item as Map)))
              .toList()
            ..sort((a, b) {
              final byNumber = a.number.compareTo(b.number);
              return byNumber != 0 ? byNumber : a.id.compareTo(b.id);
            })),
      );
}

class GameCatalog {
  const GameCatalog(this.worlds);
  final List<GameWorld> worlds;

  factory GameCatalog.fromJson(Map<String, dynamic> json) => GameCatalog(
        (json['worlds'] as List)
            .map((item) => GameWorld.fromJson(
                Map<String, dynamic>.from(item as Map)))
            .toList(growable: false),
      );
}

class LevelProgress {
  const LevelProgress({
    required this.bestStars,
    required this.bestScore,
    required this.completed,
    this.contentVersion = 1,
    this.serverVerified = false,
  });

  final int bestStars;
  final int bestScore;
  final bool completed;
  final int contentVersion;
  final bool serverVerified;

  Map<String, dynamic> toJson() => {
        'best_stars': bestStars,
        'best_score': bestScore,
        'completed': completed,
        'content_version': contentVersion,
        'server_verified': serverVerified,
      };
}
