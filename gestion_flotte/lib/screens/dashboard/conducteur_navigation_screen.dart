import 'package:material_ui/material_ui.dart';

import '../bons/conducteur_bons_screen.dart';
import '../profil/profil_screen.dart';

class ConducteurNavigationScreen extends StatefulWidget {
  const ConducteurNavigationScreen({super.key});

  @override
  State<ConducteurNavigationScreen> createState() =>
      _ConducteurNavigationScreenState();
}

class _ConducteurNavigationScreenState
    extends State<ConducteurNavigationScreen> {
  int _indexActuel = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indexActuel,
        children: const [ConducteurBonsScreen(), ProfilScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexActuel,
        onDestinationSelected: (index) {
          setState(() => _indexActuel = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Mes bons',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
