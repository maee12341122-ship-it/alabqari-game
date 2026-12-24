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

    // The home screen loads its bundled catalog asynchronously. Wait for the
    // loading indicator to finish instead of relying on a fixed number of pumps.
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      timeout: const Duration(seconds: 10),
    );

    expect(find.text('العبقري'), findsWidgets);
    expect(find.text('اختر عالمك'), findsOneWidget);
  });
}
