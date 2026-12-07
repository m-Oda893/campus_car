import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';


class CarteTrajet extends StatelessWidget {
  final Map<String, dynamic> trajet;
  // Ce qui se passe quand on tape sur le bouton (on le branchera plus tard)
  final VoidCallback? onDetails;
  final bool afficherBouton;
  final VoidCallback? onAnnuler; // si fourni, la carte affiche "Annuler ce trajet"
  final VoidCallback? onTerminer; // si fourni, la carte peut afficher "Terminer le trajet"
  final VoidCallback? onModifier; // si fourni, la carte peut afficher "Modifier"
  

  //CONSTRUCTEUR
  const CarteTrajet({
    super.key,
    required this.trajet,
    this.onDetails,
    this.afficherBouton = true,
    this.onAnnuler,
    this.onTerminer,
    this.onModifier,
  });


  static const _jours = [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'
  ];
  static const _mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
  ];

  // "2026-10-25" devient "DIMANCHE 25 OCTOBRE 2026"
  String _formaterDate(String date) {
    final d = DateTime.parse(date);
    return '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]} ${d.year}'
        .toUpperCase();
  }

  // Vrai si la date/heure de départ est dépassée (le serveur vérifie aussi)
  bool get _departDepasse {
    final d = DateTime.parse(trajet['date_depart']);
    final h = (trajet['heure_depart'] as String).split(':');
    final moment =
    DateTime(d.year, d.month, d.day, int.parse(h[0]), int.parse(h[1]));
    return DateTime.now().isAfter(moment);
  }

  String _formaterHeure(String heure) => heure.substring(0, 5);




  @override
  Widget build(BuildContext context) {
    const bleuNuit = Color(0xFF1E3A5F);
    const ambre = Color(0xFFF59E0B);

    final chauffeur = trajet['chauffeur'];
    final photo = chauffeur['photo'];
    final nomChauffeur = '${chauffeur['first_name']} ${chauffeur['last_name']}';
    final note = chauffeur['note'] ?? 0;
    final places = trajet['places_dispo'];
    final statutTrajet = trajet['statut'] as String;
    final annule = statutTrajet == 'annule';
    final complet = places <= 0 || statutTrajet == 'complet';
    // Le bouton n'existe que pour un trajet encore actif
    final peutAnnuler =
        onAnnuler != null && (statutTrajet == 'ouvert' || statutTrajet == 'complet');
    final termine = statutTrajet == 'termine';
    final peutTerminer = onTerminer != null &&
        (statutTrajet == 'ouvert' || statutTrajet == 'complet') &&
        _departDepasse;
    // Le serveur dit si le trajet est modifiable (aucune demande, pas parti...)
    final peutModifier = onModifier != null && trajet['modifiable'] == true;

    // Texte et couleurs du badge selon l'état du trajet
    final String texteBadge;
    final Color fondBadge;
    final Color couleurTexteBadge;
    if (annule) {
      texteBadge = 'Annulé';
      fondBadge = const Color(0xFFFDE2E2);
      couleurTexteBadge = const Color(0xFFB42318);
    }
    else if (termine){
      texteBadge = 'Terminé';
      fondBadge = const Color(0xFFE8ECF1);
      couleurTexteBadge = const Color(0xFF5B6675);
    }
    else if (complet) {
      texteBadge = 'Complet';
      fondBadge = Colors.grey.shade300;
      couleurTexteBadge = Colors.grey.shade700;
    }
    else {
      texteBadge = '$places place${places > 1 ? 's' : ''} dispo.';
      fondBadge = Colors.green.shade50;
      couleurTexteBadge = Colors.green.shade800;
    }
    final voiture = trajet['voiture'] as Map<String, dynamic>?;

    // Matching : pourquoi ce trajet est proposé (seulement dans la recherche)
    final match = trajet['match'] as Map<String, dynamic>?;
    final morceaux = <String>[];
    if (match != null) {
      if (match['geo'] == true) {
        final km = (match['km'] as num).toDouble();
        morceaux.add(km < 0.3
            ? 'Correspond à ta recherche'
            : 'Sur ton chemin · ~$km km d\'écart');
      }
      final ecart = (match['ecart_minutes'] as num).toInt();
      if (ecart > 0) {
        morceaux.add(ecart >= 60
            ? 'à ${ecart ~/ 60} h${ecart % 60 == 0 ? '' : ' ${ecart % 60} min'} de ton heure'
            : 'à $ecart min de ton heure');
      }
    }
    final String? texteMatch = morceaux.isEmpty ? null : morceaux.join(' · ');



    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- Ligne du haut : date + badge des places ----------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _formaterDate(trajet['date_depart']),
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.5,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Badge : vert s'il reste des places, gris si c'est complet
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: fondBadge,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  texteBadge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: couleurTexteBadge,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ---------- Itinéraire : points + ligne + lieux ----------
          IntrinsicHeight(
            child: Row(
              children: [
                Column(
                  children: [
                    const Icon(Icons.circle, size: 14, color: bleuNuit),
                    Expanded(
                      child: Container(width: 2, color: Colors.grey.shade300),
                    ),
                    const Icon(Icons.location_on, size: 18, color: ambre),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _lieu(
                        'DÉPART · ${_formaterHeure(trajet['heure_depart'])}',
                        trajet['depart'],
                      ),
                      const SizedBox(height: 18),
                      _lieu('ARRIVÉE', trajet['arrivee']),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 28, color: Colors.grey.shade300),

          // ---------- Chauffeur à gauche, prix à droite ----------
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE3E9F4),
                backgroundImage: photo != null ? NetworkImage(photo) : null,
                child: photo == null
                    ? const Icon(Icons.person, color: bleuNuit)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nomChauffeur,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    note == 0
                        ? Text('Pas encore noté',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600))
                        : Row(
                      children: [
                        const Icon(Icons.star, size: 14, color: ambre),
                        const SizedBox(width: 4),
                        Text('$note',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600)),
                      ],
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
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: bleuNuit,
                    ),
                  ),
                  Text('par place',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ],
          ),


          // ---------- Voiture (si le trajet en a une) ----------
          if (voiture != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.directions_car_outlined,
                    size: 18, color: bleuNuit),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${voiture['marque']} ${voiture['modele']} · ${voiture['couleur']}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _afficherItineraire(context),
              icon: const Icon(Icons.route, size: 18),
              label: const Text("Voir l'itinéraire"),
            ),
          ),

         
