import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alabqari/main.dart';
import 'package:alabqari/features/home_screen.dart';
import 'package:alabqari/features/welcome_screen.dart';
import 'package:alabqari/features/main_shell.dart';
import 'package:alabqari/core/mascot_selection.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // This test covers first-launch navigation, not the native 3D WebView.
    // Use an unmapped test avatar so the companion renders its safe fallback
    // and the test does not require a platform WebView implementation.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    MascotSelectionController.instance.activeKey.value = 'widget_test_fallback';
  });

  tearDown(() {
    MascotSelectionController.instance.activeKey.value =
        MascotSelectionController.defaultMascotKey;
  });

  testWidgets('first launch shows Supabase sign-in and opens the home tab as guest', (tester) async {
    // The welcome screen is intentionally scrollable. Give this navigation
    // test a tall, deterministic viewport so the guest action is in the hit
    // test bounds on every CI runner instead of relying on device defaults.
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: AbqariApp()));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'العبقري | AL ABQARI');
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('أهلاً بك في مغامرة العبقري!'), findsOneWidget);
    expect(find.text('سجّل دخولك لحفظ تقدمك ومتابعته على أجهزتك.'), findsOneWidget);

    // Supabase is intentionally not initialized by this widget-only test.
    // Verify the offline guest entry remains available and routes to Home.
    final guestButton = find.widgetWithText(
      OutlinedButton,
      'العب كضيف دون إنشاء حساب',
    );
    expect(guestButton, findsOneWidget);
    expect(tester.widget<OutlinedButton>(guestButton).onPressed, isNotNull);
    await tester.ensureVisible(guestButton);
    await tester.pump();
    await tester.tap(guestButton);

    // Do not use pumpAndSettle here: HomeScreen can contain an indeterminate
    // progress indicator. Pump bounded frames until the replacement route is
    // installed, so the test checks navigation rather than animation idleness.
    for (var frame = 0;
        frame < 10 && find.byType(MainShell).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('المنافسة'), findsOneWidget);
  });
}
