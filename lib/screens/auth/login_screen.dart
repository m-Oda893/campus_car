import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utilitaires/validateurs.dart';
import '../../services/api_service.dart';
import '../ecran_principal.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifiantController = TextEditingController();
  final _motDePasseController = TextEditingController();
  bool _masquerMotDePasse = true;
  bool _chargement = false;

  @override
  void dispose() {
    _identifiantController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);

    var identifiant = _identifiantController.text.replaceAll(RegExp(r'\D'), '');
    if (identifiant.startsWith('221') && identifiant.length == 12) {
      identifiant = identifiant.substring(3);
    }
    final motDePasse = _motDePasseController.text;

    try {
      // Envoie l'identifiant et le mot de passe à Django.
      // Si ça réussit, ApiService enregistre le token tout seul.
      await ApiService.connexion(identifiant, motDePasse);

      // Sécurité : si l'écran a disparu pendant l'attente, on s'arrête
      if (!mounted) return;

      // On va à l'accueil ET on efface les écrans précédents
      // (welcome, login) : le bouton "retour" ne ramène pas à la connexion
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const EcranPrincipal()),
            (route) => false, // "false" = on ne garde aucun ancien écran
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1E3A5F),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  'Content de te revoir',
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A5F),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                                    'Connecte-toi avec ton numéro de téléphone et ton mot de passe.',
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF6B7280)),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _identifiantController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  validator: (v) {
                    var n = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    if (n.startsWith('221') && n.length == 12) {
                      n = n.substring(3);
                    }
                    return RegExp(r'^7\d{8}$').hasMatch(n)
                        ? null
                        : '9 chiffres commençant par 7';
                  },
                  decoration: InputDecoration(
                    labelText: 'Numéro de téléphone',
                    hintText: '77 123 45 67',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _motDePasseController,
                  obscureText: _masquerMotDePasse,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _seConnecter(),
                  validator: Validateurs.motDePasse,
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixIcon: IconButton(
                      icon: Icon(_masquerMotDePasse ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _masquerMotDePasse = !_masquerMotDePasse),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _seConnecter,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _chargement
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : Text(
                      'Se connecter',
                      style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}