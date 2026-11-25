import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/section_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionScreen(
    icon: Icons.home_outlined,
    title: 'Pénzügyi áttekintés',
    description: 'Itt jelennek majd meg a pénzügyi összesítések.',
  );
}
