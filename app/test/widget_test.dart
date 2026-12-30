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
    await LocalGameDatabase.installInMemoryForTest();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    MascotSelectionController.instance.activeKey.value = 'widget_test_fallback';
  });

  tearDown(() async {
    MascotSelectionController.instance.activeKey.value =
        MascotSelectionController.defaultMascotKey;
    await LocalGameDatabase.instance.then((database) => database.close());
  });

  testWidgets('cold launch automatically resumes the saved unfinished stage once', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const savedLevelId = 'b45247bc-eb49-5549-93c7-e09f8073a6bb';
    final store = LocalProgressStore();
    await store.setActivePlayerId(null);
    await store.saveActiveLevel(savedLevelId);
    await LocalGameKeyValueStore.instance.setBool(
      GameModeTutorial.storageKey(playerScope: 'guest', kind: 'code_breaker'),
      true,
    );

    // No welcome flag is seeded: an existing local session itself should
    // be enough to bypass the first-launch welcome screen after an upgrade.
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: StartupScreen())),
    );
    for (var frame = 0;
        frame < 80 && find.byType(GameScreen).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(DragTarget<int>), findsNWidgets(4));
    expect(tester.takeException(), isNull);

    // Returning to Home must not immediately reopen the same unfinished stage.
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back_rounded).first);
    for (var frame = 0;
        frame < 20 && find.byType(GameScreen).evaluate().isNotEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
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
