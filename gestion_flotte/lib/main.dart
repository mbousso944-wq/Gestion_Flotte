import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'database/database_helper.dart';
import 'firebase_options.dart';
import 'screens/auth/connexion_screen.dart';
import 'screens/bons/bon_screen.dart';
import 'screens/dashboard/conducteur_navigation_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/dashboard/gestion_hub_screen.dart';
import 'screens/profil/profil_screen.dart';
import 'screens/splash/fleetflow_splash_screen.dart';
import 'screens/vehicules/vehicule_screen.dart';
import 'services/authentification_service.dart';
import 'services/synchronisation_automatique_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FleetFlow',
      theme: AppTheme.lightTheme,
      home: const FleetFlowStartupGate(),
    );
  }
}

class FleetFlowStartupGate extends StatefulWidget {
  const FleetFlowStartupGate({super.key});

  @override
  State<FleetFlowStartupGate> createState() => _FleetFlowStartupGateState();
}

class _FleetFlowStartupGateState extends State<FleetFlowStartupGate> {
  bool _splashTermine = false;
  late Future<void> _initialisation;

  @override
  void initState() {
    super.initState();
    _initialisation = _initialiserServices();
  }

  Future<void> _initialiserServices() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await DatabaseHelper.instance.database;
  }

  void _continuerVersApplication() {
    if (!mounted || _splashTermine) return;
    setState(() => _splashTermine = true);
  }

  void _reessayerInitialisation() {
    setState(() {
      _splashTermine = false;
      _initialisation = _initialiserServices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialisation,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _EcranInitialisationEnErreur(
            erreur: snapshot.error!,
            onReessayer: _reessayerInitialisation,
          );
        }

        final pretPourAuthentification =
            snapshot.connectionState == ConnectionState.done && _splashTermine;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: pretPourAuthentification
              ? const AuthentificationGate(key: ValueKey('authentification'))
              : FleetFlowSplashScreen(
                  key: const ValueKey('splash'),
                  onComplete: _continuerVersApplication,
                ),
        );
      },
    );
  }
}

class _EcranInitialisationEnErreur extends StatelessWidget {
  final Object erreur;
  final VoidCallback onReessayer;

  const _EcranInitialisationEnErreur({
    required this.erreur,
    required this.onReessayer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 44),
                const SizedBox(height: 16),
                const Text(
                  'FleetFlow ne peut pas démarrer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  erreur.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onReessayer,
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      ),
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
                    child: const ConducteurNavigationScreen(),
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

/// Navigation principale avec barre inférieure (5 onglets clairs).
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
      const VehiculeScreen(),
      const BonScreen(),
      GestionHubScreen(key: _gestionKey),
      const ProfilScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _indexActuel, children: ecrans),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexActuel,
        onDestinationSelected: _changerOnglet,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car_filled),
            label: 'Flotte',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Bons',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Gestion',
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
