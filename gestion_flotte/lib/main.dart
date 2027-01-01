import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'database/database_helper.dart';
import 'firebase_options.dart';
import 'screens/auth/connexion_screen.dart';
import 'screens/bons/bon_screen.dart';
import 'screens/bons/conducteur_bons_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/dashboard/gestion_hub_screen.dart';
import 'screens/vehicules/vehicule_screen.dart';
import 'services/authentification_service.dart';
import 'services/synchronisation_automatique_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialisation de SQLite
  await DatabaseHelper.instance.database;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestion de flotte',
      theme: AppTheme.lightTheme,
      home: const AuthentificationGate(),
    );
  }
}

/// Vérifie automatiquement l'état de connexion Firebase.
class AuthentificationGate extends StatelessWidget {
  const AuthentificationGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          final utilisateur = snapshot.data!;
          return FutureBuilder<String>(
            future: _chargerRole(utilisateur.uid),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (roleSnapshot.hasError) {
                return _EcranRoleIndisponible(
                  message:
                      'Impossible de charger votre rôle : '
                      '${roleSnapshot.error}',
                );
              }

              switch (roleSnapshot.data) {
                case 'conducteur':
                  return _SessionAvecSynchronisationAutomatique(
                    key: ValueKey('conducteur-${utilisateur.uid}'),
                    role: 'conducteur',
                    firebaseUid: utilisateur.uid,
                    child: const ConducteurBonsScreen(),
                  );
                case 'gestionnaire':
                  return _SessionAvecSynchronisationAutomatique(
                    key: ValueKey('gestionnaire-${utilisateur.uid}'),
                    role: 'gestionnaire',
                    firebaseUid: utilisateur.uid,
                    child: const MainNavigationScreen(),
                  );
                default:
                  return const _EcranRoleIndisponible(
                    message: 'Aucun rôle valide n’est associé à ce compte.',
                  );
              }
            },
          );
        }

        return const ConnexionScreen();
      },
    );
  }
}

Future<String> _chargerRole(String firebaseUid) async {
  return AuthentificationService.instance.obtenirRole(firebaseUid);
}

class _SessionAvecSynchronisationAutomatique extends StatefulWidget {
  final String role;
  final String firebaseUid;
  final Widget child;

  const _SessionAvecSynchronisationAutomatique({
    super.key,
    required this.role,
    required this.firebaseUid,
    required this.child,
  });

  @override
  State<_SessionAvecSynchronisationAutomatique> createState() =>
      _SessionAvecSynchronisationAutomatiqueState();
}

class _SessionAvecSynchronisationAutomatiqueState
    extends State<_SessionAvecSynchronisationAutomatique> {
  late final StreamSubscription<String> _abonnementErreurs;

  @override
  void initState() {
    super.initState();
    _abonnementErreurs = SynchronisationAutomatiqueService.instance.erreurs
        .listen(_afficherErreur);
    unawaited(_demarrer());
  }

  Future<void> _demarrer() {
    return SynchronisationAutomatiqueService.instance.demarrer(
      role: widget.role,
      firebaseUid: widget.firebaseUid,
    );
  }

  void _afficherErreur(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void didUpdateWidget(_SessionAvecSynchronisationAutomatique oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role != widget.role ||
        oldWidget.firebaseUid != widget.firebaseUid) {
      unawaited(_demarrer());
    }
  }

  @override
  void dispose() {
    unawaited(_abonnementErreurs.cancel());
    unawaited(SynchronisationAutomatiqueService.instance.arreter());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _EcranRoleIndisponible extends StatelessWidget {
  final String message;

  const _EcranRoleIndisponible({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, color: Colors.red, size: 40),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: FirebaseAuth.instance.signOut,
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navigation principale avec barre inférieure (4 onglets clairs).
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _indexActuel = 0;

  final _dashboardKey = GlobalKey<DashboardScreenState>();
  final _gestionKey = GlobalKey<GestionHubScreenState>();

  void _changerOnglet(int nouvelIndex) {
    setState(() => _indexActuel = nouvelIndex);

    // Rafraîchir les compteurs réels SQLite quand on revient sur Accueil ou Gestion
    if (nouvelIndex == 0) {
      _dashboardKey.currentState?.chargerStatistiques();
    } else if (nouvelIndex == 3) {
      _gestionKey.currentState?.chargerCompteurs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ecrans = [
      DashboardScreen(key: _dashboardKey, onAllerVersOnglet: _changerOnglet),
      const BonScreen(),
      const VehiculeScreen(),
      GestionHubScreen(key: _gestionKey),
    ];

    return Scaffold(
      body: IndexedStack(index: _indexActuel, children: ecrans),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexActuel,
        onDestinationSelected: _changerOnglet,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Bons',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car),
            label: 'Véhicules',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Gestion',
          ),
        ],
      ),
    );
  }
}
