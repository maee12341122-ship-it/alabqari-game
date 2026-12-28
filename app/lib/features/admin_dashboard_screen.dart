import 'package:material_ui/material_ui.dart';

import 'admin_mobile_console.dart';

/// Kept as the navigation entry point used by HomeScreen. Administration is
/// now fully native Flutter UI and never launches an external web console.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const AdminMobileConsole();
}
