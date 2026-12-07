import 'package:flutter/material.dart';
import 'carte_reservation.dart'; // kBleuCampus

// Bande bleue commune aux écrans Profil, Mes trajets et Réservations
class EnteteCampus extends StatelessWidget {
  final String titre;
  final Widget? contenu; // facultatif : placé sous le titre (ex : photo + nom)

  const EnteteCampus({super.key, required this.titre, this.contenu});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // On laisse la place de la barre d'état du téléphone
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 20),
      decoration: BoxDecoration(
        color: kBleuCampus,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600)),
          if (contenu != null) ...[
            const SizedBox(height: 16),
            contenu!,
          ],
        ],
      ),
    );
  }
}