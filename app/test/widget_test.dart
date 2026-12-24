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

    // Wait for the bundled catalog to load. Do not use pumpAndSettle here:
    // the home screen intentionally contains an indeterminate progress spinner.
    const maxWaitFrames = 50;
    for (var frame = 0;
        frame < maxWaitFrames && find.text('اختر عالمك').evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Verify the application brand from MaterialApp metadata. The visible
    // header is inside a scrollable sliver and is not a stable app-title probe.
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'العبقري | AL ABQARI');
    expect(find.text('اختر عالمك'), findsOneWidget);
  });
}
