import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/local_progress_store.dart';
import '../core/models.dart';
import '../core/theme.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final _store = LocalProgressStore();
  late final Future<void> _loadFuture = _load();
  List<Map<String, dynamic>> _items = [];
  Set<String> _unlocked = {};
  bool _cloudVerified = false;
  int _completed = 0;

  Future<void> _load() async {
    final defsRaw = await rootBundle.loadString('assets/content/achievements.json');
    final definitions = (jsonDecode(defsRaw) as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(growable: false);
    final catalogRaw = await rootBundle.loadString('assets/content/levels.json');
    final catalog = GameCatalog.fromJson(jsonDecode(catalogRaw) as Map<String, dynamic>);
    final progress = await _store.allProgress();
    final current = <String, LevelProgress>{};
    for (final world in catalog.worlds) {
      for (final level in world.levels) {
        final entry = progress[level.id];
        if (entry != null && entry.contentVersion == level.contentVersion) current[level.id] = entry;
      }
    }
    _completed = current.values.where((entry) => entry.completed).length;
    _unlocked = _deriveLocalUnlocks(catalog, current, await _store.streakDays());

    if (AppConfig.supabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        final playerId = await _store.activePlayerId();
        if (client.auth.currentSession != null && playerId != null) {
          final achievementRows = await client
              .from('achievements')
              .select('id,code,title_ar,description_ar')
              .eq('status', 'published')
              .order('code');
          final unlockedRows = await client
              .from('player_achievements')
              .select('achievement_id')
              .eq('player_id', playerId);
          final ids = unlockedRows.map((row) => row['achievement_id'] as String).toSet();
          _items = achievementRows.map((row) {
            final item = Map<String, dynamic>.from(row);
            item['unlocked'] = ids.contains(item['id']);
            return item;
          }).toList(growable: false);
          _unlocked = _items.where((item) => item['unlocked'] == true)
              .map((item) => item['code'] as String).toSet();
          _cloudVerified = true;
        }
      } catch (_) {
        // Keep the local view available if the account or network is offline.
      }
    }
    if (_items.isEmpty) {
      _items = definitions.map((item) => {...item, 'unlocked': _unlocked.contains(item['code'])}).toList(growable: false);
    }
    if (mounted) setState(() {});
  }

  Set<String> _deriveLocalUnlocks(GameCatalog catalog, Map<String, LevelProgress> progress, int streak) {
    final completedCount = progress.values.where((entry) => entry.completed).length;
    final unlocked = <String>{};
    if (completedCount >= 1) unlocked.add('first_level');
    if (completedCount >= 5) unlocked.add('five_levels');
    if (completedCount >= 10) unlocked.add('ten_levels');
    if (completedCount >= 25) unlocked.add('twenty_five');
    if (completedCount >= 50) unlocked.add('fifty_levels');
    if (progress.values.any((entry) => entry.completed && entry.bestStars == 3)) unlocked.add('three_stars');
    if (streak >= 3) unlocked.add('streak_3');
    if (streak >= 7) unlocked.add('streak_7');
    for (final world in catalog.worlds) {
      final completedWorld = world.levels.every((level) => progress[level.id]?.completed == true);
      if (!completedWorld) continue;
      switch (world.slug) {
        case 'memory': unlocked.add('all_memory'); break;
        case 'math': unlocked.add('all_math'); break;
        case 'logic': unlocked.add('all_logic'); break;
        case 'words': unlocked.add('all_words'); break;
      }
    }
    final mathMatches = catalog.worlds.where((world) => world.slug == 'math').toList();
    final wordsMatches = catalog.worlds.where((world) => world.slug == 'words').toList();
    final memoryMatches = catalog.worlds.where((world) => world.slug == 'memory').toList();
    final mathWorld = mathMatches.isEmpty ? null : mathMatches.first;
    final wordsWorld = wordsMatches.isEmpty ? null : wordsMatches.first;
    final memoryWorld = memoryMatches.isEmpty ? null : memoryMatches.first;
    if (mathWorld != null && mathWorld.levels.where((level) => progress[level.id]?.completed == true).length >= 10) unlocked.add('math_master');
    if (wordsWorld != null && wordsWorld.levels.where((level) => progress[level.id]?.completed == true).length >= 10) unlocked.add('word_builder');
    if (memoryWorld != null && memoryWorld.levels.any((level) => progress[level.id]?.completed == true && progress[level.id]?.bestStars == 3)) unlocked.add('perfect_memory');
    return unlocked;
  }

  IconData _iconFor(String code) => switch (code) {
        'first_level' => Icons.flag_rounded,
        'five_levels' || 'ten_levels' || 'twenty_five' || 'fifty_levels' => Icons.military_tech_rounded,
        'all_memory' || 'perfect_memory' => Icons.psychology_rounded,
        'all_math' || 'math_master' => Icons.calculate_rounded,
        'all_logic' => Icons.lightbulb_rounded,
        'all_words' || 'word_builder' => Icons.text_fields_rounded,
        'three_stars' => Icons.star_rounded,
        'streak_3' || 'streak_7' => Icons.local_fire_department_rounded,
        _ => Icons.emoji_events_rounded,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('إنجازاتي')),
        body: FutureBuilder<void>(
          future: _loadFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return const Center(child: Text('تعذر تحميل الإنجازات.'));
            final unlockedCount = _items.where((item) => item['unlocked'] == true).length;
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AbqariColors.navy, AbqariColors.purple]),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(children: [
                    const Icon(Icons.emoji_events_rounded, color: AbqariColors.gold, size: 38),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('رحلة الإنجازات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                      Text('$unlockedCount من ${_items.length} إنجاز · $_completed مرحلة مكتملة', style: const TextStyle(color: Colors.white70)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 10),
                Text(_cloudVerified ? 'الإنجازات المعروضة متحققة من حسابك السحابي.' : 'عرض محلي على هذا الجهاز؛ تُعتمد إنجازات الحساب بعد المزامنة مع الخادم.', style: const TextStyle(color: AbqariColors.muted, fontSize: 12)),
                const SizedBox(height: 12),
                ..._items.map((item) {
                  final unlocked = item['unlocked'] == true;
                  final code = item['code'] as String;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: unlocked ? const Color(0xFFFFF1D4) : const Color(0xFFE9ECF3),
                        child: Icon(_iconFor(code), color: unlocked ? const Color(0xFFC58A16) : AbqariColors.muted),
                      ),
                      title: Text(item['title_ar'] as String, style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                      subtitle: Text(item['description_ar'] as String? ?? '', style: const TextStyle(color: AbqariColors.muted)),
                      trailing: Icon(unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded, color: unlocked ? AbqariColors.green : AbqariColors.muted),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      );
}
