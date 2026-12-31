import 'package:material_ui/material_ui.dart';

import '../../models/station.dart';
import '../../repositories/station_repository.dart';

class StationScreen extends StatefulWidget {
  const StationScreen({super.key});

  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  final StationRepository _repository = StationRepository();

  List<Station> stations = [];
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerStations();
  }

  Future<void> chargerStations() async {
    try {
      final resultat = await _repository.obtenirStations();

      if (!mounted) return;

      setState(() {
        stations = resultat;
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

  Future<void> ouvrirFormulaire({Station? station}) async {
    final formulaireKey = GlobalKey<FormState>();

    final nomController = TextEditingController(text: station?.nom ?? '');

    final adresseController = TextEditingController(
      text: station?.adresse ?? '',
    );

    final localisationController = TextEditingController(
      text: station?.localisation ?? '',
    );

    final contactController = TextEditingController(
      text: station?.contact ?? '',
    );

    final resultat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            station == null ? 'Ajouter une station' : 'Modifier une station',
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
                      controller: nomController,
                      decoration: const InputDecoration(
                        labelText: 'Nom de la station',
                        prefixIcon: Icon(Icons.local_gas_station),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le nom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: adresseController,
                      decoration: const InputDecoration(
                        labelText: 'Adresse',
                        prefixIcon: Icon(Icons.location_on),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: localisationController,
                      decoration: const InputDecoration(
                        labelText: 'Localisation GPS (facultatif)',
                        prefixIcon: Icon(Icons.map),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact téléphonique',
                        prefixIcon: Icon(Icons.phone),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formulaireKey.currentState!.validate()) {
                  return;
                }

                try {
                  final nouvelleStation = Station(
                    id: station?.id,
                    syncId:
                        station?.syncId ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    nom: nomController.text.trim(),
                    adresse: adresseController.text.trim().isEmpty
                        ? null
                        : adresseController.text.trim(),
                    localisation: localisationController.text.trim().isEmpty
                        ? null
                        : localisationController.text.trim(),
                    contact: contactController.text.trim().isEmpty
                        ? null
                        : contactController.text.trim(),
                    active: station?.active ?? true,
                  );

                  if (station == null) {
                    await _repository.ajouterStation(nouvelleStation);
                  } else {
                    await _repository.modifierStation(nouvelleStation);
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

    nomController.dispose();
    adresseController.dispose();
    localisationController.dispose();
    contactController.dispose();

    if (resultat == true && mounted) {
      await chargerStations();

      afficherMessage(
        station == null
            ? 'Station ajoutée avec succès.'
            : 'Station modifiée avec succès.',
      );
    }
  }

  Future<void> changerStatut(Station station) async {
    try {
      if (station.active) {
        await _repository.desactiverStation(station.id!);
      } else {
        await _repository.reactiverStation(station.id!);
      }

      await chargerStations();

      if (!mounted) return;

      afficherMessage(
        station.active
            ? 'Station désactivée avec succès.'
            : 'Station réactivée avec succès.',
      );
    } catch (e) {
      if (!mounted) return;

      afficherMessage('Erreur : $e', erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des stations')),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : stations.isEmpty
          ? const Center(child: Text('Aucune station enregistrée.'))
          : RefreshIndicator(
              onRefresh: chargerStations,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: stations.length,
                itemBuilder: (context, index) {
                  final station = stations[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: CircleAvatar(
                        backgroundColor: station.active
                            ? Colors.green.shade100
                            : Colors.grey.shade300,
                        child: Icon(
                          Icons.local_gas_station,
                          color: station.active ? Colors.green : Colors.grey,
                        ),
                      ),
                      title: Text(
                        station.nom,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (station.adresse != null)
                              Text('Adresse : ${station.adresse}'),
                            if (station.localisation != null)
                              Text('Localisation : ${station.localisation}'),
                            if (station.contact != null)
                              Text('Contact : ${station.contact}'),
                            const SizedBox(height: 5),
                            Text(
                              station.active ? 'Active' : 'Inactive',
                              style: TextStyle(
                                color: station.active
                                    ? Colors.green
                                    : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (choix) {
                          if (choix == 'modifier') {
                            ouvrirFormulaire(station: station);
                          } else if (choix == 'statut') {
                            changerStatut(station);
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
                          PopupMenuItem(
                            value: 'statut',
                            child: Row(
                              children: [
                                Icon(
                                  station.active
                                      ? Icons.block
                                      : Icons.check_circle,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  station.active ? 'Désactiver' : 'Réactiver',
                                ),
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
