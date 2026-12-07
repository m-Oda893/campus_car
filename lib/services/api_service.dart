import 'dart:convert';
import 'dart:io';


import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/zone.dart';


class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  //  ADRESSE IP DE L'ORDINATEUR A VERIFIER
  //static const String baseUrl = 'http://192.168.1.10:8000/api';
   //static const String baseUrl = 'http://172.20.10.2:8000/api';
  // Téléphone en USB avec : adb reverse tcp:8000 tcp:8000
 static const String baseUrl = 'http://127.0.0.1:8000/api';

  // =====================================================
  // 1. SESSION (token enregistré sur le téléphone)
  // =====================================================

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<bool> estConnecte() async => (await getToken()) != null;

  static Future<void> deconnexion() async {
    // 1. On prévient le serveur pour qu'il supprime le token.
    //    Si le réseau est coupé, on se déconnecte quand même en local.
    try {
      await _appelAuthentifie('POST', '/deconnexion/');
    } catch (_) {}
    // 2. On efface la session sur le téléphone
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('utilisateur');
  }

  static Future<void> _sauvegarderSession(Map<String, dynamic> corps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', corps['token'] as String);
    await prefs.setString('utilisateur', jsonEncode(corps['utilisateur']));
  }

  // =====================================================
  // 2. AUTHENTIFICATION (appels sans token)
  // =====================================================

  // Inscription : on envoie les champs texte + la photo
  static Future<Map<String, dynamic>> inscription(
      Map<String, String> donnees, {
        File? photo,
      }) async {
    try {
      final requete =
      http.MultipartRequest('POST', Uri.parse('$baseUrl/inscription/'));
      requete.fields.addAll(donnees);
      if (photo != null) {
        requete.files
            .add(await http.MultipartFile.fromPath('photo', photo.path));
      }
      final flux = await requete.send().timeout(const Duration(seconds: 30));
      final reponse = await http.Response.fromStream(flux);
      return await _traiterReponseConnexion(reponse);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.');
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie ta connexion.');
    }
  }

  // Connexion : simple envoi JSON
  static Future<Map<String, dynamic>> connexion(
      String login, String password) async {
    try {
      final reponse = await http
          .post(
        Uri.parse('$baseUrl/connexion/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'login': login, 'password': password}),
      )
          .timeout(const Duration(seconds: 15));
      return await _traiterReponseConnexion(reponse);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.');
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie ta connexion.');
    }
  }

  // =====================================================
  // 3. TRAJETS (appels avec token)
  // =====================================================

  // Les trajets que JE propose (côté chauffeur)
  static Future<List<dynamic>> mesTrajets() async {
    final donnees = await _appelAuthentifie('GET', '/trajets/mes-trajets/');
    return donnees as List<dynamic>;
  }

  // Publier un nouveau trajet
  static Future<void> creerTrajet(Map<String, dynamic> donnees) async {
    await _appelAuthentifie('POST', '/trajets/', corps: donnees );
  }

  // Chercher des trajets. Tous les filtres sont facultatifs.
  static Future<List<dynamic>> rechercherTrajets({
    String? depart,
    String? arrivee,
    String? date, // format "2026-10-25"
    String? heure, // format "08:30"
    double? departLat,
    double? departLng,
    double? arriveeLat,
    double? arriveeLng,
  }) async {
    // On ne met dans l'URL que les filtres réellement remplis
    final params = <String, String>{};
    if (depart != null && depart.isNotEmpty) params['depart'] = depart;
    if (arrivee != null && arrivee.isNotEmpty) params['arrivee'] = arrivee;
    if (date != null) params['date'] = date;
    if (heure != null) params['heure'] = heure;
    if (departLat != null && departLng != null) {
      params['depart_lat'] = '$departLat';
      params['depart_lng'] = '$departLng';
    }
    if (arriveeLat != null && arriveeLng != null) {
      params['arrivee_lat'] = '$arriveeLat';
      params['arrivee_lng'] = '$arriveeLng';
    }



    final donnees = await _appelAuthentifie(
      'GET',
      '/trajets/recherche/',
      params: params,
    );
    return donnees as List<dynamic>;
  }

  // Le chauffeur annule l'un de ses trajets
  static Future<void> annulerTrajet(int id) async {
    await _appelAuthentifie('POST', '/trajets/$id/annuler/');
  }

  // Le chauffeur termine l'un de ses trajets
  static Future<void> terminerTrajet(int id) async {
    await _appelAuthentifie('POST', '/trajets/$id/terminer/');
  }

  // Le chauffeur modifie l'un de ses trajets (seulement les champs envoyés)
  static Future<void> modifierTrajet(int id, Map<String, dynamic> donnees) async {
    await _appelAuthentifie('PATCH', '/trajets/$id/modifier/', corps: donnees);
  }

  // =====================================================
  // 4. RÉSERVATIONS (appels avec token)
  // =====================================================

  // Envoyer une demande de réservation (côté passager)
  static Future<void> reserver(int trajetId) async {
    await _appelAuthentifie('POST', '/reservations/',
        corps: {'trajet': trajetId});
  }

  // Les réservations que J'AI faites (côté passager)
  static Future<List<dynamic>> mesReservations() async {
    final donnees =
    await _appelAuthentifie('GET', '/reservations/mes-reservations/');
    return donnees as List<dynamic>;
  }

  // Les demandes reçues sur MES trajets (côté chauffeur)
  static Future<List<dynamic>> reservationsRecues() async {
    final donnees = await _appelAuthentifie('GET', '/reservations/recues/');
    return donnees as List<dynamic>;
  }

  // Le chauffeur accepte une demande. Le serveur renvoie la réservation à jour,
  // avec le téléphone du passager (champ "contact")
  static Future<Map<String, dynamic>> validerReservation(int id) async {
    final donnees =
    await _appelAuthentifie('POST', '/reservations/$id/valider/');
    return donnees as Map<String, dynamic>;
  }

  static Future<void> refuserReservation(int id) async {
    await _appelAuthentifie('POST', '/reservations/$id/refuser/');
  }

  // Le passager annule sa réservation
  
static Future<Map<String, dynamic>> annulerReservation(int id) async {
  final donnees = await _appelAuthentifie(
    'POST',
    '/reservations/$id/annuler/',
  );
  return donnees as Map<String, dynamic>;
}


  // Le passager note le chauffeur (note de 1 à 5, commentaire facultatif)
  static Future<void> noterReservation(
      int id, int note, String commentaire) async {
    await _appelAuthentifie('POST', '/reservations/$id/noter/',
        corps: {'note': note, 'commentaire': commentaire});
  }



  // ---- Paiements (simulés) ----

  // La caution est-elle payée ? Renvoie {caution_payee: bool, montant: int}
  static Future<Map<String, dynamic>> etatCaution() async {
    final donnees = await _appelAuthentifie('GET', '/paiements/caution/');
    return donnees as Map<String, dynamic>;
  }

  // Payer la caution (une seule fois). Le serveur renvoie le paiement,
  // avec id_transaction
  static Future<Map<String, dynamic>> payerCaution(
      String plateforme) async {
    final donnees = await _appelAuthentifie('POST', '/paiements/caution/',
        corps: {'plateforme': plateforme});
    return donnees as Map<String, dynamic>;
  }

  // Le passager paie une réservation confirmée dont le trajet est terminé
  static Future<Map<String, dynamic>> payerReservation(
      int id, String plateforme) async {
    final donnees = await _appelAuthentifie('POST', '/reservations/$id/payer/',
        corps: {'plateforme': plateforme});
    return donnees as Map<String, dynamic>;
  }


//----SIGNALEMENTS----//
  static Future<void> signaler(
      int reservationId, String motif, String description) async {
    await _appelAuthentifie('POST', '/signalements/', corps: {
      'reservation': reservationId,
      'motif': motif,
      'description': description,
    });
  }



  // =====================================================
  // PROFIL (appel avec token)
  // =====================================================

  // Mon profil complet + mes rôles (le serveur renvoie toujours
  // celui de la personne connectée, grâce au token)
  static Future<Map<String, dynamic>> monProfil() async {
    final donnees = await _appelAuthentifie('GET', '/profil/');
    return donnees as Map<String, dynamic>;
  }


  // Modifier mon profil : texte (prénom, nom, téléphone) + photo facultative.
  // Le serveur renvoie le profil complet à jour.
  static Future<Map<String, dynamic>> modifierProfil(
      Map<String, String> champs, {
        File? photo,
      }) async {
    try {
      final token = await getToken();
      final requete =
      http.MultipartRequest('PATCH', Uri.parse('$baseUrl/profil/'));
      requete.headers['Authorization'] = 'Token $token';
      requete.fields.addAll(champs);
      if (photo != null) {
        requete.files
            .add(await http.MultipartFile.fromPath('photo', photo.path));
      }
      final flux = await requete.send().timeout(const Duration(seconds: 30));
      final reponse = await http.Response.fromStream(flux);

      final texte = utf8.decode(reponse.bodyBytes);
      final donnees = texte.isEmpty ? null : jsonDecode(texte);

      if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
        // On met aussi à jour la copie gardée sur le téléphone,
        // sinon elle resterait avec l'ancien nom ou l'ancienne photo
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('utilisateur', jsonEncode(donnees));
        return donnees as Map<String, dynamic>;
      }
      throw ApiException(_messageErreur(donnees));
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.');
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie ta connexion.');
    }
  }



  // ===== PERMIS DU CHAUFFEUR =====
  static Future<Map<String, dynamic>> monPermis() async {
    final donnees = await _appelAuthentifie('GET', '/profil/permis/');
    return donnees as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> envoyerPermis(
      String numero, File photo) async {
    try {
      final token = await getToken();
      final requete = http.MultipartRequest(
          'POST', Uri.parse('$baseUrl/profil/permis/'));
      requete.headers['Authorization'] = 'Token $token';
      requete.fields['numero_permis'] = numero;
      requete.files.add(
          await http.MultipartFile.fromPath('photo_permis', photo.path));
      final flux = await requete.send().timeout(const Duration(seconds: 30));
      final reponse = await http.Response.fromStream(flux);

      final texte = utf8.decode(reponse.bodyBytes);
      final donnees = texte.isEmpty ? null : jsonDecode(texte);
      if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
        return donnees as Map<String, dynamic>;
      }
      throw ApiException(_messageErreur(donnees));
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.');
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie ta connexion.');
    }
  }



  // =====================================================
  // NOTIFICATIONS (appels avec token)
  // =====================================================

  static Future<List<dynamic>> mesNotifications() async {
    final donnees = await _appelAuthentifie('GET', '/notifications/');
    return donnees as List<dynamic>;
  }

  static Future<int> nombreNotificationsNonLues() async {
    final donnees = await _appelAuthentifie('GET', '/notifications/non-lues/');
    return (donnees as Map<String, dynamic>)['non_lues'] as int;
  }

  static Future<void> marquerNotificationLue(int id) async {
    await _appelAuthentifie('POST', '/notifications/$id/lue/');
  }

  static Future<void> toutMarquerLu() async {
    await _appelAuthentifie('POST', '/notifications/tout-lire/');
  }




  // =====================================================
  // VOITURES (appels avec token)
  // =====================================================

  // Mes voitures (seulement les miennes, le serveur filtre)
  static Future<List<dynamic>> mesVoitures() async {
    final donnees = await _appelAuthentifie('GET', '/voitures/');
    return donnees as List<dynamic>;
  }

  // Enregistrer une nouvelle voiture
  static Future<void> ajouterVoiture(Map<String, dynamic> donnees) async {
    await _appelAuthentifie('POST', '/voitures/', corps: donnees);
  }




  // =====================================================
  // ZONES (appel avec token)
  // =====================================================

  // Les lieux connus (nom + alias), pour l'autocomplétion
  static Future<List<Zone>> zones() async {
    final donnees = await _appelAuthentifie('GET', '/zones/');
    return (donnees as List<dynamic>)
        .map((e) => Zone.fromJson(e as Map<String, dynamic>))
        .toList();
  }




  // =====================================================
  // 5. OUTILS INTERNES
  // =====================================================

  // Pour la connexion et l'inscription : en cas de succès, on garde la session
  static Future<Map<String, dynamic>> _traiterReponseConnexion(
      http.Response reponse) async {
    final corps =
    jsonDecode(utf8.decode(reponse.bodyBytes)) as Map<String, dynamic>;

    if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
      await _sauvegarderSession(corps);
      return corps;
    }
    throw ApiException(_messageErreur(corps));
  }

  // Pour tous les appels qui demandent d'être connecté.
  // Elle ajoute le token, limite l'attente à 15 secondes et transforme
  // toutes les erreurs en ApiException avec un message lisible.
  static Future<dynamic> _appelAuthentifie(
      String methode, // 'GET' ou 'POST'
      String chemin, {
        Map<String, String>? params,
        Map<String, dynamic>? corps,
      }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl$chemin').replace(
        queryParameters: (params == null || params.isEmpty) ? null : params,
      );
      final entetes = {
        'Authorization': 'Token $token',
        if (corps != null) 'Content-Type': 'application/json',
      };

      final http.Response reponse;
      if (methode == 'GET') {
        reponse = await http
            .get(uri, headers: entetes)
            .timeout(const Duration(seconds: 15));
      } else if (methode == 'PATCH') {
        reponse = await http
            .patch(
          uri,
          headers: entetes,
          body: corps == null ? null : jsonEncode(corps),
        )
            .timeout(const Duration(seconds: 15));
      } else {
        reponse = await http
            .post(
          uri,
          headers: entetes,
          body: corps == null ? null : jsonEncode(corps),
        )
            .timeout(const Duration(seconds: 15));
      }

      final texte = utf8.decode(reponse.bodyBytes);
      final donnees = texte.isEmpty ? null : jsonDecode(texte);

      if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
        return donnees;
      }
      throw ApiException(_messageErreur(donnees));
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.');
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie ta connexion.');
    }
  }

  // Extrait un message lisible de la réponse d'erreur de Django
  static String _messageErreur(dynamic corps) {
    if (corps is Map) {
      if (corps['detail'] != null) return corps['detail'].toString();
      return corps.values
          .map((v) => v is List ? v.join(' ') : v.toString())
          .join('\n');
    }
    return 'Une erreur est survenue.';
  }
}


