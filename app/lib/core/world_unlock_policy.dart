/// Enforces sequential world progression without deleting historical progress.
/// A world unlocks only after every stable level ID in the immediately
/// preceding world has a completed local/server progress record.
List<bool> calculateWorldUnlockStates(
  List<List<String>> worldLevelIds,
  Set<String> completedLevelIds,
) {
  final result = <bool>[];
  var previousWorldComplete = true;
  for (var index = 0; index < worldLevelIds.length; index++) {
    result.add(index == 0 || previousWorldComplete);
    final ids = worldLevelIds[index];
    previousWorldComplete = ids.isNotEmpty &&
        ids.every(completedLevelIds.contains);
  }
  return result;
}
