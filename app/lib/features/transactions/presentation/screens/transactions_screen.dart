import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/section_screen.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionScreen(
    icon: Icons.swap_horiz,
    title: 'Tranzakcióim',
    description: 'A tranzakciókezelés még fejlesztés alatt áll.',
  );
}
