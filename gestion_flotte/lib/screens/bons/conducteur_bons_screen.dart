import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../database/database_helper.dart';
import '../../services/authentification_service.dart';
import '../../theme/app_theme.dart';
import 'bon_screen.dart';

class ConducteurBonsScreen extends StatefulWidget {
  const ConducteurBonsScreen({super.key});

  @override
  State<ConducteurBonsScreen> createState() => _ConducteurBonsScreenState();
}

class _ConducteurBonsScreenState extends State<ConducteurBonsScreen> {
  Future<List<Map<String, Object?>>>? _bonsFuture;
  int? _conducteurId;

  @override
  void initState() {
    super.initState();
    _bonsFuture = _chargerMesBons();
  }

  Future<List<Map<String, Object?>>> _chargerMesBons() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    final role = await AuthentificationService.instance.obtenirRole(uid);
    if (role != 'conducteur') {
      throw StateError('Ce compte n’a pas le rôle Conducteur.');
    }

    final db = await DatabaseHelper.instance.database;
    final utilisateurs = await db.query(
      'users',
      columns: ['id'],
      where: 'firebase_uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (utilisateurs.isEmpty) {
      throw StateError('Le profil local du conducteur est introuvable.');
    }

    final conducteurs = await db.query(
      'conducteurs',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [utilisateurs.first['id']],
      limit: 1,
    );
    if (conducteurs.isEmpty) {
      throw StateError('Aucun profil conducteur n’est associé à ce compte.');
    }
    final conducteurId = conducteurs.first['id'] as int;
    if (mounted && _conducteurId != conducteurId) {
      setState(() => _conducteurId = conducteurId);
    }

    return db.rawQuery(
      '''
      SELECT b.numero_bon, b.date_heure, b.litres, b.montant_total, b.statut,
             s.nom AS station_nom, v.immatriculation
      FROM bons_carburant b
      LEFT JOIN stations s ON s.id = b.station_id
      LEFT JOIN vehicules v ON v.id = b.vehicule_id
      WHERE b.conducteur_id = ?
      ORDER BY b.date_heure DESC
      ''',
      [conducteurId],
    );
  }

  Future<void> _actualiser() async {
    setState(() => _bonsFuture = _chargerMesBons());
    await _bonsFuture;
  }

  Future<void> _deconnecter() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _ouvrirSaisieBon() async {
    final conducteurId = _conducteurId;
    if (conducteurId == null) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => BonScreen(conducteurId: conducteurId),
      ),
    );
    if (mounted) await _actualiser();
  }

  String _dateLisible(Object? valeur) {
    final date = DateTime.tryParse(valeur?.toString() ?? '');
    if (date == null) return 'Date inconnue';
    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');
    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$jour/$mois/${date.year} • $heure:$minute';
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'valide':
        return AppColors.success;
      case 'rejete':
        return AppColors.error;
      case 'en_attente_validation':
        return AppColors.warning;
      default:
        return AppColors.secondary;
    }
  }

  String _libelleStatut(String statut) {
    switch (statut) {
      case 'valide':
        return 'Validé';
      case 'rejete':
        return 'Rejeté';
      case 'en_attente_validation':
        return 'En attente';
      default:
        return 'Créé';
    }
  }

  Widget _construireResume(List<Map<String, Object?>> bons) {
    var enCours = 0;
    var montantEnCours = 0.0;
    for (final bon in bons) {
      final statut = bon['statut']?.toString();
      if (statut == 'cree' || statut == 'en_attente_validation') {
        enCours++;
        montantEnCours += (bon['montant_total'] as num?)?.toDouble() ?? 0;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ESPACE CONDUCTEUR',
          style: TextStyle(
            color: AppColors.secondary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Suivi de vos bons',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, Color(0xFF1E3A5F)],
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BONS EN COURS',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$enCours bon${enCours > 1 ? 's' : ''}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${montantEnCours.round()} FCFA en attente de validation',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Text(
          'Bons récents',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes bons'),
        actions: [
          IconButton(
            onPressed: _deconnecter,
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _bonsFuture,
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
                      size: 36,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Impossible de charger vos bons : ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: _actualiser,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          final bons = snapshot.data ?? const [];
          if (bons.isEmpty) {
            return RefreshIndicator(
              onRefresh: _actualiser,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  _construireResume(bons),
                  const SizedBox(height: AppSpacing.xl),
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.textSecondary,
                    size: 52,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text(
                    'Aucun bon pour le moment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Les bons associés à votre profil apparaîtront ici.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _actualiser,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: bons.length + 1,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                if (index == 0) return _construireResume(bons);

                final bon = bons[index - 1];
                final statut = bon['statut']?.toString() ?? 'cree';
                final couleur = _couleurStatut(statut);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                bon['numero_bon']?.toString() ??
                                    'Bon carburant',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: couleur.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                child: Text(
                                  _libelleStatut(statut),
                                  style: TextStyle(
                                    color: couleur,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          bon['station_nom']?.toString() ?? 'Station inconnue',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.sm,
                          children: [
                            Text(
                              '${(bon['litres'] as num?)?.toStringAsFixed(1) ?? '0.0'} L',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${((bon['montant_total'] as num?) ?? 0).round()} FCFA',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              bon['immatriculation']?.toString() ??
                                  'Véhicule inconnu',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _dateLisible(bon['date_heure']),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: _conducteurId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _ouvrirSaisieBon,
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Scanner / saisir un bon'),
            ),
    );
  }
}
