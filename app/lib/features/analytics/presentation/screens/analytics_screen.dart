import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/section_screen.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionScreen(
    icon: Icons.bar_chart,
    title: 'Pénzügyi elemzések',
    description: 'Statisztikák és előrejelzések.',
  );
}
