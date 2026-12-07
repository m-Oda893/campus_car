import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_trajet.dart';
import '../utilitaires/caution.dart';

class EcranDetailsTrajet extends StatefulWidget {
  final Map<String, dynamic> trajet;
  // true si on vient de la recherche (on peut réserver),
  // false si on vient de "Mes trajets" (c'est mon propre trajet)
  final bool peutReserver;

  const EcranDetailsTrajet({
    super.key,
    required this.trajet,
    required this.peutReserver,
  });

  @override
  State<EcranDetailsTrajet> createState() => _EcranDetailsTrajetState();
}

class _EcranDetailsTrajetState extends State<EcranDetailsTrajet> {
  bool _envoiEnCours = false;

  Future<void> _reserver() async {
    if (!await assurerCaution(context)) return;
    setState(() {
      _envoiEnCours = true;
    });
    try {
      // widget.trajet = le trajet reçu par cet écran
      await ApiService.reserver(widget.trajet['id']);
      if (!mounted) return;
      // On ferme l'écran et on renvoie "true" : la demande est partie
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      // On enlève le préfixe "Exception: " pour un message propre
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      setState(() {
        _envoiEnCours = false;
      });
    }
  }

  // Prévient le passager si le chauffeur a des annulations tardives
  Widget _alerteAnnulations() {
    if (!widget.peutReserver) return const SizedBox.shrink();
    final chauffeur = widget.trajet['chauffeur'] as Map<String, dynamic>?;
    final n = (chauffeur?['annulations_tardives'] ?? 0) as int;
    if (n == 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              n == 1
                  ? 'Ce chauffeur a 1 annulation tardive.'
                  : 'Ce chauffeur a $n annulations tardives.',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bleuNuit = Color(0xFF1E3A5F);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: bleuNuit,
        foregroundColor: Colors.white,
        title: const Text('Détails du trajet'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          CarteTrajet(trajet: widget.trajet, afficherBouton: false),
          _alerteAnnulations(),
          if (widget.peutReserver)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE3E9F4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: bleuNuit, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ta demande sera envoyée au chauffeur. '
                          'Tu pourras le contacter une fois qu\'elle sera confirmée.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      // Le bouton collé en bas, seulement si on peut réserver
      bottomNavigationBar: widget.peutReserver
          ? SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            onPressed: _envoiEnCours ? null : _reserver,
            style: ElevatedButton.styleFrom(
              backgroundColor: bleuNuit,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: _envoiEnCours
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
                : const Text('Réserver ma place'),
          ),
        ),
      )
          : null,
    );
  }
}