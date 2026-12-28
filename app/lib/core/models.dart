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

  Map<String, dynamic> toJson() => {
        'id': id,
        'level_number': number,
        'title_ar': title,
        'difficulty': difficulty,
        'content': content,
        'content_version': contentVersion,
      };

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
  GameWorld({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.modeKey,
    required List<GameLevel> levels,
  }) : levels = List<GameLevel>.of(levels)
          ..sort((a, b) {
            final byNumber = a.number.compareTo(b.number);
            return byNumber != 0 ? byNumber : a.id.compareTo(b.id);
          });

  final String id;
  final String slug;
  final String title;
  final String description;
  final String modeKey;
  final List<GameLevel> levels;

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'title_ar': title,
        'description_ar': description,
        'mode_key': modeKey,
        'levels': levels.map((level) => level.toJson()).toList(growable: false),
      };

  factory GameWorld.fromJson(Map<String, dynamic> json) => GameWorld(
        id: json['id'] as String,
        slug: json['slug'] as String,
        title: json['title_ar'] as String,
        description: json['description_ar'] as String,
        modeKey: json['mode_key'] as String,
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

  Map<String, dynamic> toJson() => {
        'worlds': worlds.map((world) => world.toJson()).toList(growable: false),
      };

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
