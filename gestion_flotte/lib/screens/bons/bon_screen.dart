import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/bon_carburant.dart';
import '../../models/station.dart';
import '../../models/conducteur.dart';
import '../../models/vehicule.dart';

import '../../repositories/bon_repository.dart';
import '../../repositories/station_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/vehicule_repository.dart';

class BonScreen extends StatefulWidget {
  const BonScreen({super.key});

  @override
  State<BonScreen> createState() => _BonScreenState();
}

class _BonScreenState extends State<BonScreen> {
  final _formKey = GlobalKey<FormState>();

  final BonRepository _bonRepository = BonRepository();
  final StationRepository _stationRepository = StationRepository();
  final ConducteurRepository _conducteurRepository = ConducteurRepository();
  final VehiculeRepository _vehiculeRepository = VehiculeRepository();

  final _kilometrageController = TextEditingController();
  final _litresController = TextEditingController();
  final _prixController = TextEditingController();
  final _numeroController = TextEditingController();

  List<BonCarburant> _bons = [];
  List<Station> _stations = [];
  List<Conducteur> _conducteurs = [];
  List<Vehicule> _vehicules = [];

  int? _stationId;
  int? _conducteurId;
  int? _vehiculeId;

  String _typeCarburant = 'Diesel';
  //   String _statut = 'cree';

  bool _chargement = true;
  bool _enregistrement = false;

  double get _montantTotal {
    final litres = double.tryParse(_litresController.text) ?? 0;
    final prix = double.tryParse(_prixController.text) ?? 0;

    return litres * prix;
  }

  @override
  void initState() {
    super.initState();
    _chargerDonnees();

    _litresController.addListener(_actualiserMontant);
    _prixController.addListener(_actualiserMontant);
  }

  void _actualiserMontant() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _kilometrageController.dispose();
    _litresController.dispose();
    _prixController.dispose();
    _numeroController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonnees() async {
    try {
      final resultats = await Future.wait([
        _bonRepository.obtenirBons(),
        _stationRepository.obtenirStations(inclureInactives: false),
        _conducteurRepository.obtenirConducteurs(),
        _vehiculeRepository.obtenirVehicules(),
      ]);

      if (!mounted) return;

      setState(() {
        _bons = resultats[0] as List<BonCarburant>;
        _stations = resultats[1] as List<Station>;
        _conducteurs = resultats[2] as List<Conducteur>;
        _vehicules = resultats[3] as List<Vehicule>;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur de chargement : $e')));
    }
  }

  Future<void> _ajouterBon() async {
    if (!_formKey.currentState!.validate()) return;

    if (_stationId == null || _conducteurId == null || _vehiculeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sélectionnez une station, un conducteur et un véhicule.',
          ),
        ),
      );
      return;
    }

    final litres = double.parse(_litresController.text);
    final prix = double.parse(_prixController.text);

    setState(() => _enregistrement = true);

