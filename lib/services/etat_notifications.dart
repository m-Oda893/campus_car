import 'package:flutter/foundation.dart';
import 'api_service.dart';

// Compteur de notifications non lues, partagé par toutes les cloches de l'appli
class EtatNotifications {
  static final ValueNotifier<int> nonLues = ValueNotifier<int>(0);

  static Future<void> rafraichir() async {
    try {
      nonLues.value = await ApiService.nombreNotificationsNonLues();
    } catch (_) {
      // Erreur réseau : on garde l'ancien chiffre, sans déranger l'utilisateur
    }
  }
}