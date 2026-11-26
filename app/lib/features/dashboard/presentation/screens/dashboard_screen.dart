import 'package:material_ui/material_ui.dart';

import '../../../analytics/presentation/screens/analytics_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => const InsightsScreen(dashboard: true);
}