    try {
      final bon = BonCarburant(
        syncId: const Uuid().v4(),
        numeroBon: _numeroController.text.trim().isEmpty
            ? null
            : _numeroController.text.trim(),
        stationId: _stationId!,
        conducteurId: _conducteurId!,
        vehiculeId: _vehiculeId!,
        dateHeure: DateTime.now().toIso8601String(),
        kilometrage: double.parse(_kilometrageController.text),
        typeCarburant: _typeCarburant,
        litres: litres,
        prixUnitaire: prix,
        montantTotal: litres * prix,
        statut: 'cree',
      );

      await _bonRepository.ajouterBon(bon);

      if (!mounted) return;

      _viderFormulaire();
      await _chargerDonnees();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bon de carburant enregistré avec succès.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur : $e')));
    } finally {
      if (mounted) {
        setState(() => _enregistrement = false);
      }
    }
  }

  void _viderFormulaire() {
    _formKey.currentState?.reset();

    _numeroController.clear();
    _kilometrageController.clear();
    _litresController.clear();
    _prixController.clear();

    setState(() {
      _stationId = null;
      _conducteurId = null;
      _vehiculeId = null;
      _typeCarburant = 'Diesel';
    });
  }

  String _nomConducteur(int id) {
    final conducteur = _conducteurs.where((c) => c.id == id);

    if (conducteur.isEmpty) return 'Conducteur inconnu';

    return '${conducteur.first.prenom} ${conducteur.first.nom}';
  }

  String _nomVehicule(int id) {
    final vehicule = _vehicules.where((v) => v.id == id);

    if (vehicule.isEmpty) return 'Véhicule inconnu';

    return '${vehicule.first.marque} ${vehicule.first.modele} (${vehicule.first.immatriculation})';
  }

  String _nomStation(int id) {
    final station = _stations.where((s) => s.id == id);

    if (station.isEmpty) return 'Station inconnue';

    return station.first.nom;
  }

  Future<void> _modifierStatut(BonCarburant bon) async {
    const statuts = ['cree', 'valide', 'utilise', 'annule'];

    final nouveauStatut = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Modifier le statut'),
        children: statuts.map((statut) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, statut),
            child: Text(statut.toUpperCase()),
          );
        }).toList(),
      ),
    );

    if (nouveauStatut == null) return;

    try {
      await _bonRepository.modifierStatut(bon.id!, nouveauStatut);
      await _chargerDonnees();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Statut modifié avec succès.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Future<void> _supprimerBon(BonCarburant bon) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le bon'),
        content: const Text(
          'Voulez-vous vraiment supprimer ce bon de carburant ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true) return;

    try {
      await _bonRepository.supprimerBon(bon.id!);
      await _chargerDonnees();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bon supprimé avec succès.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Widget _champTexte({
    required String label,
    required TextEditingController controller,
    required IconData icone,
    TextInputType type = TextInputType.text,
    String? Function(String?)? validateur,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icone),
          border: const OutlineInputBorder(),
        ),
        validator:
            validateur ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ce champ est obligatoire.';
              }
              return null;
            },
      ),
    );
  }

  Widget _champNombre({
    required String label,
    required TextEditingController controller,
    required IconData icone,
  }) {
    return _champTexte(
      label: label,
      controller: controller,
      icone: icone,
      type: const TextInputType.numberWithOptions(decimal: true),
      validateur: (value) {
        final nombre = double.tryParse(value ?? '');

        if (nombre == null || nombre <= 0) {
          return 'Saisissez un nombre supérieur à zéro.';
        }

        return null;
      },
    );
  }

  Widget _listeDeroulante<T>({
    required String label,
    required int? valeur,
    required List<T> elements,
    required int? Function(T) identifiant,
    required String Function(T) nom,
    required ValueChanged<int?> changement,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<int>(
        initialValue: valeur,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: elements.map((element) {
          return DropdownMenuItem<int>(
            value: identifiant(element),
            child: Text(nom(element)),
          );
        }).toList(),
        onChanged: changement,
        validator: (value) =>
            value == null ? 'Veuillez effectuer une sélection.' : null,
      ),
    );
  }

  Widget _construireFormulaire() {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nouveau bon de carburant',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              _champTexte(
                label: 'Numéro du bon (facultatif)',
                controller: _numeroController,
                icone: Icons.confirmation_number,
              ),

              _listeDeroulante<Station>(
                label: 'Station-service',
                valeur: _stationId,
                elements: _stations,
                identifiant: (s) => s.id,
                nom: (s) => s.nom,
                changement: (value) => setState(() => _stationId = value),
              ),

              _listeDeroulante<Conducteur>(
                label: 'Conducteur',
                valeur: _conducteurId,
                elements: _conducteurs,
                identifiant: (c) => c.id,
                nom: (c) => '${c.prenom} ${c.nom}',
                changement: (value) => setState(() => _conducteurId = value),
              ),

              _listeDeroulante<Vehicule>(
                label: 'Véhicule',
                valeur: _vehiculeId,
                elements: _vehicules,
                identifiant: (v) => v.id,
                nom: (v) => '${v.immatriculation} - ${v.marque}',
                changement: (value) => setState(() => _vehiculeId = value),
              ),

              _champNombre(
                label: 'Kilométrage actuel',
                controller: _kilometrageController,
                icone: Icons.speed,
              ),

              DropdownButtonFormField<String>(
                initialValue: _typeCarburant,
                decoration: const InputDecoration(
                  labelText: 'Type de carburant',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Diesel', child: Text('Diesel')),
                  DropdownMenuItem(value: 'Essence', child: Text('Essence')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _typeCarburant = value);
                  }
                },
              ),

              const SizedBox(height: 15),

              _champNombre(
                label: 'Quantité en litres',
                controller: _litresController,
                icone: Icons.local_gas_station,
              ),

              _champNombre(
                label: 'Prix unitaire (FCFA)',
                controller: _prixController,
                icone: Icons.payments,
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Montant total : ${_montantTotal.toStringAsFixed(0)} FCFA',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _enregistrement ? null : _ajouterBon,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _enregistrement
                        ? 'Enregistrement...'
                        : 'Enregistrer le bon',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construireListeBons() {
    if (_bons.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(25),
        child: Center(child: Text('Aucun bon de carburant enregistré.')),
      );
    }

    return Column(
      children: _bons.map((bon) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
            title: Text(
              bon.numeroBon == null || bon.numeroBon!.isEmpty
                  ? 'Bon #${bon.id}'
                  : 'Bon ${bon.numeroBon}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Station : ${_nomStation(bon.stationId)}'),
                Text('Conducteur : ${_nomConducteur(bon.conducteurId)}'),
                Text('Véhicule : ${_nomVehicule(bon.vehiculeId)}'),
                Text('${bon.litres} L de ${bon.typeCarburant}'),
                Text(
                  'Montant : ${bon.montantTotal.toStringAsFixed(0)} FCFA',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Statut : ${bon.statut.toUpperCase()}'),
              ],
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'statut') {
                  _modifierStatut(bon);
                } else if (action == 'supprimer') {
                  _supprimerBon(bon);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'statut',
                  child: Text('Modifier le statut'),
                ),
                PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des bons de carburant'),
        actions: [
          IconButton(
            onPressed: _chargerDonnees,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _chargerDonnees,
              child: ListView(
                children: [
                  if (_stations.isEmpty ||
                      _conducteurs.isEmpty ||
                      _vehicules.isEmpty)
                    const Card(
                      margin: EdgeInsets.all(12),
                      child: Padding(
                        padding: EdgeInsets.all(15),
                        child: Text(
                          'Ajoutez au moins une station, un conducteur et un véhicule avant de créer un bon.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    )
                  else
                    _construireFormulaire(),

                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Bons de carburant enregistrés',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  _construireListeBons(),
                ],
              ),
            ),
    );
  }
}
