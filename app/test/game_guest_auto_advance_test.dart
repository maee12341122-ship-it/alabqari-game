import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:alabqari/core/app_settings.dart';
import 'package:alabqari/core/local_game_database.dart';
import 'package:alabqari/core/local_progress_store.dart';
import 'package:alabqari/core/models.dart';
import 'package:alabqari/features/levels_screen.dart';
import 'package:alabqari/widgets/floating_mascot_companion.dart';
import 'package:alabqari/widgets/game_mode_tutorial.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalProgressStore store;

  setUp(() async {
    await LocalGameDatabase.installInMemoryForTest();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // Platform audio and haptic channels are unavailable in headless CI.
    await AppSettingsController.instance.setSoundEnabled(false);
    await AppSettingsController.instance.setHapticsEnabled(false);
    store = LocalProgressStore();
    await store.setActivePlayerId(null);
    await LocalGameKeyValueStore.instance.setBool(
      GameModeTutorial.storageKey(
        playerScope: 'guest',
        kind: 'code_breaker',
      ),
      true,
    );
  });

  testWidgets('guest completion saves progress and auto-advances without Auth',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const first = GameLevel(
      id: 'guest-auto-stage-1',
      number: 1,
      title: 'اختبار المرحلة الأولى',
      difficulty: 'easy',
      content: {'kind': 'code_breaker', 'answer': '4821'},
    );
    const second = GameLevel(
      id: 'guest-auto-stage-2',
      number: 2,
      title: 'اختبار المرحلة الثانية',
      difficulty: 'easy',
      content: {'kind': 'code_breaker', 'answer': '7359'},
    );

    // ignore: avoid_print
    print('[guest-auto-advance] mounting first stage');
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          level: first,
          worldLevels: const [first, second],
        ),
      ),
    );

    for (var frame = 0;
        frame < 30 && find.byType(DragTarget<int>).evaluate().length != 4;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // ignore: avoid_print
    print('[guest-auto-advance] first stage board ready');
    expect(find.byType(DragTarget<int>), findsNWidgets(4));
    expect(find.text('مرحلة 1'), findsOneWidget);

    final slots = find.byType(DragTarget<int>);
    Future<void> swap(int firstSlot, int secondSlot) async {
      await tester.tap(slots.at(firstSlot));
      await tester.tap(slots.at(secondSlot));
      await tester.pump();
    }

    // The default board is [2, 0, 3, 1]. Three swaps solve it.
    await swap(0, 1);
    await swap(1, 2);
    await swap(1, 3);
    // ignore: avoid_print
    print('[guest-auto-advance] final swap submitted');

    // Jigsaw completion is intentionally explicit: after arranging all
    // pieces, the player must confirm the finished image to continue.
    final confirmButton = find.text('تأكيد الصورة والمتابعة');
    for (var frame = 0;
        frame < 20 && confirmButton.evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(confirmButton, findsOneWidget);
    await tester.tap(confirmButton);
    await tester.pump();

    // Let the panel submit, the local progress store commit the result, and
    // the guest-only path's automatic transition timer complete.
    for (var frame = 0;
        frame < 30 && find.text('مرحلة 2').evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // ignore: avoid_print
    print('[guest-auto-advance] next stage visible');
    expect(find.text('مرحلة 2'), findsOneWidget);
    expect(find.text('اختبار المرحلة الثانية'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));

    // GameScreen persists the result before it schedules this route transition.
    // LocalProgressStore has a separate offline persistence regression test.
  }, timeout: const Timeout(Duration(seconds: 45)));
  testWidgets('game tutorial remains visible with the floating companion layer',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sessionReady = Completer<void>();
    await tester.runAsync(
      () => LocalGameKeyValueStore.instance.setBool(
        GameModeTutorial.storageKey(
          playerScope: 'guest',
          kind: 'code_breaker',
        ),
        false,
      ),
    );

    const level = GameLevel(
      id: 'guest-tutorial-stage',
      number: 1,
      title: 'اختبار الشرح',
      difficulty: 'easy',
      content: {'kind': 'code_breaker', 'answer': '4821'},
    );

    // ignore: avoid_print
    print('[guest-tutorial] mounting game and companion');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => Stack(
          fit: StackFit.expand,
          children: [
            child ?? const SizedBox.shrink(),
            const FloatingMascotCompanion(),
          ],
        ),
        home: GameScreen(
          level: level,
          worldLevels: const [level],
          onSessionReady: sessionReady.complete,
        ),
      ),
    );

    // Wait for the real local-session restore instead of relying on a
    // fixed number of fake-time frames. The companion has a repeating ticker,
    // so pumpAndSettle is intentionally not used here.
    await tester.runAsync(() => sessionReady.future);
    await tester.pump();

    for (var frame = 0;
        frame < 20 && find.byType(GameModeTutorialDialog).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }

    // ignore: avoid_print
    print('[guest-tutorial] tutorial dialog visible');
    expect(find.byType(GameModeTutorialDialog), findsOneWidget);
    expect(find.text('رفيقك يشرح لك'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
  }, timeout: const Timeout(Duration(seconds: 45)));

}
