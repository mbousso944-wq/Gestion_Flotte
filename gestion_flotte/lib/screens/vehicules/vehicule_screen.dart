import 'package:material_ui/material_ui.dart';

import '../../models/vehicule.dart';
import '../../repositories/vehicule_repository.dart';

class VehiculeScreen extends StatefulWidget {
  const VehiculeScreen({super.key});

  @override
  State<VehiculeScreen> createState() => _VehiculeScreenState();
}

class _VehiculeScreenState extends State<VehiculeScreen> {
  final VehiculeRepository _repository = VehiculeRepository();

  List<Vehicule> vehicules = [];
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerVehicules();
  }

  Future<void> chargerVehicules() async {
    try {
      final resultat = await _repository.obtenirVehicules();

      if (!mounted) return;

      setState(() {
        vehicules = resultat;
        chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        chargement = false;
      });

      afficherMessage('Erreur de chargement : $e', erreur: true);
    }
  }

  void afficherMessage(String message, {bool erreur = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: erreur ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> ouvrirFormulaire({Vehicule? vehicule}) async {
    final formulaireKey = GlobalKey<FormState>();

    final immatriculationController = TextEditingController(
      text: vehicule?.immatriculation ?? '',
    );

    final marqueController = TextEditingController(
      text: vehicule?.marque ?? '',
    );

    final modeleController = TextEditingController(
      text: vehicule?.modele ?? '',
    );

    final capaciteController = TextEditingController(
      text: vehicule?.capaciteReservoir.toString() ?? '',
    );

    final kilometrageController = TextEditingController(
      text: vehicule?.kilometrage.toString() ?? '',
    );

    String typeSelectionne = vehicule?.type ?? 'Voiture';
    String carburantSelectionne = vehicule?.carburant ?? 'Diesel';
    String etatSelectionne = vehicule?.etat ?? 'Disponible';

    final resultat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, actualiser) {
            return AlertDialog(
              title: Text(
                vehicule == null
                    ? 'Ajouter un véhicule'
                    : 'Modifier un véhicule',
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Form(
                    key: formulaireKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: immatriculationController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Immatriculation',
                            prefixIcon: Icon(Icons.confirmation_number),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Veuillez saisir l’immatriculation.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: marqueController,
                          decoration: const InputDecoration(
                            labelText: 'Marque',
                            prefixIcon: Icon(Icons.branding_watermark),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Veuillez saisir la marque.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: modeleController,
                          decoration: const InputDecoration(
                            labelText: 'Modèle',
                            prefixIcon: Icon(Icons.directions_car),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Veuillez saisir le modèle.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          initialValue: typeSelectionne,
                          decoration: const InputDecoration(
                            labelText: 'Type de véhicule',
                            border: OutlineInputBorder(),
                          ),
                          items: ['Voiture', 'Camion', 'Bus', 'Moto', 'Autre']
                              .map((type) {
                                return DropdownMenuItem(
                                  value: type,
                                  child: Text(type),
                                );
                              })
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              actualiser(() {
                                typeSelectionne = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          initialValue: carburantSelectionne,
                          decoration: const InputDecoration(
                            labelText: 'Type de carburant',
                            border: OutlineInputBorder(),
                          ),
                          items: ['Diesel', 'Essence', 'Électrique', 'Hybride']
                              .map((carburant) {
                                return DropdownMenuItem(
                                  value: carburant,
                                  child: Text(carburant),
                                );
                              })
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              actualiser(() {
                                carburantSelectionne = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: capaciteController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Capacité du réservoir (litres)',
                            prefixIcon: Icon(Icons.local_gas_station),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final nombre = double.tryParse(
                              value?.replaceAll(',', '.') ?? '',
                            );

                            if (nombre == null || nombre <= 0) {
                              return 'Saisissez une capacité valide.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: kilometrageController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Kilométrage actuel (km)',
                            prefixIcon: Icon(Icons.speed),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final nombre = double.tryParse(
                              value?.replaceAll(',', '.') ?? '',
                            );

                            if (nombre == null || nombre < 0) {
                              return 'Saisissez un kilométrage valide.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          initialValue: etatSelectionne,
                          decoration: const InputDecoration(
                            labelText: 'État du véhicule',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              [
                                'Disponible',
                                'En maintenance',
                                'Hors service',
                              ].map((etat) {
                                return DropdownMenuItem(
                                  value: etat,
                                  child: Text(etat),
                                );
                              }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              actualiser(() {
                                etatSelectionne = value;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formulaireKey.currentState!.validate()) {
                      return;
                    }

                    try {
                      final nouveauVehicule = Vehicule(
                        id: vehicule?.id,
                        syncId:
                            vehicule?.syncId ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        immatriculation: immatriculationController.text
                            .trim()
                            .toUpperCase(),
                        marque: marqueController.text.trim(),
                        modele: modeleController.text.trim(),
                        type: typeSelectionne,
                        carburant: carburantSelectionne,
                        capaciteReservoir: double.parse(
                          capaciteController.text.replaceAll(',', '.'),
                        ),
                        kilometrage: double.parse(
                          kilometrageController.text.replaceAll(',', '.'),
                        ),
                        etat: etatSelectionne,
                      );

                      if (vehicule == null) {
                        await _repository.ajouterVehicule(nouveauVehicule);
                      } else {
                        await _repository.modifierVehicule(nouveauVehicule);
                      }

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext, true);
                    } catch (e) {
                      if (!dialogContext.mounted) return;

                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text('Erreur : $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    immatriculationController.dispose();
    marqueController.dispose();
    modeleController.dispose();
    capaciteController.dispose();
    kilometrageController.dispose();

    if (resultat == true && mounted) {
      await chargerVehicules();
      afficherMessage(
        vehicule == null
            ? 'Véhicule ajouté avec succès.'
            : 'Véhicule modifié avec succès.',
      );
    }
  }

  Future<void> supprimerVehicule(Vehicule vehicule) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Supprimer le véhicule'),
          content: Text(
            'Voulez-vous vraiment supprimer '
            'le véhicule ${vehicule.immatriculation} ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) return;

    try {
      await _repository.supprimerVehicule(vehicule.id!);

      await chargerVehicules();

      if (!mounted) return;

      afficherMessage('Véhicule supprimé avec succès.');
    } catch (e) {
      if (!mounted) return;

      afficherMessage('Suppression impossible : $e', erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des véhicules')),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : vehicules.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.directions_car_outlined,
                    size: 70,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'Aucun véhicule enregistré.',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: chargerVehicules,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: vehicules.length,
                itemBuilder: (context, index) {
                  final vehicule = vehicules[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: const CircleAvatar(
                        child: Icon(Icons.directions_car),
                      ),
                      title: Text(
                        vehicule.immatriculation,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${vehicule.marque} ${vehicule.modele}'),
                            Text('Type : ${vehicule.type}'),
                            Text('Carburant : ${vehicule.carburant}'),
                            Text('Kilométrage : ${vehicule.kilometrage} km'),
                            Text('État : ${vehicule.etat}'),
                          ],
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (choix) {
                          if (choix == 'modifier') {
                            ouvrirFormulaire(vehicule: vehicule);
                          } else if (choix == 'supprimer') {
                            supprimerVehicule(vehicule);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'modifier',
                            child: Row(
                              children: [
                                Icon(Icons.edit),
                                SizedBox(width: 8),
                                Text('Modifier'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'supprimer',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Supprimer'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ouvrirFormulaire(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}