if (texteMatch != null) ...[
  const SizedBox(height: 12),
  Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 8,
    ),
    decoration: BoxDecoration(
      color: const Color(0xFFDDF5E4),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.alt_route,
          size: 16,
          color: Color(0xFF1B7F3B),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texteMatch,
            softWrap: true,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B7F3B),
            ),
          ),
        ),
      ],
    ),
  ),
],



          // ---------- Bouton conditionnel ----------
          if (afficherBouton) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDetails ?? () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: bleuNuit,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Voir les détails du trajet'),
              ),
            ),
          ],


          if (peutModifier) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onModifier,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Modifier le trajet'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: bleuNuit,
                  side: const BorderSide(color: bleuNuit),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],

          if (peutAnnuler) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onAnnuler,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB42318),
                  side: const BorderSide(color: Color(0xFFF1B5B0)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Annuler ce trajet'),
              ),
            ),
          ],
          if (peutTerminer) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onTerminer,
                icon: const Icon(Icons.flag, size: 18),
                label: const Text('Terminer le trajet'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ambre,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _afficherItineraire(BuildContext context) {
  // Récupération des points géographiques envoyés par Django.
  final donnees = trajet['itineraire_points'] as List<dynamic>? ?? [];

  // On ne conserve que les points qui possèdent des coordonnées valides.
  final points = donnees
      .whereType<Map>()
      .map((point) {
        final latitude = point['latitude'];
        final longitude = point['longitude'];

        if (latitude is! num || longitude is! num) {
          return null;
        }

        final lat = latitude.toDouble();
        final lng = longitude.toDouble();

        if (!lat.isFinite ||
            !lng.isFinite ||
            lat < -90 ||
            lat > 90 ||
            lng < -180 ||
            lng > 180) {
          return null;
        }

        return <String, dynamic>{
          'type': point['type']?.toString() ?? 'etape',
          'nom': point['nom']?.toString() ?? 'Zone inconnue',
          'position': LatLng(lat, lng),
        };
      })
      .whereType<Map<String, dynamic>>()
      .toList();

  // Les étapes textuelles restent disponibles même sans coordonnées.
  final etapes =
      (trajet['points_passage'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();

  final lieux = [
    trajet['depart'].toString(),
    ...etapes,
    trajet['arrivee'].toString(),
  ];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(24),
      ),
    ),
    builder: (context) {
      return SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.90,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Itinéraire du chauffeur',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A5F),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Carte géographique
                if (points.length >= 2)
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.42,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _CarteGeographiqueItineraire(
                        points: points,
                      ),
                    ),
                  )
                else
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F6FA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text(
                        'La carte ne peut pas être affichée : '
                        'les coordonnées du trajet sont indisponibles.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                const Text(
                  'Les étapes du trajet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // Liste des lieux
                Expanded(
                  child: ListView.builder(
                    itemCount: lieux.length,
                    itemBuilder: (context, index) {
                      final estDepart = index == 0;
                      final estArrivee = index == lieux.length - 1;

                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          estDepart
                              ? Icons.circle
                              : estArrivee
                                  ? Icons.location_on
                                  : Icons.more_vert,
                          color: estDepart
                              ? const Color(0xFF1E3A5F)
                              : estArrivee
                                  ? const Color(0xFFF59E0B)
                                  : Colors.grey,
                        ),
                        title: Text(
                          lieux[index],
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          estDepart
                              ? 'Point de départ'
                              : estArrivee
                                  ? 'Destination'
                                  : 'Étape intermédiaire',
                        ),
                      );
                    },
                  ),
                ),

                const Text(
                  'Tracé indicatif — les lignes ne représentent pas '
                  'nécessairement les routes réellement empruntées.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  // Petit morceau réutilisé deux fois : une étiquette grise + un nom de lieu
  Widget _lieu(String etiquette, String nom) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiquette,
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 0.5,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          nom,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }
}


