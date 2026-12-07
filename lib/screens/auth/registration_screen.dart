import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utilitaires/validateurs.dart';
import 'steps/step1_infos.dart';
import 'steps/step2_communaute.dart';
import 'steps/step3_profil.dart';
import 'steps/step4_motdepasse.dart';
import '../../services/api_service.dart';
import 'inscription_reussie_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  static const int _totalSteps = 4;
  bool _showErrors = false;
  bool _chargement = false; //sert à bloquer le bouton pendant l'envoi, pour éviter un double clic

  final _prenomController = TextEditingController();
  final _nomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateNaissanceController = TextEditingController();
  String? _typePersonnel;
  final _identifiantController = TextEditingController();
  final _mailInstitutionnelController = TextEditingController();
  File? _profileImage;
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();

  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(duration: const Duration(milliseconds: 400), vsync: this);
    _shakeAnimation = CurvedAnimation(parent: _shakeController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _prenomController.dispose();
    _nomController.dispose();
    _telephoneController.dispose();
    _dateNaissanceController.dispose();
    _identifiantController.dispose();
    _mailInstitutionnelController.dispose();
    _motDePasseController.dispose();
    _confirmationController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _prenomController.text.trim().isNotEmpty &&
            _nomController.text.trim().isNotEmpty &&
            _telephoneController.text.trim().isNotEmpty &&
            _dateNaissanceController.text.trim().isNotEmpty;
      case 1:
        final identifiant = _identifiantController.text.trim();
        final mail = _mailInstitutionnelController.text.trim();

        // Il faut au moins un des deux, et celui qui est rempli doit avoir le bon format
        if (_typePersonnel == null) return false;
        if (identifiant.isEmpty && mail.isEmpty) return false;
        if (identifiant.isNotEmpty && Validateurs.numeroCarte(identifiant) != null) return false;
        if (mail.isNotEmpty && Validateurs.emailInstitutionnel(mail) != null) return false;
        return true;
      case 2:
        return _profileImage != null;
      case 3:
        return Validateurs.motDePasseCreation(_motDePasseController.text) == null &&
            Validateurs.confirmationMotDePasse(_confirmationController.text, _motDePasseController.text) == null;
      default:
        return true;
    }
  }

  void _goToNextStep() {
    if (!_validateCurrentStep()) {
      setState(() => _showErrors = true);
      _shakeController.forward(from: 0);
      return;
    }
    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _showErrors = false;
        _currentStep++;
      });
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      _soumettre();
    }
  }

  //
  Future<void> _soumettre() async {
    setState(() => _chargement = true);

    final identifiant = Validateurs.normaliserIdentifiant(_identifiantController.text);
    final mail = Validateurs.normaliserIdentifiant(_mailInstitutionnelController.text);

    final donnees = <String, String>{
      'first_name': _prenomController.text.trim(),
      'last_name': _nomController.text.trim(),
      'telephone': _telephoneController.text.trim(),
      'date_naissance': _dateEnFormatServeur(_dateNaissanceController.text),
      'est_personnel': (_typePersonnel == 'Personnel').toString(),
      'password': _motDePasseController.text,
      if (identifiant.isNotEmpty) 'identifiant': identifiant,
      if (mail.isNotEmpty) 'email': mail,
    };

    try {
      await ApiService.inscription(donnees, photo: _profileImage);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const InscriptionReussieScreen()),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }


  // Transforme "9 avril 2004" en "2004-04-09", le format du serveur
  String _dateEnFormatServeur(String texte) {
    const mois = {
      'janvier': 1, 'février': 2, 'fevrier': 2, 'mars': 3, 'avril': 4,
      'mai': 5, 'juin': 6, 'juillet': 7, 'août': 8, 'aout': 8,
      'septembre': 9, 'octobre': 10, 'novembre': 11,
      'décembre': 12, 'decembre': 12,
    };
    final p = texte.trim().toLowerCase().split(RegExp(r'\s+'));
    if (p.length == 3 && mois.containsKey(p[1])) {
      final m = mois[p[1]]!.toString().padLeft(2, '0');
      return '${p[2]}-$m-${p[0].padLeft(2, '0')}';
    }
    return texte.trim();
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() {
        _showErrors = false;
        _currentStep--;
      });
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _StepProgressBar(currentStep: _currentStep, totalSteps: _totalSteps),
              const SizedBox(height: 24),
              Expanded(
                child: AnimatedBuilder(
                  animation: _shakeAnimation,
                  builder: (context, child) {
                    final offset = sin(_shakeAnimation.value * pi * 6) * 10 * (1 - _shakeAnimation.value);
                    return Transform.translate(offset: Offset(offset, 0), child: child);
                  },
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) => setState(() {
                      _currentStep = index;
                      _showErrors = false;
                    }),
                    children: [
                      Step1Infos(
                        prenomController: _prenomController,
                        nomController: _nomController,
                        telephoneController: _telephoneController,
                        dateNaissanceController: _dateNaissanceController,
                        showErrors: _showErrors,
                      ),
                      Step2Communaute(
                        typePersonnel: _typePersonnel,
                        onTypeChanged: (value) => setState(() => _typePersonnel = value),
                        identifiantController: _identifiantController,
                        mailInstitutionnelController: _mailInstitutionnelController,
                        showErrors: _showErrors,
                      ),
                      Step3Profil(
                        profileImage: _profileImage,
                        onImageSelected: (file) => setState(() => _profileImage = file),
                        showErrors: _showErrors,
                      ),
                      Step4Motdepasse(
                        motDePasseController: _motDePasseController,
                        confirmationController: _confirmationController,
                        showErrors: _showErrors,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _goToPreviousStep,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF1E3A5F)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('Retour', style: GoogleFonts.inter(color: const Color(0xFF1E3A5F), fontWeight: FontWeight.w600)),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _chargement ? null : _goToNextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        _currentStep == _totalSteps - 1 ? 'Terminé' : 'Continuer',
                        style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _StepProgressBar({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Étape ${currentStep + 1}/$totalSteps', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280), fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Container(height: 6, width: constraints.maxWidth, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(3))),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  height: 6,
                  width: constraints.maxWidth * ((currentStep + 1) / totalSteps),
                  decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(3)),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}