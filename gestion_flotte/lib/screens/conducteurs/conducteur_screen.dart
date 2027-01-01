import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/conducteur.dart';
import '../../repositories/conducteur_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/status_badge.dart';

class ConducteurScreen extends StatefulWidget {
  const ConducteurScreen({super.key});

  @override
  State<ConducteurScreen> createState() => _ConducteurScreenState();
}

class _ConducteurScreenState extends State<ConducteurScreen> {
  final ConducteurRepository _repository = ConducteurRepository();
  final TextEditingController _rechercheController = TextEditingController();

  List<Conducteur> _conducteurs = [];
  String _recherche = '';
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _rechercheController.addListener(() {
      if (mounted) {
        setState(() => _recherche = _rechercheController.text.trim());
      }
    });
    chargerConducteurs();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> chargerConducteurs() async {
    try {
      final resultat = await _repository.obtenirConducteurs();

      if (!mounted) return;

      setState(() {
        _conducteurs = resultat;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
  }

  List<Conducteur> get _conducteursFiltres {
    if (_recherche.isEmpty) return _conducteurs;
    final q = _recherche.toLowerCase();
    return _conducteurs.where((c) {
      return c.nom.toLowerCase().contains(q) ||
          c.prenom.toLowerCase().contains(q) ||
          c.telephone.toLowerCase().contains(q) ||
          (c.numeroPermis ?? '').toLowerCase().contains(q);
    }).toList();
  }

  String _initiales(Conducteur conducteur) {
    final p = conducteur.prenom.trim().isNotEmpty
        ? conducteur.prenom.trim()[0].toUpperCase()
        : '';
    final n = conducteur.nom.trim().isNotEmpty
        ? conducteur.nom.trim()[0].toUpperCase()
        : '';
    final res = '$p$n';
    return res.isEmpty ? '?' : res;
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
                : 'Modifier le conducteur',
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
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le prénom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: nomController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Nom',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le nom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: telephoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Téléphone',
                        prefixIcon: Icon(Icons.phone_outlined),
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
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail (facultatif)',
                        prefixIcon: Icon(Icons.email_outlined),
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
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: permisController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Numéro de permis (facultatif)',
                        prefixIcon: Icon(Icons.credit_card_outlined),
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
                if (!formulaireKey.currentState!.validate()) return;

                try {
                  final nouveauConducteur = Conducteur(
                    id: conducteur?.id,
                    syncId: conducteur?.syncId ?? const Uuid().v4(),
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
                  AppSnackBar.erreur(dialogContext, 'Erreur : $e');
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
      if (!mounted) return;
      AppSnackBar.succes(
        context,
        conducteur == null
            ? 'Conducteur ajouté avec succès.'
            : 'Conducteur modifié avec succès.',
      );
    }
  }

  Future<void> supprimerConducteur(Conducteur conducteur) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le conducteur'),
        content: Text(
          'Voulez-vous vraiment supprimer ${conducteur.prenom} ${conducteur.nom} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true) return;

    try {
      await _repository.supprimerConducteur(conducteur.id!);
      await chargerConducteurs();
      if (!mounted) return;
      AppSnackBar.succes(context, 'Conducteur supprimé avec succès.');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Suppression impossible : $e');
    }
  }

  Widget _ligneContact(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icone, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texte,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteConducteur(Conducteur conducteur) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    _initiales(conducteur),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${conducteur.prenom} ${conducteur.nom}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SyncStatusBadge(statutSync: conducteur.statutSync),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => ouvrirFormulaire(conducteur: conducteur),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.secondary,
                  tooltip: 'Modifier',
                ),
                IconButton(
                  onPressed: () => supprimerConducteur(conducteur),
                  icon: const Icon(Icons.delete_outline, size: 20),
                  color: AppColors.error,
                  tooltip: 'Supprimer',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            _ligneContact(Icons.phone_outlined, conducteur.telephone),
            if (conducteur.email != null)
              _ligneContact(Icons.email_outlined, conducteur.email!),
            if (conducteur.numeroPermis != null)
              _ligneContact(
                Icons.credit_card_outlined,
                'Permis : ${conducteur.numeroPermis}',
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liste = _conducteursFiltres;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conducteurs'),
        actions: [
          IconButton(
            onPressed: chargerConducteurs,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    controller: _rechercheController,
                    decoration: InputDecoration(
                      labelText: 'Rechercher (nom, prénom, téléphone, permis)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _recherche.isNotEmpty
                          ? IconButton(
                              onPressed: () => _rechercheController.clear(),
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: liste.isEmpty
                      ? AppEmptyState(
                          icone: Icons.people_outline,
                          titre: _recherche.isNotEmpty
                              ? 'Aucun conducteur trouvé'
                              : 'Aucun conducteur enregistré',
                          description: _recherche.isNotEmpty
                              ? 'Essayez un autre nom ou numéro de téléphone.'
                              : 'Ajoutez votre premier conducteur.',
                          actionLabel: _recherche.isEmpty
                              ? 'Ajouter un conducteur'
                              : null,
                          onAction: _recherche.isEmpty
                              ? () => ouvrirFormulaire()
                              : null,
                        )
                      : RefreshIndicator(
                          onRefresh: chargerConducteurs,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              88,
                            ),
                            itemCount: liste.length,
                            itemBuilder: (context, index) =>
                                _carteConducteur(liste[index]),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ouvrirFormulaire(),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Ajouter'),
      ),
    );
  }
}
