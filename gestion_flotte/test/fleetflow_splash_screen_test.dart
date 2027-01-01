import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gestion_flotte/screens/splash/fleetflow_splash_screen.dart';

void main() {
  testWidgets('affiche l’identite FleetFlow et termine apres son animation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var animationTerminee = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FleetFlowSplashScreen(onComplete: () => animationTerminee = true),
      ),
    );

    expect(find.text('FleetFlow'), findsOneWidget);
    expect(find.text('CONÇU POUR LE SÉNÉGAL'), findsOneWidget);
    expect(find.text('Votre mobilité, sous contrôle.'), findsOneWidget);
    expect(animationTerminee, isFalse);

    await tester.pump(const Duration(milliseconds: 3400));

    expect(animationTerminee, isTrue);
  });
}
