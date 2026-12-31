import 'package:material_ui/material_ui.dart';

import '../../models/conducteur.dart';
import '../../models/vehicule.dart';
import '../../models/affectation.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/vehicule_repository.dart';
import '../../repositories/affectation_repository.dart';

class AffectationScreen extends StatefulWidget {
  const AffectationScreen({super.key});

  @override
  State<AffectationScreen> createState() => _AffectationScreenState();
}

class _AffectationScreenState extends State<AffectationScreen> {
  final ConducteurRepository _conducteurRepository = ConducteurRepository();

  final VehiculeRepository _vehiculeRepository = VehiculeRepository();

  final AffectationRepository _affectationRepository = AffectationRepository();

  List<Conducteur> conducteurs = [];
  List<Vehicule> vehicules = [];

  Conducteur? conducteurSelectionne;
  Vehicule? vehiculeSelectionne;

  DateTime? dateDebut;

  bool chargement = true;
  bool enregistrement = false;

  @override
  void initState() {
    super.initState();
    chargerDonnees();
  }

  // Charger les conducteurs et les véhicules depuis SQLite
  Future<void> chargerDonnees() async {
    try {
      final listeConducteurs = await _conducteurRepository.obtenirConducteurs();

      final listeVehicules = await _vehiculeRepository.obtenirVehicules();

      if (!mounted) return;

      setState(() {
        conducteurs = listeConducteurs;
        vehicules = listeVehicules;
        chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        chargement = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de chargement : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Choisir la date de début
  Future<void> choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (date != null) {
      setState(() {
        dateDebut = date;
      });
    }
  }

  // Enregistrer une nouvelle affectation
  Future<void> enregistrerAffectation() async {
    if (conducteurSelectionne == null ||
        vehiculeSelectionne == null ||
        dateDebut == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs.')),
      );
      return;
    }

    setState(() {
      enregistrement = true;
    });

    try {
      final affectation = Affectation(
        syncId: DateTime.now().microsecondsSinceEpoch.toString(),
        conducteurId: conducteurSelectionne!.id!,
        vehiculeId: vehiculeSelectionne!.id!,
        dateDebut: dateDebut!.toIso8601String(),
      );

      await _affectationRepository.ajouterAffectation(affectation);

      if (!mounted) return;

      setState(() {
        conducteurSelectionne = null;
        vehiculeSelectionne = null;
        dateDebut = null;
        enregistrement = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Affectation enregistrée avec succès.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        enregistrement = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des affectations')),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: ListView(
                children: [
                  const Text(
                    'Nouvelle affectation',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  const Text('Associer un conducteur à un véhicule.'),

                  const SizedBox(height: 25),

                  // Sélection du conducteur
                  DropdownButtonFormField<Conducteur>(
                    initialValue: conducteurSelectionne,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Choisir un conducteur',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    items: conducteurs.map((conducteur) {
                      return DropdownMenuItem<Conducteur>(
                        value: conducteur,
                        child: Text(
                          '${conducteur.prenom} ${conducteur.nom}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        conducteurSelectionne = value;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  // Sélection du véhicule
                  DropdownButtonFormField<Vehicule>(
                    initialValue: vehiculeSelectionne,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Choisir un véhicule',
                      prefixIcon: Icon(Icons.directions_car),
                      border: OutlineInputBorder(),
                    ),
                    items: vehicules.map((vehicule) {
                      return DropdownMenuItem<Vehicule>(
                        value: vehicule,
                        child: Text(
                          '${vehicule.immatriculation} - '
                          '${vehicule.marque} ${vehicule.modele}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        vehiculeSelectionne = value;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  // Sélection de la date
                  OutlinedButton.icon(
                    onPressed: choisirDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      dateDebut == null
                          ? 'Choisir la date de début'
                          : 'Date : '
                                '${dateDebut!.day}/'
                                '${dateDebut!.month}/'
                                '${dateDebut!.year}',
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Bouton d'enregistrement
                  ElevatedButton.icon(
                    onPressed: enregistrement ? null : enregistrerAffectation,
                    icon: enregistrement
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      enregistrement
                          ? 'Enregistrement...'
                          : 'Enregistrer l’affectation',
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (conducteurs.isEmpty || vehicules.isEmpty)
                    const Text(
                      'Ajoutez au moins un conducteur et un véhicule '
                      'avant de créer une affectation.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.red),
                    ),
                ],
              ),
            ),
    );
  }
}
