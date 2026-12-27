import 'package:flutter/foundation.dart';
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
    // Flutter widget tests default to an Android-like target on some runners.
    // Force a desktop target so model_viewer_plus uses its poster fallback
    // instead of trying to create a native WebView without a platform plugin.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // Keep this navigation test independent from the native WebView used by
    // the real 3D mascot viewer. Legacy bird profiles intentionally use the
    // bundled 2D fallback, so the test exercises app navigation only.
    MascotSelectionController.instance.activeKey.value = 'bird_avatar';
  });

  tearDown(() {
    MascotSelectionController.instance.activeKey.value =
        MascotSelectionController.defaultMascotKey;
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('first launch shows the letter-tile welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AbqariApp()));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'العبقري | AL ABQARI');
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('ابدأ اللعب'), findsOneWidget);

    final startButton = find.byType(FilledButton);
    expect(startButton, findsOneWidget);
    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);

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
