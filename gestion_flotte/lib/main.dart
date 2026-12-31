import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'services/synchronisation_service.dart';
import 'firebase_options.dart';
import 'database/database_helper.dart';
import 'screens/auth/connexion_screen.dart';
import 'screens/affectations/affectation_screen.dart';
import 'screens/vehicules/vehicule_screen.dart';
import 'screens/conducteurs/conducteur_screen.dart';
import 'screens/stations/station_screen.dart';
import 'screens/bons/bon_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('Firebase initialisé avec succès');

  // Initialisation de SQLite
  await DatabaseHelper.instance.database;

  debugPrint('Base de données SQLite initialisée');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestion de flotte',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AuthentificationGate(),
    );
  }
}

// Vérifier automatiquement l'état de connexion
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
          return const TableauDeBordTemporaire();
        }

        return const ConnexionScreen();
      },
    );
  }
}

// Tableau de bord temporaire
class TableauDeBordTemporaire extends StatelessWidget {
  const TableauDeBordTemporaire({super.key});

  Future<void> _synchroniser(BuildContext context) async {
    try {
      final nombre = await SynchronisationService.instance
          .synchroniserStations();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nombre station(s) synchronisée(s) avec succès.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de synchronisation : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _synchroniserVehicules(BuildContext context) async {
    try {
      final nombre = await SynchronisationService.instance
          .synchroniserVehicules();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nombre véhicule(s) synchronisé(s) avec succès.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de synchronisation : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _synchroniserConducteurs(BuildContext context) async {
    try {
      final nombre = await SynchronisationService.instance
          .synchroniserConducteurs();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nombre conducteur(s) synchronisé(s).'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _synchroniserTout(BuildContext context) async {
    try {
      final resultats = await SynchronisationService.instance
          .synchroniserTout();

      if (!context.mounted) return;

      final message = resultats.entries
          .map((e) => '${e.value} ${e.key}')
          .join('\n');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synchronisation terminée :\n$message'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de synchronisation : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Ouvrir l'écran des affectations
  void _ouvrirAffectations(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AffectationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion de flotte'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_sync, size: 65, color: Colors.blue),
              const SizedBox(height: 20),
              const Text(
                'Bienvenue ! Vous êtes connecté.',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const VehiculeScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.directions_car),
                label: const Text('Gérer les véhicules'),
              ),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ConducteurScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.people),
                label: const Text('Gérer les conducteurs'),
              ),
              const SizedBox(height: 15),
              // Accès aux affectations
              ElevatedButton.icon(
                onPressed: () => _ouvrirAffectations(context),
                icon: const Icon(Icons.assignment_ind),
                label: const Text('Gérer les affectations'),
              ),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const StationScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.local_gas_station),
                label: const Text('Gérer les stations'),
              ),
              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: () => _synchroniser(context),
                icon: const Icon(Icons.sync),
                label: const Text('Synchroniser les stations'),
              ),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: () => _synchroniserVehicules(context),
                icon: const Icon(Icons.directions_car),
                label: const Text('Synchroniser les véhicules'),
              ),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: () => _synchroniserConducteurs(context),
                icon: const Icon(Icons.person),
                label: const Text('Synchroniser les conducteurs'),
              ),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: () => _synchroniserTout(context),
                icon: const Icon(Icons.cloud_sync),
                label: const Text('Synchroniser toutes les données'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const BonScreen()),
                  );
                },
                icon: const Icon(Icons.receipt_long),
                label: const Text('Gérer les bons de carburant'),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
