import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/authentification_service.dart';
import '../../theme/app_theme.dart';

class MotDePasseOublieScreen extends StatefulWidget {
  final String emailInitiale;

  const MotDePasseOublieScreen({super.key, this.emailInitiale = ''});

  @override
  State<MotDePasseOublieScreen> createState() => _MotDePasseOublieScreenState();
}

class _MotDePasseOublieScreenState extends State<MotDePasseOublieScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.emailInitiale,
  );

  bool _chargement = false;
  bool _lienEnvoye = false;
  String? _messageErreur;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _envoyerLien() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _chargement = true;
      _messageErreur = null;
    });

    try {
      await AuthentificationService.instance.envoyerLienReinitialisation(
        _emailController.text,
      );
      if (!mounted) return;
      setState(() => _lienEnvoye = true);
    } on FirebaseAuthException catch (erreur) {
      if (!mounted) return;
      setState(() {
        _messageErreur = switch (erreur.code) {
          'invalid-email' => 'Adresse e-mail invalide.',
          'too-many-requests' =>
            'Trop de tentatives. Réessayez dans quelques instants.',
          'network-request-failed' =>
            'Connexion Internet indisponible. Vérifiez votre réseau.',
          'user-not-found' =>
            'Si un compte est associé à cette adresse, un lien de récupération '
                'a été envoyé.',
          _ => 'Impossible d’envoyer le lien. Réessayez plus tard.',
        };
      });
      if (erreur.code == 'user-not-found') {
        setState(() => _lienEnvoye = true);
      }
    } catch (erreur) {
      if (!mounted) return;
      setState(
        () => _messageErreur =
            'Impossible d’envoyer le lien de récupération : $erreur',
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Récupération du mot de passe')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: _lienEnvoye
                      ? _construireConfirmation()
                      : _construireFormulaire(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _construireConfirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.mark_email_read_outlined,
          color: AppColors.success,
          size: 52,
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text(
          'Vérifiez votre boîte e-mail',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Si un compte est associé à ${_emailController.text.trim()}, '
          'vous recevrez un lien pour choisir un nouveau mot de passe.',
          textAlign: TextAlign.center,
          style: const TextStyle(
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

  Widget _construireFormulaire() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.lock_reset_outlined,
            color: AppColors.secondary,
            size: 48,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Mot de passe oublié ?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Saisissez l’adresse e-mail de votre compte. Nous vous enverrons '
            'un lien pour réinitialiser votre mot de passe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_messageErreur != null) ...[
            Text(
              _messageErreur!,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Adresse e-mail',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Saisissez votre adresse e-mail.';
              }
              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value.trim())) {
                return 'Adresse e-mail invalide.';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (!_chargement) _envoyerLien();
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton.icon(
            onPressed: _chargement ? null : _envoyerLien,
            icon: _chargement
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_outlined),
            label: Text(_chargement ? 'Envoi en cours...' : 'Envoyer le lien'),
          ),
          TextButton(
            onPressed: _chargement ? null : () => Navigator.pop(context),
            child: const Text('Retour à la connexion'),
          ),
        ],
      ),
    );
  }
}
