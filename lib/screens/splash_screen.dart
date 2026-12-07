import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'onboarding_screen.dart';
import 'ecran_principal.dart';
import 'auth/welcome_screen.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _carPosition;
  late Animation<double> _titleOpacity;
  late Animation<double> _lineWidth;
  late Animation<double> _taglineOpacity;

  static const Color navy = Color(0xFF1E3A5F);
  static const Color amber = Color(0xFFF59E0B);
  static const Color gray = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();

    // Un peu plus long qu'avant (2.4s) pour que l'œil suive bien la voiture
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // Traversée gauche -> droite, sur 0% -> 55% du temps.
    // easeOut (au lieu de easeInOut) : la voiture part vite puis ralentit
    // légèrement en fin de course, plus agréable à l'œil qu'une vitesse
    // constante ou une accélération brutale au milieu.
    _carPosition = Tween<double>(
      begin: -0.25,
      end: 1.15,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut), //animation de la voiture
      ),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.6, curve: Curves.easeOut),
      ),
    );

    _lineWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.78, curve: Curves.easeInOut),
      ),
    );

    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();

    // On attend que le 1er écran soit dessiné et l'image chargée,
    // puis on lance l'animation ET le minuteur
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await precacheImage(
          const AssetImage('assets/images/orangeCar.png'), context);
      if (!mounted) return;
      _controller.forward();
      Future.delayed(const Duration(milliseconds: 3000), _ouvrirBonEcran);
    });
  }

  // Choisit le premier écran selon l'état de la personne
  Future<void> _ouvrirBonEcran() async {
    // Y a-t-il un token enregistré ? (donc déjà connectée)
    final connecte = await ApiService.estConnecte();

    // A-t-elle déjà vu l'onboarding ? (false si jamais enregistré)
    final prefs = await SharedPreferences.getInstance();
    final onboardingVu = prefs.getBool('onboarding_vu') ?? false;

    // Sécurité : si l'écran a disparu pendant l'attente, on s'arrête
    if (!mounted) return;

    // Les 3 cas du parcours
    final Widget destination;
    if (connecte) {
      destination = const EcranPrincipal();      // déjà connectée
    } else if (onboardingVu) {
      destination = const WelcomeScreen();      // déconnectée, onboarding déjà vu
    } else {
      destination = const OnboardingScreen();   // toute première ouverture
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          // Position horizontale actuelle de la voiture, en pixels
          final carLeft = screenWidth * _carPosition.value;
          // La traînée n'est visible que pendant que la voiture roule
          final trailOpacity =
          _carPosition.value > -0.2 && _carPosition.value < 1.0
              ? 1.0
              : 0.0;

          return Stack(
            children: [
              // =========================
              // TRAÎNÉE DE VITESSE (3 traits qui s'estompent)
              // =========================
              Positioned(
                left: carLeft - 60,
                top: MediaQuery.of(context).size.height * 0.42 + 32,
                child: Opacity(
                  opacity: trailOpacity,
                  child: Row(
                    children: [
                      _speedLine(width: 22, opacity: 0.15),
                      const SizedBox(width: 4),
                      _speedLine(width: 16, opacity: 0.3),
                      const SizedBox(width: 4),
                      _speedLine(width: 10, opacity: 0.5),
                    ],
                  ),
                ),
              ),

              // =========================
              // VOITURE
              // =========================
              Positioned(
                left: carLeft,
                top: MediaQuery.of(context).size.height * 0.42,
                child: Image.asset(
                  'assets/images/orangeCar.png',
                  width: 110,
                  height: 65,
                  fit: BoxFit.contain,
                ),
              ),

              // =========================
              // CONTENU DU LOGO
              // =========================
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // CampusCar en deux poids : "Campus" gras, "Car" plus fin
                    Opacity(
                      opacity: _titleOpacity.value,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Campus',
                              style: GoogleFonts.poppins(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: navy,
                              ),
                            ),
                            TextSpan(
                              text: 'Car',
                              style: GoogleFonts.poppins(
                                fontSize: 32,
                                fontWeight: FontWeight.w400,
                                color: navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Ligne orange qui se dessine
                    ClipRect(
                      child: Align(
                        alignment: Alignment.center,
                        widthFactor: _lineWidth.value,
                        child: Container(
                          width: 65,
                          height: 3,
                          decoration: BoxDecoration(
                            color: amber,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Slogan
                    Opacity(
                      opacity: _taglineOpacity.value,
                      child: Text(
                        'Votre réseau de covoiturage universitaire',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 13, color: gray),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Un petit trait de "traînée" derrière la voiture
  Widget _speedLine({required double width, required double opacity}) {
    return Container(
      width: width,
      height: 3,
      decoration: BoxDecoration(
        color: amber.withOpacity(opacity),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}