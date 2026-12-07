   import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'dialogue_notation.dart';
import '../screens/ecran_paiement.dart';

// Palette CampusCar : à remplacer par tes valeurs exactes
const kBleuCampus = Color(0xFF1E3A5F);
const kOrangeCampus = Color(0xFFF59E0B);

class CarteReservation extends StatefulWidget {
  final Map<String, dynamic> reservation;
  final bool coteChauffeur; // true = carte vue par le chauffeur
  final VoidCallback onChange; // recharge la liste après une action

  const CarteReservation({
    super.key,
    required this.reservation,
    required this.coteChauffeur,
    required this.onChange,
  });

  @override
  State<CarteReservation> createState() => _CarteReservationState();
}

class _CarteReservationState extends State<CarteReservation> {
  bool _enCours = false; // évite le double clic pendant un appel API

  // ---------- Petits outils d'affichage ----------

  // Badge : (texte, icône, couleur du texte, couleur du fond)
  (String, IconData, Color, Color) _styleBadge(String statut) {
    switch (statut) {
      case 'confirmee':
        return (
          'Confirmée',
          Icons.check_circle,
          const Color(0xFF1B7F3B),
          const Color(0xFFDDF5E4),
        );
      case 'en_attente':
        return (
          'En attente',
          Icons.schedule,
          const Color(0xFFB26A00),
          const Color(0xFFFFF0D6),
        );
      case 'refusee':
        return (
          'Refusée',
          Icons.cancel,
          const Color(0xFFB42318),
          const Color(0xFFFDE2E2),
        );
      default:
        return (
          'Annulée',
          Icons.block,
          const Color(0xFF5B6675),
          const Color(0xFFE8ECF1),
        );
    }
  }

  // Bandeau d'information sous la carte, selon le statut et le côté
  (IconData, String) _message(String statut, bool trajetAnnule) {
    final chauffeur = widget.coteChauffeur;
    switch (statut) {
      case 'en_attente':
        return (
          Icons.schedule,
          chauffeur
              ? 'Ce passager attend ta réponse.'
              : 'Le chauffeur doit encore confirmer ta demande.',
        );
      case 'confirmee':
        return (
          Icons.info_outline,
          chauffeur
              ? 'Demande acceptée. Contacte le passager pour t\'organiser.'
              : 'Réservation confirmée. Tu peux contacter le chauffeur sur WhatsApp.',
        );
      case 'refusee':
        return (
          Icons.info_outline,
          chauffeur
              ? 'Tu as refusé cette demande.'
              : 'Le chauffeur a refusé ta demande.',
        );
      default:
        if (trajetAnnule) {
          return (
            Icons.info_outline,
            chauffeur
                ? 'Tu as annulé ce trajet.'
                : 'Le chauffeur a annulé ce trajet.',
          );
        }
        return (
          Icons.info_outline,
          chauffeur
              ? 'Le passager a annulé sa réservation.'
              : 'Tu as annulé cette réservation.',
        );
    }
  }

  // "2026-10-25" -> "25/10/2026" (utilisé dans le message WhatsApp)
  String _date(String iso) {
    final p = iso.split('-');
    return '${p[2]}/${p[1]}/${p[0]}';
  }

