import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/section_screen.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});
  @override
  Widget build(BuildContext context) => const SectionScreen(
    icon: Icons.account_balance_wallet_outlined,
    title: 'Számláim',
    description: 'A számlakezelés még fejlesztés alatt áll.',
  );
}
