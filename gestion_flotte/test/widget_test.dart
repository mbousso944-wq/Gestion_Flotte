import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gestion_flotte/screens/auth/inscription_screen.dart';

void main() {
  testWidgets('affiche l’inscription avec le rôle conducteur imposé', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: InscriptionScreen()),
    );

    expect(find.text('Rôle attribué : Conducteur'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(6));
    expect(find.text('Créer mon compte'), findsOneWidget);
  });

  testWidgets('signale les champs obligatoires avant inscription', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: InscriptionScreen()),
    );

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
