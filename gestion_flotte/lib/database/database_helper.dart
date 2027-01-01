import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DatabaseHelper {
  // Instance unique de la base de données
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  // Constructeur privé
  DatabaseHelper._init();

  // Accéder à la base de données
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  // Initialiser la base de données
  Future<Database> _initDatabase() async {
    final dossier = await getDatabasesPath();

    final chemin = p.join(dossier, 'gestion_flotte.db');

    return await openDatabase(
      chemin,
      version: 2,
      onConfigure: (db) async {
        // Activer les clés étrangères
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _creerTables,
      onUpgrade: _mettreAJourBase,
    );
  }

  // Créer les six tables
  Future<void> _creerTables(Database db, int version) async {
    // 1. TABLE UTILISATEURS
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        firebase_uid TEXT UNIQUE,
        nom TEXT NOT NULL,
        prenom TEXT NOT NULL,
        adresse TEXT,
        telephone TEXT,
        email TEXT NOT NULL UNIQUE,
        role TEXT NOT NULL
      )
    ''');

    // 2. TABLE STATIONS
    await db.execute('''
      CREATE TABLE stations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        adresse TEXT,
        localisation TEXT,
        contact TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        statut_sync TEXT NOT NULL DEFAULT 'a_synchroniser'
      )
    ''');

    // 3. TABLE CONDUCTEURS
    await db.execute('''
      CREATE TABLE conducteurs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        user_id INTEGER UNIQUE,
        nom TEXT NOT NULL,
        prenom TEXT NOT NULL,
        telephone TEXT NOT NULL,
        email TEXT,
        numero_permis TEXT,
        statut_sync TEXT NOT NULL DEFAULT 'a_synchroniser',

        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // 4. TABLE VEHICULES
    await db.execute('''
      CREATE TABLE vehicules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        immatriculation TEXT NOT NULL UNIQUE,
        marque TEXT NOT NULL,
        modele TEXT NOT NULL,
        type TEXT NOT NULL,
        carburant TEXT NOT NULL,
        capacite_reservoir REAL NOT NULL,
        kilometrage REAL NOT NULL DEFAULT 0,
        etat TEXT NOT NULL,
        statut_sync TEXT NOT NULL DEFAULT 'a_synchroniser'
      )
    ''');

    // 5. TABLE AFFECTATIONS
    await db.execute('''
      CREATE TABLE affectations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        conducteur_id INTEGER NOT NULL,
        vehicule_id INTEGER NOT NULL,
        date_debut TEXT NOT NULL,
        date_fin TEXT,
        statut_sync TEXT NOT NULL DEFAULT 'a_synchroniser',

        FOREIGN KEY (conducteur_id)
          REFERENCES conducteurs(id),

        FOREIGN KEY (vehicule_id)
          REFERENCES vehicules(id)
      )
    ''');

    // 6. TABLE BONS DE CARBURANT
    await db.execute('''
      CREATE TABLE bons_carburant (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        numero_bon TEXT UNIQUE,
        station_id INTEGER NOT NULL,
        conducteur_id INTEGER NOT NULL,
        vehicule_id INTEGER NOT NULL,
        date_heure TEXT NOT NULL,
        kilometrage REAL NOT NULL,
        type_carburant TEXT NOT NULL,
        litres REAL NOT NULL,
        prix_unitaire REAL NOT NULL,
        montant_total REAL NOT NULL,
        statut TEXT NOT NULL DEFAULT 'cree',
        chemin_image TEXT,
        image_url TEXT,
        statut_sync TEXT NOT NULL DEFAULT 'a_synchroniser',

        FOREIGN KEY (station_id) REFERENCES stations(id),
        FOREIGN KEY (conducteur_id) REFERENCES conducteurs(id),
        FOREIGN KEY (vehicule_id) REFERENCES vehicules(id)
      )
    ''');

    // Insérer les stations prédéfinies
    await _insererStations(db);
  }

  // Données officielles des cinq stations du sujet (pages 2 et 4)
  static const List<Map<String, String?>> _stationsInitiales = [
    {
      'sync_id': 'station-1',
      'nom': 'Station Oasis Thiès',
      'adresse': 'Route de Dakar',
      'localisation': 'Thiès',
      'contact': '33 951 00 00',
    },
    {
      'sync_id': 'station-2',
      'nom': 'Station Horizon Mbour',
      'adresse': 'Avenue Caroline Faye',
      'localisation': 'Mbour',
      'contact': '33 957 11 22',
    },
    {
      'sync_id': 'station-3',
      'nom': 'Station Teranga Rufisque',
      'adresse': 'Route de Bargny',
      'localisation': 'Rufisque',
      'contact': '33 836 44 55',
    },
    {
      'sync_id': 'station-4',
      'nom': 'Station Sahel Diamniadio',
      'adresse': 'Sortie Pôle urbain',
      'localisation': 'Diamniadio',
      'contact': null,
    },
    {
      'sync_id': 'station-5',
      'nom': 'Station Baobab Kaolack',
      'adresse': 'Route de Kaolack Centre',
      'localisation': 'Kaolack',
      'contact': null,
    },
  ];

  // Précharger les cinq stations du sujet
  Future<void> _insererStations(Database db) async {
    for (final station in _stationsInitiales) {
      await db.insert('stations', {
        'sync_id': station['sync_id'],
        'nom': station['nom'],
        'adresse': station['adresse'],
        'localisation': station['localisation'],
        'contact': station['contact'],
        'active': 1,
        'statut_sync': 'a_synchroniser',
      });
    }
  }

  // Mettre à jour le schéma sans perdre les données existantes
  Future<void> _mettreAJourBase(
    Database db,
    int ancienneVersion,
    int nouvelleVersion,
  ) async {
    if (ancienneVersion < 2) {
      for (final station in _stationsInitiales) {
        final existantes = await db.query(
          'stations',
          where: 'sync_id = ?',
          whereArgs: [station['sync_id']],
          limit: 1,
        );

        if (existantes.isEmpty) continue;

        final actuelle = existantes.first;
        final miseAJour = <String, Object?>{};

        if (actuelle['adresse'] == null && station['adresse'] != null) {
          miseAJour['adresse'] = station['adresse'];
        }
        if (actuelle['localisation'] == null &&
            station['localisation'] != null) {
          miseAJour['localisation'] = station['localisation'];
        }
        if (actuelle['contact'] == null && station['contact'] != null) {
          miseAJour['contact'] = station['contact'];
        }

        if (miseAJour.isNotEmpty) {
          miseAJour['statut_sync'] = 'a_synchroniser';
          await db.update(
            'stations',
            miseAJour,
            where: 'sync_id = ?',
            whereArgs: [station['sync_id']],
          );
        }
      }
    }
  }
}
