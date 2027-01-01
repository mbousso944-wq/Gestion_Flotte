import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gestion_flotte/screens/auth/connexion_screen.dart';
import 'package:gestion_flotte/screens/auth/inscription_screen.dart';
import 'package:gestion_flotte/screens/auth/mot_de_passe_oublie_screen.dart';

void main() {
  testWidgets('affiche la connexion dans la nouvelle identité visuelle', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ConnexionScreen()));

    expect(find.text('FleetFlow'), findsOneWidget);
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.text('Votre espace'), findsOneWidget);
    expect(find.text('Gestionnaire'), findsOneWidget);
    expect(find.text('Conducteur'), findsOneWidget);
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('ouvre la récupération et valide une adresse e-mail', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ConnexionScreen()));

    await tester.ensureVisible(find.text('Mot de passe oublié ?'));
    await tester.tap(find.text('Mot de passe oublié ?'));
    await tester.pumpAndSettle();

    expect(find.byType(MotDePasseOublieScreen), findsOneWidget);
    await tester.tap(find.text('Envoyer le lien'));
    await tester.pumpAndSettle();
    expect(find.text('Saisissez votre adresse e-mail.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'adresse-invalide');
    await tester.tap(find.text('Envoyer le lien'));
    await tester.pumpAndSettle();
    expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
  });

  testWidgets('affiche l’inscription avec le rôle conducteur imposé', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: InscriptionScreen()));

    expect(find.text('Rôle attribué : Conducteur'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(6));
    expect(find.text('Créer mon compte'), findsOneWidget);
  });

  testWidgets('signale les champs obligatoires avant inscription', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: InscriptionScreen()));

    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(find.text('Saisissez votre prénom.'), findsOneWidget);
    expect(find.text('Saisissez votre nom.'), findsOneWidget);
    expect(find.text('Saisissez votre numéro de téléphone.'), findsOneWidget);
    expect(find.text('Saisissez votre adresse e-mail.'), findsOneWidget);
    expect(find.text('Choisissez un mot de passe.'), findsOneWidget);
    expect(find.text('Confirmez votre mot de passe.'), findsOneWidget);
  });
}
