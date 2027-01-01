import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../database/database_helper.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../auth/mot_de_passe_oublie_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late Future<Map<String, Object?>> _profilFuture;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _profilFuture = _chargerProfil();
  }

  Future<Map<String, Object?>> _chargerProfil() async {
    final utilisateur = FirebaseAuth.instance.currentUser;
    if (utilisateur == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    final db = await DatabaseHelper.instance.database;
    final profils = await db.query(
      'users',
      where: 'firebase_uid = ?',
      whereArgs: [utilisateur.uid],
      limit: 1,
    );
    if (profils.isEmpty) {
      throw StateError('Le profil local est introuvable.');
    }
    return profils.first;
  }

  String _nomComplet(Map<String, Object?> profil) {
    final prenom = profil['prenom']?.toString().trim() ?? '';
    final nom = profil['nom']?.toString().trim() ?? '';
    return '$prenom $nom'.trim();
  }

  String _initiales(Map<String, Object?> profil) {
    final prenom = profil['prenom']?.toString().trim() ?? '';
    final nom = profil['nom']?.toString().trim() ?? '';
    final premiereLettre = prenom.isNotEmpty ? prenom[0] : '';
    final deuxiemeLettre = nom.isNotEmpty ? nom[0] : '';
    return '$premiereLettre$deuxiemeLettre'.toUpperCase();
  }

  String _libelleRole(Object? role) {
    return switch (role) {
      'gestionnaire' => 'Gestionnaire',
      'conducteur' => 'Conducteur',
      _ => 'Utilisateur',
    };
  }

  Future<void> _modifierProfil(Map<String, Object?> profil) async {
    final donnees = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _ModifierProfilDialog(
        prenom: profil['prenom']?.toString() ?? '',
        nom: profil['nom']?.toString() ?? '',
        telephone: profil['telephone']?.toString() ?? '',
      ),
    );
    if (donnees == null || !mounted) return;

    setState(() => _enregistrement = true);
    try {
      final utilisateur = FirebaseAuth.instance.currentUser;
      if (utilisateur == null) {
        throw StateError('Aucun utilisateur connecté.');
      }

      final uid = utilisateur.uid;
      final prenom = donnees['prenom']!;
      final nom = donnees['nom']!;
      final telephone = donnees['telephone']!;
      await FirebaseService.instance.collection('users').doc(uid).update({
        'prenom': prenom,
        'nom': nom,
        'telephone': telephone,
      });

      final db = await DatabaseHelper.instance.database;
      final userId = profil['id'] as int;
      await db.transaction((transaction) async {
        await transaction.update(
          'users',
          {'prenom': prenom, 'nom': nom, 'telephone': telephone},
          where: 'id = ?',
          whereArgs: [userId],
        );
        await transaction.update(
          'conducteurs',
          {'prenom': prenom, 'nom': nom, 'telephone': telephone},
          where: 'user_id = ?',
          whereArgs: [userId],
        );
      });

      var nomAffichageMisAJour = true;
      try {
        await utilisateur.updateDisplayName('$prenom $nom'.trim());
      } on FirebaseAuthException {
        nomAffichageMisAJour = false;
      }

      if (!mounted) return;
      setState(() => _profilFuture = _chargerProfil());
      if (nomAffichageMisAJour) {
        AppSnackBar.succes(context, 'Profil mis à jour.');
      } else {
        AppSnackBar.avertissement(
          context,
          'Profil enregistré. Le nom affiché dans le compte Firebase '
          'n’a pas pu être actualisé.',
        );
      }
    } catch (erreur) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Impossible de modifier le profil : $erreur');
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _ouvrirRecuperation(String email) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => MotDePasseOublieScreen(emailInitiale: email),
      ),
    );
  }

  Future<void> _deconnecter() async {
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmer != true) return;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (erreur) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Déconnexion impossible : $erreur');
    }
  }

  Widget _ligneProfil({
    required IconData icone,
    required String titre,
    required String valeur,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icone, color: AppColors.secondary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  valeur,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireProfil(Map<String, Object?> profil) {
    final utilisateur = FirebaseAuth.instance.currentUser;
    final email = (profil['email']?.toString().trim().isNotEmpty ?? false)
        ? profil['email'].toString()
        : utilisateur?.email ?? '';
    final nom = _nomComplet(profil);
    final role = profil['role'];
    final telephone = profil['telephone']?.toString().trim() ?? '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: Colors.white,
                child: Text(
                  _initiales(profil).isEmpty ? '?' : _initiales(profil),
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                nom.isEmpty ? 'Mon profil' : nom,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  _libelleRole(role),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informations personnelles',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ligneProfil(
                  icone: Icons.person_outline,
                  titre: 'Nom complet',
                  valeur: nom.isEmpty ? 'Non renseigné' : nom,
                ),
                const Divider(),
                _ligneProfil(
                  icone: Icons.email_outlined,
                  titre: 'Adresse e-mail',
                  valeur: email.isEmpty ? 'Non renseignée' : email,
                ),
                const Divider(),
                _ligneProfil(
                  icone: Icons.phone_outlined,
                  titre: 'Téléphone',
                  valeur: telephone.isEmpty ? 'Non renseigné' : telephone,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: _enregistrement ? null : () => _modifierProfil(profil),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Modifier mes informations'),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.lock_reset_outlined,
              color: AppColors.secondary,
            ),
            title: const Text('Changer mon mot de passe'),
            subtitle: const Text('Recevoir un lien de récupération par e-mail'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _ouvrirRecuperation(email),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text('Se déconnecter'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _deconnecter,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: FutureBuilder<Map<String, Object?>>(
        future: _profilFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.error,
                      size: 40,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Impossible de charger le profil : ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _profilFuture = _chargerProfil());
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          return _construireProfil(snapshot.data!);
        },
      ),
    );
  }
}

class _ModifierProfilDialog extends StatefulWidget {
  final String prenom;
  final String nom;
  final String telephone;

  const _ModifierProfilDialog({
    required this.prenom,
    required this.nom,
    required this.telephone,
  });

  @override
  State<_ModifierProfilDialog> createState() => _ModifierProfilDialogState();
}

class _ModifierProfilDialogState extends State<_ModifierProfilDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _prenomController = TextEditingController(text: widget.prenom);
  late final _nomController = TextEditingController(text: widget.nom);
  late final _telephoneController = TextEditingController(
    text: widget.telephone,
  );

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier mes informations'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _prenomController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Prénom'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Saisissez votre prénom.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _nomController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nom'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Saisissez votre nom.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _telephoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Téléphone'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Saisissez votre téléphone.';
                    }
                    if (value.trim().length < 8) {
                      return 'Numéro de téléphone invalide.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'prenom': _prenomController.text.trim(),
              'nom': _nomController.text.trim(),
              'telephone': _telephoneController.text.trim(),
            });
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
