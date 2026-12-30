import 'dart:async';
import 'dart:convert';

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
import 'package:alabqari/core/models.dart';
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
    final gameSessionReady = Completer<void>();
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
    // Resolve startup and the HomeScreen's initial local snapshot outside
    // FakeAsync. The same production refresh/navigation path consumes this
    // snapshot; this prevents a widget-test zone from owning Sembast I/O.
    final preparedSnapshot = await tester.runAsync<HomeStartupSnapshot>(
      () async {
        final rawCatalog =
            await rootBundle.loadString('assets/content/levels.json');
        final catalog = GameCatalog.fromJson(
          jsonDecode(rawCatalog) as Map<String, dynamic>,
        );
        final activeLevelId = await store.activeLevelId();
        expect(activeLevelId, savedLevelId);

        return HomeStartupSnapshot(
          catalog: catalog,
          wallet: await store.wallet(),
          progress: await store.allProgress(),
          streakDays: await store.streakDays(),
          displayName: await store.displayName(),
          activeLevelId: activeLevelId,
          gameSession: await store.gameSessionFor(levelId: savedLevelId),
          onGameSessionReady: () {
            if (!gameSessionReady.isCompleted) {
              gameSessionReady.complete();
            }
          },
        );
      },
    );
    expect(preparedSnapshot, isNotNull);
    final resolvedSnapshot = preparedSnapshot!;

    final startupEntryState = await tester.runAsync<bool>(
      StartupScreen.resolveEntryState,
    );
    expect(
      startupEntryState,
      isTrue,
      reason: 'A saved unfinished stage must identify this as a returning player.',
    );

    debugPrint('[cold-resume] arrange: startup snapshot resolved');
    debugPrint('[cold-resume] pumpWidget: starting app');
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: StartupScreen(
            entryStateFuture: Future<bool>.value(startupEntryState == true),
            initialHomeSnapshot: resolvedSnapshot,
          ),
        ),
      ),
    );
    debugPrint('[cold-resume] pumpWidget: first frame returned');

    // Startup's resume navigation is posted after HomeScreen's state update.
    // Pump frames to deliver that callback; no sleeps or clock-based retries.
    for (var frame = 0;
        frame < 20 && find.byType(GameScreen).evaluate().isEmpty;
        frame++) {
      await tester.pump();
    }

    // Confirm that startup actually opened the game before waiting for its
    // restoration signal, so a missing route fails clearly instead of hanging.
    expect(
      find.byType(GameScreen),
      findsOneWidget,
      reason: 'The saved stage must be opened before its session can restore.',
    );

    // GameScreen starts its restore operation from initState, inside the
    // widget test's FakeAsync zone. Awaiting that zone-owned Future with
    // tester.runAsync suspends frame progression and can deadlock Sembast I/O.
    // Pump frames to let the real widget lifecycle and database callbacks run.
    // This is bounded so a genuine restore regression fails promptly.
    for (var frame = 0;
        frame < 30 && !gameSessionReady.isCompleted;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      gameSessionReady.isCompleted,
      isTrue,
      reason: 'The game must finish restoring its local session after frame progression.',
    );
    await tester.pump();

    debugPrint('[cold-resume] assertion: startup loop ended; GameScreen=${find.byType(GameScreen).evaluate().length}');
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(DragTarget<int>), findsNWidgets(4));
    expect(tester.takeException(), isNull);

    // Dispose the route explicitly, then advance FakeAsync so Sembast's
    // cooperative 100-microsecond timers and widget-owned local reads/writes
    // can finish before the test binding checks for pending timers.
    await tester.pumpWidget(const SizedBox.shrink());
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 1));
    }

    // The one-shot guard is owned by HomeScreen and is covered by its state.
  }, timeout: const Timeout(Duration(seconds: 45)));

  testWidgets('first launch opens the welcome screen and enters the home tab', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Resolve the empty local state outside FakeAsync so this first-launch
    // test covers the welcome UI rather than waiting on Sembast I/O in a
    // simulated frame zone.
    final startupEntryState = await tester.runAsync<bool>(
      StartupScreen.resolveEntryState,
    );
    expect(startupEntryState, isFalse);

    var welcomeEntryPersisted = false;
    await tester.pumpWidget(
      ProviderScope(
        child: AbqariApp(
          startupEntryFuture: Future<bool>.value(startupEntryState == true),
          persistWelcomeEntryState: () async {
            welcomeEntryPersisted = true;
          },
        ),
      ),
    );
    await tester.pump();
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
    expect(welcomeEntryPersisted, isTrue);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('المنافسة'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // HomeScreen's optional published-catalog cache read has a two-second
    // timeout. Dispose the app and advance the fake clock past that timeout
    // so its timer and any Sembast cooperative reads are drained before the
    // widget-test binding checks for pending timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pump();
  }, timeout: const Timeout(Duration(seconds: 45)));
}
