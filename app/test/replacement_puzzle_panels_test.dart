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

  testWidgets('RTL host keeps jigsaw slots aligned with the image piece indices', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: 380,
              child: JigsawGamePanel(
                content: const {'answer': 'rtl-test'},
                onComplete: (_, _) async {},
              ),
            ),
          ),
        ),
      ),
    ));

    final slots = find.byType(DragTarget<int>);
    expect(slots, findsNWidgets(4));
    final topLeft = tester.getTopLeft(slots.at(0));
    final topRight = tester.getTopLeft(slots.at(1));
    final bottomLeft = tester.getTopLeft(slots.at(2));
    final bottomRight = tester.getTopLeft(slots.at(3));
    expect(topLeft.dx, lessThan(topRight.dx));
    expect(bottomLeft.dx, lessThan(bottomRight.dx));
    expect(topLeft.dy, lessThan(bottomLeft.dy));

    Future<void> swap(int first, int second) async {
      await tester.tap(slots.at(first));
      await tester.tap(slots.at(second));
      await tester.pump();
    }

    // Solve the default [2, 0, 3, 1] permutation using visual slot order.
    await swap(0, 1);
    await swap(1, 3);
    await swap(2, 3);
    expect(find.text('القطع الصحيحة: 4 من 4'), findsOneWidget);
    expect(find.text('تأكيد الصورة والمتابعة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('default jigsaw board starts visibly mixed and requires confirmation', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var completed = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 380, child: JigsawGamePanel(
        content: const {'answer': 'local'},
        onComplete: (_, _) async { completed = true; },
      )))),
    ));
    expect(find.text('القطع الصحيحة: 0 من 4'), findsOneWidget);
    final slots = find.byType(DragTarget<int>);
    Future<void> swap(int first, int second) async {
      await tester.tap(slots.at(first));
      await tester.tap(slots.at(second));
      await tester.pump();
    }
    await swap(0, 1);
    await swap(1, 3);
    await swap(2, 3);
    await tester.pump(const Duration(milliseconds: 200));
    expect(completed, isFalse);
    expect(find.text('تأكيد الصورة والمتابعة'), findsOneWidget);
    await tester.tap(find.text('تأكيد الصورة والمتابعة'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(completed, isTrue);
  });

  testWidgets('jigsaw submits only after the player confirms the completed image', (tester) async {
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
    await tester.pump();
    expect(submittedAnswer, isNull);
    expect(submittedMoves, isNull);
    expect(find.text('تأكيد الصورة والمتابعة'), findsOneWidget);

    await tester.tap(find.text('تأكيد الصورة والمتابعة'));
    // Completion intentionally shows an indeterminate spinner while the
    // parent handles the result, so pumpAndSettle would never become idle.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(submittedAnswer, '4821');
    expect(submittedMoves, 2);
  });
  testWidgets('the single jigsaw hint places one piece and is not repeated after resume', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic> savedBoard = <String, dynamic>{};
    Widget panel({required int hintStage, required List<int> tiles, required bool hintApplied}) =>
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 380,
              child: JigsawGamePanel(
                content: const {'answer': 'local'},
                initialTiles: tiles,
                hintStage: hintStage,
                initialHintApplied: hintApplied,
                onBoardChanged: (state) => savedBoard = state,
                onComplete: (_, _) async {},
              ),
            ),
          ),
        );

    await tester.pumpWidget(panel(hintStage: 0, tiles: const [], hintApplied: false));
    expect(find.text('القطع الصحيحة: 0 من 4'), findsOneWidget);

    await tester.pumpWidget(panel(
      hintStage: 1,
      tiles: const [2, 0, 3, 1],
      hintApplied: false,
    ));
    await tester.pump();
    expect(find.text('القطع الصحيحة: 1 من 4'), findsOneWidget);
    expect(savedBoard['hint_applied'], isTrue);

    await tester.pumpWidget(panel(
      hintStage: 1,
      tiles: List<int>.from(savedBoard['tiles'] as List),
      hintApplied: savedBoard['hint_applied'] == true,
    ));
    await tester.pump();
    expect(find.text('القطع الصحيحة: 1 من 4'), findsOneWidget);
  });
}
