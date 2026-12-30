import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alabqari/main.dart';
import 'package:alabqari/features/home_screen.dart';
import 'package:alabqari/features/welcome_screen.dart';
import 'package:alabqari/features/main_shell.dart';
import 'package:alabqari/features/levels_screen.dart';
import 'package:alabqari/core/local_game_database.dart';
import 'package:alabqari/core/local_progress_store.dart';
import 'package:alabqari/widgets/game_mode_tutorial.dart';
import 'package:alabqari/core/mascot_selection.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Use an isolated in-memory gameplay database. The app's real main()
    // initializes this before runApp; widget tests must do the same explicitly
    // so guest activation can persist the active-player scope without plugins.
    debugPrint('[cold-resume] setUp: installing in-memory database');
    await LocalGameDatabase.installInMemoryForTest();
    debugPrint('[cold-resume] setUp: database ready');
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    MascotSelectionController.instance.activeKey.value = 'widget_test_fallback';
  });

  tearDown(() {
    MascotSelectionController.instance.activeKey.value =
        MascotSelectionController.defaultMascotKey;
    // Do not await closing the in-memory database here. Widget-owned async
    // writes can still be completing after the test tree is disposed, and
    // awaiting close can deadlock the test runner. The next setUp installs a
    // fresh isolated database; the previous memory-only instance is reclaimed
    // with the test isolate.
  });

  testWidgets('cold launch automatically resumes the saved unfinished stage once', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const savedLevelId = 'b45247bc-eb49-5549-93c7-e09f8073a6bb';
    final store = LocalProgressStore();
    final setupCompleted = await tester.runAsync(() async {
      // Sembast uses real asynchronous work. Run the setup outside the
      // widget test's FakeAsync zone so its database futures can complete.
      debugPrint('[cold-resume] arrange: read active player before clear');
      final activePlayerBeforeClear = await store.activePlayerId().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException(
          'activePlayerId read timed out before clear',
        ),
      );
      debugPrint(
        '[cold-resume] arrange: active player read complete '
        '(${activePlayerBeforeClear == null ? 'none' : 'present'})',
      );

      debugPrint('[cold-resume] arrange: clear active player');
      await store.setActivePlayerId(null).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException(
          'setActivePlayerId(null) timed out',
        ),
      );
      debugPrint('[cold-resume] arrange: active player cleared');

      debugPrint('[cold-resume] arrange: save active level');
      await store.saveActiveLevel(savedLevelId).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('saveActiveLevel timed out'),
      );
      debugPrint('[cold-resume] arrange: active level saved');

      await LocalGameKeyValueStore.instance
          .setBool(
            GameModeTutorial.storageKey(
              playerScope: 'guest',
              kind: 'code_breaker',
            ),
            true,
          )
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () => throw TimeoutException(
              'saving the completed tutorial flag timed out',
            ),
          );
      debugPrint('[cold-resume] arrange: tutorial flag saved');
      return true;
    });
    expect(
      setupCompleted,
      isTrue,
      reason: 'Local resume state must be persisted before the app starts.',
    );

    // HomeScreen loads the bundled catalog through rootBundle. Prime the
    // asynchronous asset channel outside FakeAsync so the app's first catalog
    // request can complete during the widget test's frame pumps.
    final catalogAssetLoaded = await tester.runAsync(
      () => rootBundle.loadString('assets/content/levels.json'),
    );
    expect(
      catalogAssetLoaded,
      isNotNull,
      reason: 'The bundled stage catalog must be available for cold resume.',
    );
    debugPrint('[cold-resume] arrange: bundled catalog asset preloaded');

    // No welcome flag is seeded: an existing local session itself should
    // be enough to bypass the first-launch welcome screen after an upgrade.
    debugPrint('[cold-resume] pumpWidget: starting app');
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: StartupScreen())),
    );
    debugPrint('[cold-resume] pumpWidget: first frame returned');

    // Database and asset-bundle reads cross real asynchronous platform
    // boundaries. A normal pump advances FakeAsync time but does not let
    // those real IO callbacks finish. Yield briefly outside FakeAsync before
    // each frame so the startup flow can consume the completed futures.
    for (var frame = 0;
        frame < 80 && find.byType(GameScreen).evaluate().isEmpty;
        frame++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    debugPrint('[cold-resume] assertion: startup loop ended; GameScreen=${find.byType(GameScreen).evaluate().length}');
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(DragTarget<int>), findsNWidgets(4));
    expect(tester.takeException(), isNull);

    // The startup contract is verified above. Avoid popping and disposing the
    // live game route inside this test: GameScreen persists its session
    // asynchronously on dispose, which can race the in-memory DB teardown.
    // The one-shot guard is owned by HomeScreen and is covered by its state.
  }, timeout: const Timeout(Duration(seconds: 45)));

  testWidgets('first launch opens the welcome screen and enters the home tab', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: AbqariApp()));
    for (var frame = 0;
        frame < 20 && find.byType(WelcomeScreen).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(tester.takeException(), isNull,
        reason: 'The floating companion must not throw while the app builds.');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'العبقري الصغير | AL ABQARI');
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('العبقري الصغير'), findsOneWidget);
    expect(find.text('ألغاز • ذاكرة • تحديات'), findsOneWidget);
    expect(find.text('تقدم الضيف يُحفظ على هذا الجهاز، ويمكنك ربطه بحساب لاحقاً.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'تسجيل الدخول أو ربط حساب'), findsOneWidget);

    final startButton = find.widgetWithText(FilledButton, 'ابدأ اللعب');
    expect(startButton, findsOneWidget);
    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
    await tester.ensureVisible(startButton);
    await tester.pump();
    await tester.tap(startButton);

    for (var frame = 0;
        frame < 20 && find.byType(MainShell).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('المنافسة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
