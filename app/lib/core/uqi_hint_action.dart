/// Converts server-authored, answer-safe UQI hint payloads into visible game actions.
class UqiHintEffect {
  const UqiHintEffect({
    this.eliminatedOptionOrders = const <int>{},
    this.highlightedItemIds = const <String>{},
    this.restrictedMatchingCandidates = const <String, Set<String>>{},
  });

  final Set<int> eliminatedOptionOrders;
  final Set<String> highlightedItemIds;
  final Map<String, Set<String>> restrictedMatchingCandidates;

  bool get isEmpty =>
      eliminatedOptionOrders.isEmpty &&
      highlightedItemIds.isEmpty &&
      restrictedMatchingCandidates.isEmpty;
}

class UqiHintAction {
  const UqiHintAction._();

  /// Only accepts a small allow-list of presentation actions. The payload may
  /// never supply an answer, a correct option, or a completion result.
  static UqiHintEffect? decode({
    required Map<String, dynamic> payload,
    required String interactionMode,
    required Set<int> availableOptionOrders,
    required Set<String> availableItemIds,
    required Set<String> availableLeftIds,
    required Set<String> availableRightIds,
  }) {
    final action = payload['action']?.toString();
    switch (action) {
      case 'eliminate_options':
        if (interactionMode != 'multiple_choice') return null;
        final raw = payload['optionOrders'];
        if (raw is! List) return null;
        final orders = raw.whereType<num>().map((value) => value.toInt()).toSet();
        if (orders.isEmpty ||
            !availableOptionOrders.containsAll(orders) ||
            orders.length >= availableOptionOrders.length) {
          return null;
        }
        return UqiHintEffect(eliminatedOptionOrders: orders);

      case 'highlight_items':
        if (interactionMode != 'sequence' &&
            interactionMode != 'word_order' &&
            interactionMode != 'matching') {
          return null;
        }
        final raw = payload['itemIds'];
        if (raw is! List) return null;
        final ids = raw.map((value) => value.toString()).toSet();
        if (ids.isEmpty || !availableItemIds.containsAll(ids)) return null;
        return UqiHintEffect(highlightedItemIds: ids);

      case 'restrict_matching_candidates':
        if (interactionMode != 'matching') return null;
        final leftId = payload['leftId']?.toString();
        final raw = payload['allowedRightIds'];
        if (leftId == null ||
            !availableLeftIds.contains(leftId) ||
            raw is! List) {
          return null;
        }
        final candidates = raw.map((value) => value.toString()).toSet();
        if (candidates.isEmpty ||
            !availableRightIds.containsAll(candidates)) {
          return null;
        }
        return UqiHintEffect(
          restrictedMatchingCandidates: <String, Set<String>>{
            leftId: candidates,
          },
        );

      default:
        return null;
    }
  }
}
