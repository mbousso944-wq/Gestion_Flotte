import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'database/database_helper.dart';
import 'screens/auth/connexion_screen.dart';
import 'screens/bons/conducteur_bons_screen.dart';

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
        // Chargement de l'état de connexion
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Utilisateur connecté
        if (snapshot.hasData) {
          return const ConducteurBonsScreen();
        }

        // Aucun utilisateur connecté
        return const ConnexionScreen();
      },
    );
  }
}

// Écran temporaire en attendant le vrai tableau de bord
class TableauDeBordTemporaire extends StatelessWidget {
  const TableauDeBordTemporaire({super.key});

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
      body: const Center(
        child: Text(
          'Bienvenue ! Vous êtes connecté.',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
