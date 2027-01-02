import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/uqi_hint_action.dart';

void main() {
  group('UqiHintAction', () {
    test('eliminates only valid wrong-choice positions', () {
      final effect = UqiHintAction.decode(
        payload: const <String, dynamic>{
          'action': 'eliminate_options',
          'optionOrders': <int>[2, 4],
        },
        interactionMode: 'multiple_choice',
        availableOptionOrders: <int>{1, 2, 3, 4},
        availableItemIds: <String>{},
        availableLeftIds: <String>{},
        availableRightIds: <String>{},
      );

      expect(effect, isNotNull);
      expect(effect!.eliminatedOptionOrders, <int>{2, 4});
      expect(effect.isEmpty, isFalse);
    });

    test('rejects eliminating every option or an unknown option', () {
      UqiHintEffect? decode(List<int> orders) => UqiHintAction.decode(
            payload: <String, dynamic>{
              'action': 'eliminate_options',
              'optionOrders': orders,
            },
            interactionMode: 'multiple_choice',
            availableOptionOrders: <int>{1, 2, 3, 4},
            availableItemIds: <String>{},
            availableLeftIds: <String>{},
            availableRightIds: <String>{},
          );

      expect(decode(<int>[1, 2, 3, 4]), isNull);
      expect(decode(<int>[5]), isNull);
      expect(decode(<int>[]), isNull);
    });

    test('highlights only item IDs supplied by the public question payload', () {
      final effect = UqiHintAction.decode(
        payload: const <String, dynamic>{
          'action': 'highlight_items',
          'itemIds': <String>['five', 'twelve'],
        },
        interactionMode: 'sequence',
        availableOptionOrders: <int>{},
        availableItemIds: <String>{'five', 'seven', 'twelve'},
        availableLeftIds: <String>{},
        availableRightIds: <String>{},
      );

      expect(effect, isNotNull);
      expect(effect!.highlightedItemIds, <String>{'five', 'twelve'});
    });

    test('rejects an unknown item ID and a mode mismatch', () {
      UqiHintEffect? decode({
        required String mode,
        required List<String> itemIds,
      }) =>
          UqiHintAction.decode(
            payload: <String, dynamic>{
              'action': 'highlight_items',
              'itemIds': itemIds,
            },
            interactionMode: mode,
            availableOptionOrders: <int>{},
            availableItemIds: <String>{'five', 'seven'},
            availableLeftIds: <String>{},
            availableRightIds: <String>{},
          );

      expect(decode(mode: 'sequence', itemIds: <String>['not-present']), isNull);
      expect(decode(mode: 'multiple_choice', itemIds: <String>['five']), isNull);
    });

    test('restricts matching candidates only to known right-side IDs', () {
      final effect = UqiHintAction.decode(
        payload: const <String, dynamic>{
          'action': 'restrict_matching_candidates',
          'leftId': 'three',
          'allowedRightIds': <String>['nine', 'sixteen'],
        },
        interactionMode: 'matching',
        availableOptionOrders: <int>{},
        availableItemIds: <String>{},
        availableLeftIds: <String>{'two', 'three', 'four'},
        availableRightIds: <String>{'four', 'nine', 'sixteen'},
      );

      expect(effect, isNotNull);
      expect(
        effect!.restrictedMatchingCandidates['three'],
        <String>{'nine', 'sixteen'},
      );
    });

    test('rejects answer-like and unrecognized hint actions', () {
      final payloads = <Map<String, dynamic>>[
        const <String, dynamic>{'action': 'reveal_answer', 'answer': 'five'},
        const <String, dynamic>{'action': 'show_correct_option', 'optionOrder': 3},
        const <String, dynamic>{'action': 'unknown'},
      ];

      for (final payload in payloads) {
        expect(
          UqiHintAction.decode(
            payload: payload,
            interactionMode: 'multiple_choice',
            availableOptionOrders: <int>{1, 2, 3, 4},
            availableItemIds: <String>{},
            availableLeftIds: <String>{},
            availableRightIds: <String>{},
          ),
          isNull,
        );
      }
    });
  });
}