class _CarteGeographiqueItineraire extends StatelessWidget {
  final List<Map<String, dynamic>> points;

  const _CarteGeographiqueItineraire({
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    const bleuNuit = Color(0xFF1E3A5F);
    const ambre = Color(0xFFF59E0B);

    final positions = points
        .map((point) => point['position'] as LatLng)
        .toList();

    // Détermine automatiquement la zone à afficher.
    final bounds = LatLngBounds.fromPoints(positions);

    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(45),
        ),
      ),
      children: [
        // Fond cartographique OpenStreetMap
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.campus_car',
        ),

        // Ligne reliant les différents points du trajet
        PolylineLayer(
          polylines: [
            Polyline(
              points: positions,
              strokeWidth: 4,
              color: bleuNuit,
            ),
          ],
        ),

        // Marqueurs du départ, des étapes et de l'arrivée
        MarkerLayer(
          markers: [
            for (int i = 0; i < points.length; i++)
              Marker(
                point: positions[i],
                width: 110,
                height: 65,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      points[i]['type'] == 'depart'
                          ? Icons.radio_button_checked
                          : points[i]['type'] == 'arrivee'
                              ? Icons.location_on
                              : Icons.place,
                      color: points[i]['type'] == 'depart'
                          ? bleuNuit
                          : points[i]['type'] == 'arrivee'
                              ? ambre
                              : Colors.redAccent,
                      size: 30,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      child: Text(
                        points[i]['nom'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),

        // Attribution obligatoire des données cartographiques
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              '© OpenStreetMap contributors',
            ),
          ],
        ),
      ],
    );
  }
}