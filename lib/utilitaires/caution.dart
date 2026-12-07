import 'package:flutter/material.dart';
import '../screens/ecran_paiement.dart';
import '../services/api_service.dart';

/// Renvoie true si la caution est payée (ou vient de l'être).
Future<bool> assurerCaution(BuildContext context) async {
  try {
    final etat = await ApiService.etatCaution();
    if (etat['caution_payee'] == true) return true;
    if (!context.mounted) return false;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EcranPaiement(
          titre: 'Caution',
          description:
          'Une caution est demandée une seule fois, avant ta première réservation ou publication de trajet.',
          montant: (etat['montant'] as num).round(),
          onPayer: (plateforme) => ApiService.payerCaution(plateforme),
        ),
      ),
    );

    final apres = await ApiService.etatCaution();
    return apres['caution_payee'] == true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
    return false;
  }
}