import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _bleuNuit = Color(0xFF14213D);
const _bleuElectrique = Color(0xFF2563EB);
const _vertFleet = Color(0xFF16A34A);

class FleetFlowSplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const FleetFlowSplashScreen({super.key, required this.onComplete});

  @override
  State<FleetFlowSplashScreen> createState() => _FleetFlowSplashScreenState();
}

class _FleetFlowSplashScreenState extends State<FleetFlowSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _apparition;
  late final AnimationController _mouvement;
  late final Animation<double> _fond;
  late final Animation<double> _logo;
  late final Animation<double> _logoEchelle;
  late final Animation<double> _illustration;
  late final Animation<Offset> _illustrationGlissement;
  late final Animation<double> _nom;
  late final Animation<Offset> _nomGlissement;
  late final Animation<double> _pied;
  late final Animation<double> _slogan;
  late final Animation<Offset> _sloganGlissement;
  late final Animation<double> _repere;
  bool _finSignalee = false;

  @override
  void initState() {
    super.initState();
    _apparition = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _mouvement = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6200),
    )..repeat();

    _fond = _animationInterval(0, 0.24);
    _logo = _animationInterval(0, 0.18);
    _logoEchelle = Tween<double>(begin: 0.90, end: 1).animate(
      CurvedAnimation(
        parent: _apparition,
        curve: const Interval(0, 0.18, curve: Curves.easeOutCubic),
      ),
    );
    _illustration = _animationInterval(0.22, 0.55);
    _illustrationGlissement =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _apparition,
            curve: const Interval(0.22, 0.55, curve: Curves.easeOutCubic),
          ),
        );
    _nom = _animationInterval(0.34, 0.58);
    _nomGlissement = _glissementInterval(0.34, 0.58);
    _pied = _animationInterval(0.58, 0.78);
    _slogan = _animationInterval(0.68, 0.90);
    _sloganGlissement = _glissementInterval(0.68, 0.90);
    _repere = _animationInterval(0.32, 0.56);

    _apparition.addStatusListener(_gererFinAnimation);
    _apparition.forward();
  }

  Animation<double> _animationInterval(double debut, double fin) {
    return CurvedAnimation(
      parent: _apparition,
      curve: Interval(debut, fin, curve: Curves.easeOutCubic),
    );
  }

  Animation<Offset> _glissementInterval(double debut, double fin) {
    return Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(_animationInterval(debut, fin));
  }

  void _gererFinAnimation(AnimationStatus status) {
    if (status != AnimationStatus.completed || _finSignalee) return;
    _finSignalee = true;
    widget.onComplete();
  }

  @override
  void dispose() {
    _apparition
      ..removeStatusListener(_gererFinAnimation)
      ..dispose();
    _mouvement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _bleuNuit,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _bleuNuit,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bleuNuit,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 690;
            return Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: Listenable.merge([_apparition, _mouvement]),
                  builder: (context, child) => CustomPaint(
                    painter: _FleetFlowBackgroundPainter(
                      phase: _mouvement.value,
                      glowOpacity: _fond.value,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      22,
                      compact ? 4 : 12,
                      22,
                      compact ? 6 : 14,
                    ),
                    child: Column(
                      children: [
                        _construireLogo(constraints.maxWidth),
                        const SizedBox(height: 8),
                        FadeTransition(
                          opacity: _nom,
                          child: SlideTransition(
                            position: _nomGlissement,
                            child: const _NomFleetFlow(),
                          ),
                        ),
                        Expanded(
                          child: FadeTransition(
                            opacity: _illustration,
                            child: SlideTransition(
                              position: _illustrationGlissement,
                              child: AnimatedBuilder(
                                animation: Listenable.merge([
                                  _mouvement,
                                  _repere,
                                ]),
                                builder: (context, child) => CustomPaint(
                                  painter: _FleetFlowRoutePainter(
                                    phase: _mouvement.value,
                                    repereProgression: _repere.value,
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        FadeTransition(
                          opacity: _pied,
                          child: const Text(
                            'CONÇU POUR LE SÉNÉGAL',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _bleuElectrique,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        FadeTransition(
                          opacity: _slogan,
                          child: SlideTransition(
                            position: _sloganGlissement,
                            child: const Text(
                              'Votre mobilité, sous contrôle.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.15,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 6 : 10),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _construireLogo(double largeurDisponible) {
    final largeur = math.min(largeurDisponible * 0.78, 300.0);
    return FadeTransition(
      opacity: _logo,
      child: ScaleTransition(
        scale: _logoEchelle,
        child: Semantics(
          label: 'Logo FleetFlow',
          image: true,
          child: Container(
            width: largeur,
            height: largeur / 3,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _bleuElectrique.withValues(alpha: 0.18),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(
                'assets/branding/fleetflow_logo.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NomFleetFlow extends StatelessWidget {
  const _NomFleetFlow();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'FleetFlow',
      child: const Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Fleet',
              style: TextStyle(color: Colors.white),
            ),
            TextSpan(
              text: 'Flow',
              style: TextStyle(color: _bleuElectrique),
            ),
          ],
        ),
        style: TextStyle(
          fontSize: 31,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.9,
          height: 1.05,
        ),
      ),
    );
  }
}

class _FleetFlowBackgroundPainter extends CustomPainter {
  final double phase;
  final double glowOpacity;

  const _FleetFlowBackgroundPainter({
    required this.phase,
    required this.glowOpacity,
  });

  static const _particules = <Offset>[
    Offset(0.12, 0.16),
    Offset(0.83, 0.14),
    Offset(0.22, 0.32),
    Offset(0.91, 0.34),
    Offset(0.08, 0.48),
    Offset(0.78, 0.57),
    Offset(0.16, 0.71),
    Offset(0.89, 0.76),
    Offset(0.31, 0.88),
    Offset(0.69, 0.91),
    Offset(0.56, 0.11),
    Offset(0.43, 0.93),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width * 0.5, size.height * 0.48);
    final rayon = size.width * 0.82;
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          _bleuElectrique.withValues(alpha: 0.24 * glowOpacity),
          _bleuElectrique.withValues(alpha: 0.08 * glowOpacity),
          Colors.transparent,
        ],
        stops: const [0, 0.48, 1],
      ).createShader(Rect.fromCircle(center: centre, radius: rayon));
    canvas.drawRect(Offset.zero & size, glow);

    for (var index = 0; index < _particules.length; index++) {
      final particle = _particules[index];
      final drift = (phase * 0.16 + index * 0.087) % 1;
      final y = (particle.dy - drift * 0.20 + 1) % 1;
      final pulse =
          0.18 + 0.34 * (0.5 + 0.5 * math.sin(phase * math.pi * 2 + index));
      final position = Offset(particle.dx * size.width, y * size.height);
      canvas.drawCircle(
        position,
        index.isEven ? 1.5 : 1,
        Paint()..color = Colors.white.withValues(alpha: pulse * glowOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(_FleetFlowBackgroundPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.glowOpacity != glowOpacity;
}

class _FleetFlowRoutePainter extends CustomPainter {
  final double phase;
  final double repereProgression;

  const _FleetFlowRoutePainter({
    required this.phase,
    required this.repereProgression,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final centre = Offset(size.width * 0.5, size.height * 0.53);
    final rayonX = size.width * 0.46;
    final rayonY = math.min(size.height * 0.34, size.width * 0.30);
    final rayonInterieurX = rayonX * 0.55;
    final rayonInterieurY = rayonY * 0.48;

    final contourExterieur = _ellipse(
      Rect.fromCenter(center: centre, width: rayonX * 2, height: rayonY * 2),
    );
    final contourInterieur = _ellipse(
      Rect.fromCenter(
        center: centre,
        width: rayonInterieurX * 2,
        height: rayonInterieurY * 2,
      ),
    );
    final route = Path.combine(
      PathOperation.difference,
      contourExterieur,
      contourInterieur,
    );

    canvas.save();
    canvas.translate(0, rayonY * 0.15);
    canvas.drawPath(
      route,
      Paint()
        ..color = _bleuNuit.withValues(alpha: 0.88)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();

    canvas.drawPath(
      route,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = _bleuElectrique.withValues(alpha: 0.22),
    );
    final routePeinte = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_bleuElectrique, Color(0xFF14213D), _bleuElectrique],
        stops: [0, 0.52, 1],
      ).createShader(Offset.zero & size);
    canvas.drawPath(route, routePeinte);

    final bordExterieur = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _bleuElectrique.withValues(alpha: 0.94);
    canvas.drawPath(contourExterieur, bordExterieur);
    canvas.drawPath(
      contourInterieur,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.3),
    );

    final rayonPisteX = (rayonX + rayonInterieurX) / 2;
    final rayonPisteY = (rayonY + rayonInterieurY) / 2;
    final piste = _ellipse(
      Rect.fromCenter(
        center: centre,
        width: rayonPisteX * 2,
        height: rayonPisteY * 2,
      ),
    );
    final metriques = piste.computeMetrics().iterator;
    if (!metriques.moveNext()) return;
    final metrique = metriques.current;
    _dessinerPointsDeNavigation(canvas, metrique);

    final deplacement = phase * 0.38;
    final utilitaire = _positionVehicule(
      centre,
      rayonPisteX,
      rayonPisteY,
      3.82 + deplacement,
    );
    final pickUp = _positionVehicule(
      centre,
      rayonPisteX,
      rayonPisteY,
      0.68 + deplacement,
    );
    _dessinerUtilitaire(canvas, utilitaire.position, utilitaire.angle, size);
    _dessinerPickUp(canvas, pickUp.position, pickUp.angle, size);
    _dessinerRepere(canvas, centre, rayonPisteX, rayonPisteY);
  }

  Path _ellipse(Rect bounds) => Path()..addOval(bounds);

  _PositionVehicule _positionVehicule(
    Offset centre,
    double rayonX,
    double rayonY,
    double angle,
  ) {
    return _PositionVehicule(
      Offset(
        centre.dx + rayonX * math.cos(angle),
        centre.dy + rayonY * math.sin(angle),
      ),
      math.atan2(rayonY * math.cos(angle), -rayonX * math.sin(angle)),
    );
  }

  void _dessinerPointsDeNavigation(Canvas canvas, PathMetric piste) {
    const nombrePoints = 46;
    for (var index = 0; index < nombrePoints; index++) {
      final distance =
          ((index / nombrePoints) + phase * 0.075) % 1 * piste.length;
      final tangente = piste.getTangentForOffset(distance)!;
      final point = tangente.position;
      final lumiere =
          0.3 +
          0.58 * (0.5 + 0.5 * math.sin(index * 0.6 - phase * math.pi * 2));
      final direction = tangente.vector;
      final extremite = point + direction * 3.1;
      final depart = point - direction * 3.1;
      canvas.drawLine(
        depart,
        extremite,
        Paint()
          ..color = Colors.white.withValues(alpha: lumiere * 0.55)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        point,
        index % 4 == 0 ? 1.6 : 1.1,
        Paint()..color = Colors.white.withValues(alpha: lumiere),
      );
    }
  }

  void _dessinerUtilitaire(
    Canvas canvas,
    Offset position,
    double angle,
    Size size,
  ) {
    final echelle = (size.width / 390).clamp(0.72, 1.05);
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);
    canvas.scale(echelle);
    _dessinerOmbreVehicule(canvas);

    final caisse = Path()
      ..moveTo(-37, 3)
      ..lineTo(17, 3)
      ..lineTo(34, 10)
      ..lineTo(31, 21)
      ..lineTo(-34, 21)
      ..close();
    canvas.drawShadow(caisse, _bleuNuit.withValues(alpha: 0.75), 4, false);
    canvas.drawPath(caisse, Paint()..color = Colors.white);
    canvas.drawPath(
      caisse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = _bleuNuit.withValues(alpha: 0.3),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-33, 15)
        ..lineTo(29, 15)
        ..lineTo(31, 20)
        ..lineTo(-32, 20)
        ..close(),
      Paint()..color = _bleuNuit.withValues(alpha: 0.1),
    );

    final cellule = Path()
      ..moveTo(-28, -13)
      ..lineTo(2, -13)
      ..lineTo(2, 4)
      ..lineTo(-29, 4)
      ..close();
    canvas.drawPath(cellule, Paint()..color = Colors.white);

    final toitCabine = Path()
      ..moveTo(2, -13)
      ..lineTo(13, -10)
      ..lineTo(24, 3)
      ..lineTo(2, 3)
      ..close();
    canvas.drawPath(toitCabine, Paint()..color = Colors.white);
    canvas.drawPath(
      toitCabine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _bleuNuit.withValues(alpha: 0.25),
    );

    final fenetre = Path()
      ..moveTo(5, -10)
      ..lineTo(12, -8)
      ..lineTo(20, 1)
      ..lineTo(5, 1)
      ..close();
    canvas.drawPath(fenetre, Paint()..color = _bleuNuit);
    canvas.drawLine(
      const Offset(-25, -9),
      const Offset(-2, -9),
      Paint()
        ..color = _bleuNuit.withValues(alpha: 0.34)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      const Offset(-1, 4),
      const Offset(-1, 19),
      Paint()
        ..color = _bleuNuit.withValues(alpha: 0.2)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      const Offset(-26, 1),
      const Offset(-4, 1),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 1,
    );
    _dessinerRoues(canvas, -20, 19, 17, 19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 10, 4, 3),
        const Radius.circular(1.5),
      ),
      Paint()..color = _vertFleet,
    );
    canvas.restore();
  }

  void _dessinerPickUp(
    Canvas canvas,
    Offset position,
    double angle,
    Size size,
  ) {
    final echelle = (size.width / 390).clamp(0.72, 1.05);
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);
    canvas.scale(echelle);
    _dessinerOmbreVehicule(canvas);

    final chassis = Path()
      ..moveTo(-35, 4)
      ..lineTo(26, 4)
      ..lineTo(35, 10)
      ..lineTo(32, 21)
      ..lineTo(-33, 21)
      ..close();
    canvas.drawShadow(chassis, _bleuNuit.withValues(alpha: 0.8), 4, false);
    canvas.drawPath(chassis, Paint()..color = _bleuElectrique);
    canvas.drawPath(
      chassis,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = _bleuNuit.withValues(alpha: 0.42),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-32, 15)
        ..lineTo(30, 15)
        ..lineTo(32, 20)
        ..lineTo(-31, 20)
        ..close(),
      Paint()..color = _bleuNuit.withValues(alpha: 0.18),
    );

    final benne = Path()
      ..moveTo(-30, -8)
      ..lineTo(-9, -8)
      ..lineTo(-5, 4)
      ..lineTo(-30, 4)
      ..close();
    canvas.drawPath(
      benne,
      Paint()
        ..color = _bleuElectrique
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      benne,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final cabine = Path()
      ..moveTo(-8, -14)
      ..lineTo(12, -14)
      ..lineTo(24, 3)
      ..lineTo(-5, 3)
      ..close();
    canvas.drawPath(cabine, Paint()..color = _bleuElectrique);
    canvas.drawPath(
      cabine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _bleuNuit.withValues(alpha: 0.38),
    );
    final vitre = Path()
      ..moveTo(-4, -11)
      ..lineTo(10, -11)
      ..lineTo(19, 0)
      ..lineTo(-2, 0)
      ..close();
    canvas.drawPath(vitre, Paint()..color = _bleuNuit.withValues(alpha: 0.88));
    canvas.drawLine(
      const Offset(-30, 6),
      const Offset(28, 6),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      const Offset(-2, -9),
      const Offset(9, -9),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );
    _dessinerRoues(canvas, -20, 19, 18, 19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 10, 4, 3),
        const Radius.circular(1.5),
      ),
      Paint()..color = _vertFleet,
    );
    canvas.restore();
  }

  void _dessinerOmbreVehicule(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 22), width: 76, height: 17),
      Paint()
        ..color = _bleuNuit.withValues(alpha: 0.58)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(1, 19), width: 65, height: 10),
      Paint()
        ..color = _bleuElectrique.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  void _dessinerRoues(
    Canvas canvas,
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    for (final centre in [Offset(x1, y1), Offset(x2, y2)]) {
      canvas.drawCircle(centre, 6.7, Paint()..color = _bleuNuit);
      canvas.drawCircle(
        centre,
        3.1,
        Paint()..color = _bleuElectrique.withValues(alpha: 0.72),
      );
      canvas.drawCircle(
        centre,
        1.5,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  void _dessinerRepere(
    Canvas canvas,
    Offset centre,
    double rayonX,
    double rayonY,
  ) {
    final pulsation = 0.5 + 0.5 * math.sin(phase * math.pi * 2);
    final x = centre.dx + rayonX * 0.48;
    final baseY = centre.dy - rayonY * 0.82;
    final y = baseY - 18 * (1 - repereProgression) + 2.5 * pulsation;
    final base = Offset(x, y + 22);
    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = _bleuElectrique.withValues(alpha: 0.22 + 0.3 * pulsation);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, baseY + 9),
        width: 31 + pulsation * 9,
        height: 10 + pulsation * 3,
      ),
      pulsePaint,
    );

    final pin = Path()
      ..moveTo(x, y + 22)
      ..cubicTo(x - 3, y + 14, x - 14, y + 3, x - 14, y - 7)
      ..cubicTo(x - 14, y - 25, x + 14, y - 25, x + 14, y - 7)
      ..cubicTo(x + 14, y + 3, x + 3, y + 14, x, y + 22)
      ..close();
    canvas.drawShadow(pin, _bleuNuit, 5, false);
    canvas.drawPath(pin, Paint()..color = _bleuElectrique);
    canvas.drawPath(
      pin,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.82),
    );
    canvas.drawCircle(Offset(x, y - 7), 4.2, Paint()..color = Colors.white);

    for (var index = 0; index < 5; index++) {
      final t = index / 5;
      final point = Offset(
        base.dx + (centre.dx - rayonX * 0.12 - base.dx) * t,
        base.dy + (centre.dy - rayonY * 0.58 - base.dy) * t,
      );
      canvas.drawCircle(
        point,
        1.3,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.2 + 0.75 * ((phase + t) % 1)) * repereProgression,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_FleetFlowRoutePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.repereProgression != repereProgression;
}

class _PositionVehicule {
  final Offset position;
  final double angle;

  const _PositionVehicule(this.position, this.angle);
}
