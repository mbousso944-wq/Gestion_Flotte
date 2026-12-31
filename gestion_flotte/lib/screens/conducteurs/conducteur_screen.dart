import 'package:material_ui/material_ui.dart';

import '../../models/conducteur.dart';
import '../../repositories/conducteur_repository.dart';

class ConducteurScreen extends StatefulWidget {
  const ConducteurScreen({super.key});

  @override
  State<ConducteurScreen> createState() => _ConducteurScreenState();
}

class _ConducteurScreenState extends State<ConducteurScreen> {
  final ConducteurRepository _repository = ConducteurRepository();

  List<Conducteur> conducteurs = [];
  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerConducteurs();
  }

  Future<void> chargerConducteurs() async {
    try {
      final resultat = await _repository.obtenirConducteurs();

      if (!mounted) return;

      setState(() {
        conducteurs = resultat;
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

  Future<void> ouvrirFormulaire({Conducteur? conducteur}) async {
    final formulaireKey = GlobalKey<FormState>();

    final nomController = TextEditingController(text: conducteur?.nom ?? '');

    final prenomController = TextEditingController(
      text: conducteur?.prenom ?? '',
    );

    final telephoneController = TextEditingController(
      text: conducteur?.telephone ?? '',
    );

    final emailController = TextEditingController(
      text: conducteur?.email ?? '',
    );

    final permisController = TextEditingController(
      text: conducteur?.numeroPermis ?? '',
    );

    final resultat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            conducteur == null
                ? 'Ajouter un conducteur'
                : 'Modifier un conducteur',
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
                      controller: prenomController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Prénom',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le prénom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: nomController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Nom',
                        prefixIcon: Icon(Icons.person_outline),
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
                      controller: telephoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Téléphone',
                        prefixIcon: Icon(Icons.phone),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le téléphone.';
                        }

                        if (value.trim().length < 8) {
                          return 'Numéro de téléphone invalide.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail (facultatif)',
                        prefixIcon: Icon(Icons.email),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value != null &&
                            value.trim().isNotEmpty &&
                            !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                .hasMatch(value.trim())) {
                          return 'Adresse e-mail invalide.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: permisController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Numéro de permis (facultatif)',
                        prefixIcon: Icon(Icons.badge),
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
                  final nouveauConducteur = Conducteur(
                    id: conducteur?.id,
                    syncId:
                        conducteur?.syncId ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    userId: conducteur?.userId,
                    prenom: prenomController.text.trim(),
                    nom: nomController.text.trim(),
                    telephone: telephoneController.text.trim(),
                    email: emailController.text.trim().isEmpty
                        ? null
                        : emailController.text.trim(),
                    numeroPermis: permisController.text.trim().isEmpty
                        ? null
                        : permisController.text.trim(),
                  );

                  if (conducteur == null) {
                    await _repository.ajouterConducteur(nouveauConducteur);
                  } else {
                    await _repository.modifierConducteur(nouveauConducteur);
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
    prenomController.dispose();
    telephoneController.dispose();
    emailController.dispose();
    permisController.dispose();

    if (resultat == true && mounted) {
      await chargerConducteurs();

      afficherMessage(
        conducteur == null
            ? 'Conducteur ajouté avec succès.'
            : 'Conducteur modifié avec succès.',
      );
    }
  }

  Future<void> supprimerConducteur(Conducteur conducteur) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Supprimer le conducteur'),
          content: Text(
            'Voulez-vous vraiment supprimer '
            '${conducteur.prenom} ${conducteur.nom} ?',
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
      await _repository.supprimerConducteur(conducteur.id!);

      await chargerConducteurs();

      if (!mounted) return;

      afficherMessage('Conducteur supprimé avec succès.');
    } catch (e) {
      if (!mounted) return;

      afficherMessage('Suppression impossible : $e', erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des conducteurs')),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : conducteurs.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 70, color: Colors.grey),
                  SizedBox(height: 15),
                  Text(
                    'Aucun conducteur enregistré.',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: chargerConducteurs,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: conducteurs.length,
                itemBuilder: (context, index) {
                  final conducteur = conducteurs[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: CircleAvatar(
                        child: Text(
                          conducteur.prenom.isNotEmpty
                              ? conducteur.prenom[0].toUpperCase()
                              : '?',
                        ),
                      ),
                      title: Text(
                        '${conducteur.prenom} ${conducteur.nom}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Téléphone : ${conducteur.telephone}'),
                            if (conducteur.email != null)
                              Text('E-mail : ${conducteur.email}'),
                            if (conducteur.numeroPermis != null)
                              Text('Permis : ${conducteur.numeroPermis}'),
                          ],
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (choix) {
                          if (choix == 'modifier') {
                            ouvrirFormulaire(conducteur: conducteur);
                          } else if (choix == 'supprimer') {
                            supprimerConducteur(conducteur);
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
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter'),
      ),
    );
  }
}
