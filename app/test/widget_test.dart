import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alabqari/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('application starts with Arabic brand and loads its home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AbqariApp()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('العبقري'), findsWidgets);
    expect(find.text('اختر عالمك'), findsOneWidget);
  });
}
