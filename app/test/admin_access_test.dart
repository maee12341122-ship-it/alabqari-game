import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/admin_access.dart';

void main() {
  test('active admin roles are recognized without trusting email or metadata', () {
    for (final role in ['owner', 'admin', 'content_editor', 'support', 'analyst']) {
      expect(isAuthorizedAdminRecord({'role': role, 'is_active': true}), isTrue);
    }
  });

  test('inactive, missing, and unknown roles are rejected', () {
    expect(isAuthorizedAdminRecord(null), isFalse);
    expect(isAuthorizedAdminRecord({'role': 'owner', 'is_active': false}), isFalse);
    expect(isAuthorizedAdminRecord({'role': 'player', 'is_active': true}), isFalse);
    expect(isAuthorizedAdminRecord({'role': 'owner'}), isFalse);
  });
}
