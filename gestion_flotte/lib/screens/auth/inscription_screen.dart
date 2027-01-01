import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/authentification_service.dart';
import '../../theme/app_theme.dart';

class InscriptionScreen extends StatefulWidget {
  const InscriptionScreen({super.key});

  @override
  State<InscriptionScreen> createState() => _InscriptionScreenState();
}

class _InscriptionScreenState extends State<InscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _chargement = false;
  bool _masquerMotDePasse = true;
  bool _masquerConfirmation = true;
  bool _inscriptionTerminee = false;
  String? _messageErreur;

  String _traduireErreur(Object erreur) {
    if (erreur is FirebaseAuthException) {
      switch (erreur.code) {
        case 'email-already-in-use':
          return 'Un compte existe déjà avec cette adresse e-mail.';
        case 'invalid-email':
          return 'Adresse e-mail invalide.';
        case 'weak-password':
          return 'Choisissez un mot de passe d’au moins 6 caractères.';
        case 'network-request-failed':
          return 'Connexion Internet indisponible. Vérifiez votre réseau.';
        case 'operation-not-allowed':
          return 'La création de comptes par e-mail n’est pas activée.';
      }
    }

    return 'Le compte n’a pas pu être créé : $erreur';
  }

  Future<void> _inscrire() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _chargement = true;
      _messageErreur = null;
    });

    try {
      await AuthentificationService.instance.inscrire(
        nom: _nomController.text.trim(),
        prenom: _prenomController.text.trim(),
        telephone: _telephoneController.text.trim(),
        email: _emailController.text.trim(),
        motDePasse: _motDePasseController.text,
      );

      if (!mounted) return;
      setState(() => _inscriptionTerminee = true);
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _messageErreur = _traduireErreur(erreur));
    } finally {
      if (mounted) {
        setState(() => _chargement = false);
      }
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _motDePasseController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Widget _champTexte({
    required TextEditingController controller,
    required String label,
    required IconData icone,
    TextInputType? typeClavier,
    TextInputAction action = TextInputAction.next,
    String? Function(String?)? validation,
    bool secret = false,
    bool masquer = false,
    VoidCallback? basculerVisibilite,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: typeClavier,
      textInputAction: action,
      obscureText: masquer,
      autofillHints: label == 'Adresse e-mail'
          ? const [AutofillHints.email]
          : null,
      validator: validation,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icone),
        suffixIcon: secret
            ? IconButton(
                tooltip: masquer ? 'Afficher' : 'Masquer',
                onPressed: basculerVisibilite,
                icon: Icon(
                  masquer
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: _inscriptionTerminee
                      ? _construireConfirmation(context)
                      : _construireFormulaire(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _construireConfirmation(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.success,
            size: 34,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text(
          'Compte conducteur créé',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Votre profil est enregistré sur cet appareil. Connectez-vous pour continuer.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Retour à la connexion'),
        ),
      ],
    );
  }

  Widget _construireFormulaire(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Rejoindre la flotte',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Créez votre accès conducteur pour consulter vos bons.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Row(
              children: [
                Icon(Icons.badge_outlined, color: AppColors.secondary),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Rôle attribué : Conducteur',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_messageErreur != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                _messageErreur!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          _champTexte(
            controller: _prenomController,
            label: 'Prénom',
            icone: Icons.person_outline,
            validation: (value) => value == null || value.trim().isEmpty
                ? 'Saisissez votre prénom.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          _champTexte(
            controller: _nomController,
            label: 'Nom',
            icone: Icons.person_outline,
            validation: (value) => value == null || value.trim().isEmpty
                ? 'Saisissez votre nom.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          _champTexte(
            controller: _telephoneController,
            label: 'Téléphone',
            icone: Icons.phone_outlined,
            typeClavier: TextInputType.phone,
            validation: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Saisissez votre numéro de téléphone.';
              }
              if (value.replaceAll(RegExp(r'\D'), '').length < 8) {
                return 'Saisissez un numéro valide.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _champTexte(
            controller: _emailController,
            label: 'Adresse e-mail',
            icone: Icons.email_outlined,
            typeClavier: TextInputType.emailAddress,
            validation: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Saisissez votre adresse e-mail.';
              }
              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                  .hasMatch(value.trim())) {
                return 'Adresse e-mail invalide.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _champTexte(
            controller: _motDePasseController,
            label: 'Mot de passe',
            icone: Icons.lock_outline,
            action: TextInputAction.next,
            secret: true,
            masquer: _masquerMotDePasse,
            basculerVisibilite: () {
              setState(() => _masquerMotDePasse = !_masquerMotDePasse);
            },
            validation: (value) {
              if (value == null || value.isEmpty) {
                return 'Choisissez un mot de passe.';
              }
              if (value.length < 6) {
                return '6 caractères minimum.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _champTexte(
            controller: _confirmationController,
            label: 'Confirmer le mot de passe',
            icone: Icons.lock_reset_outlined,
            action: TextInputAction.done,
            secret: true,
            masquer: _masquerConfirmation,
            basculerVisibilite: () {
              setState(() => _masquerConfirmation = !_masquerConfirmation);
            },
            validation: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirmez votre mot de passe.';
              }
              if (value != _motDePasseController.text) {
                return 'Les mots de passe ne correspondent pas.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _chargement ? null : _inscrire,
              icon: _chargement
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.person_add_alt_1),
              label: Text(
                _chargement ? 'Création en cours...' : 'Créer mon compte',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
