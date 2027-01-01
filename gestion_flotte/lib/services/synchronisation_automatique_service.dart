import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../database/database_helper.dart';
import 'synchronisation_service.dart';

class SynchronisationAutomatiqueService {
  static final SynchronisationAutomatiqueService instance =
      SynchronisationAutomatiqueService._();

  SynchronisationAutomatiqueService._();

  final Connectivity _connectivite = Connectivity();
  final StreamController<String> _erreurs =
      StreamController<String>.broadcast();
  final StreamController<void> _synchronisationsTerminees =
      StreamController<void>.broadcast();

  Stream<String> get erreurs => _erreurs.stream;
  Stream<void> get synchronisationsTerminees =>
      _synchronisationsTerminees.stream;

  StreamSubscription<List<ConnectivityResult>>? _abonnement;
  String? _role;
  String? _firebaseUid;
  bool? _connexionDisponible;
  bool _synchronisationEnCours = false;
  bool _synchronisationDemandee = false;
  int _generation = 0;

  Future<void> demarrer({
    required String role,
    required String firebaseUid,
  }) async {
    if (_abonnement != null && _role == role && _firebaseUid == firebaseUid) {
      return;
    }

    final generation = ++_generation;
    final ancienAbonnement = _abonnement;
    _abonnement = null;
    _role = role;
    _firebaseUid = firebaseUid;
    _connexionDisponible = null;
    await ancienAbonnement?.cancel();
    if (generation != _generation) return;

    _abonnement = _connectivite.onConnectivityChanged.listen(
      (resultats) {
        if (generation == _generation) {
          _traiterChangementConnexion(resultats);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (generation == _generation) {
          _erreurs.add('État du réseau indisponible : $error');
        }
      },
    );
  }

  Future<void> arreter() async {
    _generation++;
    final abonnement = _abonnement;
    _abonnement = null;
    _role = null;
    _firebaseUid = null;
    _connexionDisponible = null;
    _synchronisationDemandee = false;
    await abonnement?.cancel();
  }

  void _traiterChangementConnexion(List<ConnectivityResult> resultats) {
    final disponible = resultats.any(
      (resultat) => resultat != ConnectivityResult.none,
    );
    final etaitDisponible = _connexionDisponible;
    _connexionDisponible = disponible;

    if (disponible && etaitDisponible != true) {
      _synchronisationDemandee = true;
      unawaited(_synchroniser());
    }
  }

  Future<void> _synchroniser() async {
    if (_synchronisationEnCours) return;
    _synchronisationEnCours = true;
    _synchronisationDemandee = false;

    try {
      final synchronisation = SynchronisationService.instance;
      if (_role == 'gestionnaire') {
        await synchronisation.synchroniserTout();
      } else if (_role == 'conducteur') {
        final conducteurId = await _obtenirConducteurId(_firebaseUid!);
        await synchronisation.synchroniserConducteur(conducteurId);
      } else {
        throw StateError('Rôle inconnu pour la synchronisation automatique.');
      }
      _synchronisationsTerminees.add(null);
    } catch (error) {
      _erreurs.add('Échec de la synchronisation automatique : $error');
    } finally {
      _synchronisationEnCours = false;
      if (_synchronisationDemandee && _connexionDisponible == true) {
        unawaited(_synchroniser());
      }
    }
  }

  Future<int> _obtenirConducteurId(String firebaseUid) async {
    final db = await DatabaseHelper.instance.database;
    final utilisateurs = await db.query(
      'users',
      columns: ['id'],
      where: 'firebase_uid = ?',
      whereArgs: [firebaseUid],
      limit: 1,
    );
    if (utilisateurs.isEmpty) {
      throw StateError('Profil local introuvable pour la synchronisation.');
    }

    final conducteurs = await db.query(
      'conducteurs',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [utilisateurs.first['id']],
      limit: 1,
    );
    if (conducteurs.isEmpty) {
      throw StateError('Aucun profil conducteur local associé à ce compte.');
    }
    return conducteurs.first['id'] as int;
  }
}
