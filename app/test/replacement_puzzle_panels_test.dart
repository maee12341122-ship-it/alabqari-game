import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:alabqari/features/replacement_puzzle_panels.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('jigsaw submits automatically when the final piece is placed', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? submittedAnswer;
    int? submittedMoves;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 380,
              child: JigsawGamePanel(
                content: const {'answer': '4821'},
                initialTiles: const [1, 0, 3, 2],
                onComplete: (answer, moves) async {
                  submittedAnswer = answer;
                  submittedMoves = moves;
                },
              ),
            ),
          ),
        ),
      ),
    );

    final slots = find.byType(DragTarget<int>);
    expect(slots, findsNWidgets(4));

    // Two swaps put the four pieces into their correct positions.
    await tester.tap(slots.at(0));
    await tester.tap(slots.at(1));
    await tester.tap(slots.at(2));
    await tester.tap(slots.at(3));
    // Completion intentionally shows an indeterminate spinner while the
    // parent handles the result, so pumpAndSettle would never become idle.
    // Advance beyond Jigsaw's 160 ms completion delay instead.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(submittedAnswer, '4821');
    expect(submittedMoves, 2);
    expect(find.text('تأكيد الصورة'), findsNothing);
  });
}