  // "2026-10-25" -> "Dimanche 25 octobre 2026"
  String _dateLongue(String iso) {
    const jours = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const mois = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    final d = DateTime.parse(iso);
    return '${jours[d.weekday - 1]} ${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  // ---------- Actions ----------

  Future<void> _agir(Future<void> Function() action, String succes) async {
    setState(() => _enCours = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(succes)));
      widget.onChange();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  // WhatsApp veut des chiffres seulement, avec l'indicatif : "221771234567"
  String _numeroInternational(String brut) {
    var n = brut.replaceAll(RegExp(r'[^0-9]'), '');
    if (n.length == 9) n = '221$n';
    return n;
  }

  // Sans paramètre : utilise la réservation de la carte.
  // Avec paramètre : utilise une réservation à jour (juste après « Accepter »).
  Future<void> _ouvrirWhatsapp([Map<String, dynamic>? donnees]) async {
    final r = donnees ?? widget.reservation;
    final contact = r['contact'] as String?;
    if (contact == null) return;

    final trajet = r['trajet'] as Map<String, dynamic>;
    final message =
        'Bonjour, je te contacte pour le trajet '
        '${trajet['depart']} → ${trajet['arrivee']} '
        'du ${_date(trajet['date_depart'])} à '
        '${(trajet['heure_depart'] as String).substring(0, 5)}.';
    final uri = Uri.parse(
      'https://wa.me/${_numeroInternational(contact)}'
          '?text=${Uri.encodeComponent(message)}',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir WhatsApp.')),
      );
    }
  }


Future<void> _annuler() async {
  setState(() => _enCours = true);

  try {
    final resultat = await ApiService.annulerReservation(
      widget.reservation['id'] as int,
    );

    if (!mounted) return;

    final remboursement = resultat['remboursement_effectue'] == true;

    widget.onChange();

    if (remboursement) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF16834A),
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                'Annulation effectuée',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kBleuCampus,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Votre annulation respecte le délai autorisé. '
                'Votre remboursement a été enregistré.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Compris'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réservation annulée.')),
      );
    }
  } on ApiException catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.message)),
    );
  } finally {
    if (mounted) setState(() => _enCours = false);
  }
}




  // Fenêtre proposée au chauffeur juste après avoir accepté
  Future<void> _proposerWhatsapp(Map<String, dynamic> maj) async {
    final passager = maj['passager'] as Map<String, dynamic>;
    final contact = maj['contact'] as String?;
    final ouvrir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Demande acceptée'),
        content: Text(
          'Écris à ${passager['first_name']} sur WhatsApp pour fixer '
              'le point de rendez-vous.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Plus tard'),
          ),
          ElevatedButton.icon(
            // Désactivé si, par exception, le serveur n'a pas renvoyé de numéro
            onPressed: contact == null ? null : () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.chat, size: 18),
            label: const Text('Ouvrir WhatsApp'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kBleuCampus,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
    if (ouvrir == true && mounted) await _ouvrirWhatsapp(maj);
  }

  // Le chauffeur accepte, puis on lui propose d'écrire au passager
  Future<void> _accepter() async {
    // On garde la fonction de rechargement : la carte peut disparaître entre-temps
    final recharger = widget.onChange;
    setState(() => _enCours = true);
    try {
      final maj = await ApiService.validerReservation(
        widget.reservation['id'] as int,
      );
      if (!mounted) return;
      // La fenêtre s'ouvre AVANT le rechargement : après, cette carte
      // serait reconstruite et son contexte ne servirait plus
      await _proposerWhatsapp(maj);
      recharger(); // la carte passe à « Confirmée »
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  // Ouvre la boîte à étoiles puis envoie la note
  Future<void> _noter() async {
    final r = widget.reservation;
    final trajet = r['trajet'] as Map<String, dynamic>;
    final chauffeur = trajet['chauffeur'] as Map<String, dynamic>;
    final resultat = await afficherDialogueNotation(
      context,
      '${chauffeur['first_name']}',
    );
    if (resultat == null || !mounted) return; // « Plus tard »
    await _agir(
      () => ApiService.noterReservation(
        r['id'] as int,
        resultat.note,
        resultat.commentaire,
      ),
      'Merci pour ta note !',
    );
  }


  Future<void> _signaler() async {
    const motifs = {
      'comportement': 'Comportement inapproprié',
      'absence': 'Absent au rendez-vous',
      'annulation': 'Annulation de dernière minute',
      'conduite': 'Conduite dangereuse',
      'fraude': 'Faux profil ou fraude',
      'autre': 'Autre',
    };
    String motif = 'comportement';
    final desc = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Signaler'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                isExpanded: true,
                value: motif,
                items: motifs.entries
                    .map((e) => DropdownMenuItem(
                        value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setD(() => motif = v!),
              ),
              TextField(
                controller: desc,
                maxLines: 3,
                decoration:
                    const InputDecoration(hintText: 'Détails (facultatif)'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Envoyer')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _agir(
      () => ApiService.signaler(
          widget.reservation['id'] as int, motif, desc.text.trim()),
      'Signalement envoyé.',
    );
  }

  // ---------- Morceaux de la carte ----------

  // Itinéraire : point bleu, trait, repère orange (comme dans la maquette)
  Widget _itineraire(Map<String, dynamic> trajet) {
    final heure = (trajet['heure_depart'] as String).substring(0, 5);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              const Icon(Icons.circle, size: 10, color: kBleuCampus),
              Expanded(
                child: Container(
                  width: 2,
                  color: kBleuCampus.withOpacity(0.25),
                ),
              ),
              const Icon(Icons.location_on, size: 18, color: kOrangeCampus),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trajet['depart'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: kBleuCampus,
                  ),
                ),
                Text(
                  heure,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Text(
                  trajet['arrivee'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: kBleuCampus,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

    // Boutons selon le côté et le statut
  List<Widget> _boutons() {
    final r = widget.reservation;
    final statut = r['statut'] as String;
    final id = r['id'] as int;
    final forme = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final montant = (r['montant'] as num).round();
    final paye = r['paye'] == true;

    final contacter = Expanded(
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: kBleuCampus,
          side: const BorderSide(color: kBleuCampus),
          shape: forme,
        ),
        icon: const Icon(Icons.chat, size: 18),
        label: const Text('Contacter'),
        onPressed: _ouvrirWhatsapp,
      ),
    );
    final annuler = Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFB42318),
          side: const BorderSide(color: Color(0xFFF1B5B0)),
          shape: forme,
        ),
        onPressed: _enCours ? null : _annuler,
        child: const Text('Annuler'),
      ),
    );
    final payer = Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: kBleuCampus,
          foregroundColor: Colors.white,
          shape: forme,
        ),
        icon: const Icon(Icons.payments, size: 18),
        label: const Text('Payer'),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EcranPaiement(
                titre: 'Paiement du trajet',
                description: 'Paie ta place pour la garantir.',
                montant: montant,
                onPayer: (plateforme) =>
                    ApiService.payerReservation(id, plateforme),
              ),
            ),
          );
          widget.onChange();
        },
      ),
    );

    // Trajet terminé : note (et paiement si jamais il manque), côté passager
    final trajetTermine =
        (r['trajet'] as Map<String, dynamic>)['statut'] == 'termine';
    if (trajetTermine && statut == 'confirmee') {
      if (widget.coteChauffeur) return [];
      return [
        if (!paye) payer,
        if (!paye && r['peut_etre_notee'] == true) const SizedBox(width: 8),
        if (r['peut_etre_notee'] == true)
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kOrangeCampus,
                foregroundColor: Colors.white,
                shape: forme,
              ),
              icon: const Icon(Icons.star, size: 18),
              label: const Text('Noter'),
              onPressed: _enCours ? null : _noter,
            ),
          ),
      ];
    }

    if (widget.coteChauffeur) {
      if (statut == 'en_attente') {
        return [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB42318),
                side: const BorderSide(color: Color(0xFFF1B5B0)),
                shape: forme,
              ),
              onPressed: _enCours
                  ? null
                  : () => _agir(
                        () => ApiService.refuserReservation(id),
                        'Demande refusée.',
                      ),
              child: const Text('Refuser'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kBleuCampus,
                foregroundColor: Colors.white,
                shape: forme,
              ),
              onPressed: _enCours ? null : _accepter,
              child: const Text('Accepter'),
            ),
          ),
        ];
      }
      if (statut == 'confirmee') return [contacter];
    } else {
      if (statut == 'en_attente') return [annuler];
      if (statut == 'confirmee') {
        // Pas encore payé : Payer + Annuler. Payé : Contacter + Annuler.
        return paye
            ? [contacter, const SizedBox(width: 12), annuler]
            : [payer, const SizedBox(width: 12), annuler];
      }
    }
    return [];
  }
  
  // ---------- La carte ----------

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;
    final trajet = r['trajet'] as Map<String, dynamic>;
    final statut = r['statut'] as String;
    final (texteBadge, iconeBadge, couleurTexte, couleurFond) = _styleBadge(
      statut,
    );
    final (
      iconeMessage,
      texteMessage,
    ) = trajet['statut'] == 'termine' && statut == 'confirmee'
        ? (Icons.flag, 'Trajet terminé.')
        : _message(statut, trajet['statut'] == 'annule');

    // L'autre personne : le passager (vue chauffeur) ou le chauffeur (vue passager)
    final autre =
        (widget.coteChauffeur ? r['passager'] : trajet['chauffeur'])
            as Map<String, dynamic>;
    final nom = '${autre['first_name']} ${autre['last_name']}';
    final note = (autre['note'] as num) == 0
        ? 'Pas encore noté'
        : '★ ${autre['note']}';
    final photo = autre['photo'] as String?;
    // La voiture et, si la réservation est confirmée, sa plaque
    final voiture = trajet['voiture'] as Map<String, dynamic>?;
    final matricule = r['matricule'] as String?;

    final boutons = _boutons();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E9F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge de statut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: couleurFond,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(iconeBadge, size: 14, color: couleurTexte),
                const SizedBox(width: 6),
                Text(
                  texteBadge,
                  style: TextStyle(
                    color: couleurTexte,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Date
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: Colors.black45,
              ),
              const SizedBox(width: 8),
              Text(
                _dateLongue(trajet['date_depart']),
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _itineraire(trajet),
          const SizedBox(height: 14),

          // L'autre personne + prix
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFE3E9F2),
                backgroundImage: photo != null ? NetworkImage(photo) : null,
                child: photo == null
                    ? const Icon(Icons.person, color: kBleuCampus)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nom,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: kBleuCampus,
                      ),
                    ),
                    Text(
                      note,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${trajet['prix_par_place']} FCFA',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kBleuCampus,
                    ),
                  ),
                  const Text(
                    'par place',
                    style: TextStyle(color: Colors.black45, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Voiture : seulement côté passager (le chauffeur connaît la sienne)
          if (!widget.coteChauffeur && voiture != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.directions_car_outlined,
                  size: 18,
                  color: kBleuCampus,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${voiture['marque']} ${voiture['modele']} · ${voiture['couleur']}'
                    '${matricule != null ? ' · $matricule' : ''}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              ],
            ),
          ],

          // Ma note, en étoiles (seulement côté passager, après avoir noté)
          if (!widget.coteChauffeur && r['ma_note'] != null) ...[
            Row(
              children: [
                const Text(
                  'Ta note : ',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                ...List.generate(
                  5,
                  (i) => Icon(
                    i < (r['ma_note'] as int) ? Icons.star : Icons.star_border,
                    size: 18,
                    color: kOrangeCampus,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Bandeau d'information
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF3FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(iconeMessage, size: 18, color: kBleuCampus),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    texteMessage,
                    style: const TextStyle(fontSize: 13, color: kBleuCampus),
                  ),
                ),
              ],
            ),
          ),

          // Boutons (seulement s'il y en a)
          if (boutons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: boutons),
          ],

           // Signalement : possible tant que la réservation est confirmée
          if (r['statut'] == 'confirmee') ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _enCours ? null : _signaler,
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: const Text('Signaler'),
                style: TextButton.styleFrom(foregroundColor: Colors.black54),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
