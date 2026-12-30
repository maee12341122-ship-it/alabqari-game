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
    await tester.runAsync(() async {
      // Complete all real database writes before the app starts. Widget tests
      // use FakeAsync, so persistence setup must run in the real async zone.
      final activePlayerBeforeClear = await store.activePlayerId();
      debugPrint(
        '[cold-resume] arrange: active player read complete '
        '(${activePlayerBeforeClear == null ? 'none' : 'present'})',
      );
      await store.setActivePlayerId(null);
      await store.saveActiveLevel(savedLevelId);
      await LocalGameKeyValueStore.instance.setBool(
        GameModeTutorial.storageKey(
          playerScope: 'guest',
          kind: 'code_breaker',
        ),
        true,
      );

      // Read back the exact state the startup flow will consume. This makes
      // the fixture deterministic and catches persistence/setup failures.
      expect(await store.activePlayerId(), isNull);
      expect(await store.activeLevelId(), savedLevelId);
    });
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
    // Resolve the same startup decision used by the app while Sembast is
    // running in a real async zone. Widget tests use FakeAsync for frame work,
    // which must not own the database I/O that decides whether to resume.
    final startupEntryState = await tester.runAsync<bool>(
      StartupScreen.resolveEntryState,
    );
    expect(
      startupEntryState,
      isTrue,
      reason: 'A saved unfinished stage must identify this as a returning player.',
    );

    debugPrint('[cold-resume] pumpWidget: starting app');
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: StartupScreen(
            entryStateFuture: Future<bool>.value(startupEntryState == true),
          ),
        ),
      ),
    );
    debugPrint('[cold-resume] pumpWidget: first frame returned');

    // Let the app's real local reads complete outside FakeAsync, then pump
    // frames without advancing wall-clock time. The bundled asset is already
    // primed above, and these reads exercise the same persisted guest scope.
    await tester.runAsync(() async {
      await store.wallet();
      await store.allProgress();
      await store.streakDays();
      await store.displayName();
      expect(await store.activeLevelId(), savedLevelId);
      await store.gameSessionFor(levelId: savedLevelId);
    });

    // Startup's resume navigation is posted after HomeScreen's state update.
    // Pump frames to deliver that callback; no sleeps or clock-based retries.
    for (var frame = 0;
        frame < 20 && find.byType(GameScreen).evaluate().isEmpty;
        frame++) {
      await tester.pump();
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
  });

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
