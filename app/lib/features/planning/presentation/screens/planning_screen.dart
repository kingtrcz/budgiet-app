import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/section_screen.dart';

class PlanningScreen extends StatelessWidget {
  const PlanningScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionScreen(
    icon: Icons.flag_outlined,
    title: 'Pénzügyi tervezés',
    description: 'Rendszeres események, költségkeretek és célok.',
  );
}
