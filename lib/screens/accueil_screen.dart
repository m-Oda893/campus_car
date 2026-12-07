import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart'; // pour ApiService.deconnexion()
import 'auth/welcome_screen.dart';     // l'écran où on retourne après la déconnexion

// StatelessWidget = un écran qui n'a pas besoin de changer tout seul
class AccueilScreen extends StatelessWidget {
  const AccueilScreen({super.key});

  // Déconnecte la personne et retourne à l'écran welcome
  Future<void> _deconnexion(BuildContext context) async {
    // Supprime le token et l'utilisateur enregistrés dans le téléphone
    await ApiService.deconnexion();

    // Sécurité : si l'écran a disparu pendant l'attente, on s'arrête
    if (!context.mounted) return;

    // On va à welcome ET on efface tous les écrans précédents
    // (le bouton "retour" ne ramènera donc pas à l'accueil)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  // build = la méthode qui dessine l'écran
  @override
  Widget build(BuildContext context) {
    // Scaffold = le squelette d'un écran (barre du haut + contenu)
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA), // fond blanc cassé

      // La barre du haut
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A5F), // bleu nuit
        foregroundColor: Colors.white,
        title: Text('CampusCar',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        actions: [
          // Bouton de déconnexion, à droite de la barre
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: () => _deconnexion(context), // au clic, on déconnecte
          ),
        ],
      ),

      // Le contenu : un simple texte au centre, pour l'instant
      body: Center(
        child: Text('Bienvenue sur CampusCar',
            style: GoogleFonts.inter(fontSize: 18)),
      ),
    );
  }
}