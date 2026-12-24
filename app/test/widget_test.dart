import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

    // The home screen loads its bundled catalog asynchronously and contains
    // an indeterminate loading animation. Wait for the actual home-screen
    // content with a bounded number of frames instead of pumpAndSettle().
    const maxWaitFrames = 50;
    for (var frame = 0;
        frame < maxWaitFrames && find.text('اختر عالمك').evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('العبقري'), findsWidgets);
    expect(find.text('اختر عالمك'), findsOneWidget);
  });
}
