import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alabqari/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('application starts with Arabic brand and loads its home screen', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: AbqariApp()));

    // Wait for the catalog to load. Avoid pumpAndSettle because the app may
    // contain indeterminate progress animations.
    const maxWaitFrames = 50;
    for (var frame = 0;
        frame < maxWaitFrames && find.text('العبقري').evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'العبقري | AL ABQARI');

    // The brand is rendered in the first visible home-screen header as soon
    // as the catalog is ready. Do not assert a lower section title that may
    // depend on scroll position or sliver layout.
    expect(find.text('العبقري'), findsOneWidget);
    expect(find.text('AL ABQARI'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
