import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'ecran_ajouter_voiture.dart';
import '../utilitaires/caution.dart';
import '../models/zone.dart';
import 'package:latlong2/latlong.dart';
import 'ecran_choisir_point.dart';

// Mêmes limites que PRIX_MIN_PAR_PLACE / PRIX_MAX_PAR_PLACE dans settings.py
const int kPrixMin = 500;
const int kPrixMax = 1500;

// Mot qui permet de reconnaître la zone UCAD dans le nom d'une zone
const String kMotUcad = 'ucad';

class EcranCreerTrajet extends StatefulWidget {
  // Si un trajet est fourni, l'écran passe en mode "modification"
  final Map<String, dynamic>? trajet;
  const EcranCreerTrajet({super.key, this.trajet});

  @override
  State<EcranCreerTrajet> createState() => _EcranCreerTrajetState();
}

class _EcranCreerTrajetState extends State<EcranCreerTrajet> {
  // La clé du formulaire : elle permet de lancer la vérification des champs
  final _formKey = GlobalKey<FormState>();

  // Un controller par champ texte : il permet de lire ce que l'utilisateur a tapé
  final _departCtrl = TextEditingController();
  final _arriveeCtrl = TextEditingController();
  final _prixCtrl = TextEditingController();
  final _placesCtrl = TextEditingController();
  List<Zone> _zones = [];
  final List<String> _etapes = [];

  DateTime? _date; // null tant que l'utilisateur n'a pas choisi
  TimeOfDay? _heure;
  bool _envoiEnCours = false;
  List<dynamic> _voitures = []; // mes voitures, chargées depuis l'API
  bool _chargementVoitures = true;
  int? _voitureId; // la voiture choisie (null tant qu'on n'a pas choisi)
  bool _chargementZones = true;
  String? _erreurZones;

  bool get _modification => widget.trajet != null;

  @override
  void initState() {
    super.initState();
    final t = widget.trajet;
    if (t != null) {
      // Mode modification : on remplit le formulaire avec le trajet actuel
      _departCtrl.text = t['depart'];
      _arriveeCtrl.text = t['arrivee'];
      _prixCtrl.text = '${t['prix_par_place']}';
      _placesCtrl.text = '${t['places_dispo']}';
      _date = DateTime.parse(t['date_depart']);
      final h = (t['heure_depart'] as String).split(':');
      _heure = TimeOfDay(hour: int.parse(h[0]), minute: int.parse(h[1]));
      final points = t['points_passage'] as List<dynamic>?;
      if (points != null) _etapes.addAll(points.map((e) => '$e'));
      final voiture = t['voiture'] as Map<String, dynamic>?;
      if (voiture != null) _voitureId = voiture['id'] as int;
    }
    _chargerVoitures();
    _chargerZones();
  }

  Future<void> _chargerZones() async {
    try {
      final z = await ApiService.zones();
      if (!mounted) return;

      setState(() {
        _zones = z;
        _chargementZones = false;
        _erreurZones = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _chargementZones = false;
        _erreurZones = '$e';
      });
    }
  }

  Future<void> _chargerVoitures() async {
    try {
      final liste = await ApiService.mesVoitures();
      if (!mounted) return;
      setState(() {
        _voitures = liste;
        // Une seule voiture : on la choisit d'office
        if (liste.length == 1 && _voitureId == null) {
          _voitureId = liste.first['id'] as int;
        }
        _chargementVoitures = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _chargementVoitures = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  // Nombre de places de la voiture choisie (null si aucune choisie)
  int? get _placesMax {
    for (final v in _voitures) {
      if (v['id'] == _voitureId) return v['nbre_place'] as int;
    }
    return null;
  }

  Future<void> _ajouterVoiture() async {
    final ajoutee = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EcranAjouterVoiture()),
    );
    if (ajoutee == true) {
      setState(() => _chargementVoitures = true);
      _chargerVoitures(); // on recharge la liste pour voir la nouvelle voiture
    }
  }

  @override
  void dispose() {
    // On libère les controllers quand l'écran est fermé
    _departCtrl.dispose();
    _arriveeCtrl.dispose();
    _prixCtrl.dispose();
    _placesCtrl.dispose();
    super.dispose();
  }

  // Ouvre le calendrier. "await" = on attend que l'utilisateur choisisse.
  Future<void> _choisirDate() async {
    final choix = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now(), // pas de trajet dans le passé
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (choix != null) {
      setState(() {
        _date = choix;
      });
    }
  }

  Future<void> _choisirHeure() async {
    final choix = await showTimePicker(
      context: context,
      initialTime: _heure ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (choix != null) {
      setState(() {
        _heure = choix;
      });
    }
  }

  // ---------- Règle UCAD ----------
  // Un trajet doit toujours avoir UCAD à l'un de ses deux bouts :
  // départ != UCAD  =>  arrivée = UCAD, et inversement.

  // Dit si un nom de lieu correspond à UCAD
  bool _estUcad(String? nom) {
    return (nom ?? '').toLowerCase().contains(kMotUcad);
  }

  // Cherche la zone UCAD dans la liste des zones (null si elle n'existe pas)
  Zone? get _zoneUcad {
    for (final z in _zones) {
      if (_estUcad(z.nom)) return z;
    }
    return null;
  }

  // Appelée après le choix d'une zone sur la carte.
  // "departModifie" = true si c'est le départ qu'on vient de choisir.
  // Retourne un message à afficher si l'autre champ a été changé (sinon null).
  String? _appliquerRegleUcad({required bool departModifie}) {
    final ucad = _zoneUcad;
    if (ucad == null) return null; // pas de zone UCAD : on ne peut rien forcer

    final choisi = departModifie ? _departCtrl : _arriveeCtrl;
    final autre = departModifie ? _arriveeCtrl : _departCtrl;
    final nomAutre = departModifie ? 'L\'arrivée' : 'Le départ';

    if (_estUcad(choisi.text)) {
      // On a choisi UCAD : l'autre bout ne peut pas être UCAD aussi
      if (_estUcad(autre.text)) {
        autre.clear();
        return '$nomAutre a été vidé : choisis une zone différente de UCAD.';
      }
      return null;
    }

    // On a choisi autre chose qu'UCAD : l'autre bout devient UCAD
    autre.text = ucad.nom;
    return '$nomAutre est forcément ${ucad.nom}.';
  }

  Future<void> _choisirZoneSurCarte(bool estDepart) async {
    if (_zones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Les zones ne sont pas encore chargées.')),
      );
      return;
    }

    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => EcranChoisirPoint(
          titre: estDepart ? 'Choisir le départ' : 'Choisir l’arrivée',
        ),
      ),
    );

    if (point == null || !mounted) return;

    // On recherche la zone officielle la plus proche du point choisi.
    final distance = Distance();
    Zone? zoneProche;
    double distanceMin = double.infinity;

    for (final zone in _zones) {
      // On ignore les zones qui n'ont pas de coordonnées.
      if (zone.latitude == null || zone.longitude == null) {
        continue;
      }

      final km = distance.as(
        LengthUnit.Kilometer,
        point,
        LatLng(zone.latitude!, zone.longitude!),
      );

      if (km < distanceMin) {
        distanceMin = km;
        zoneProche = zone;
      }
    }

    if (zoneProche == null) return;
    final zoneChoisie = zoneProche;

    String? messageRegle;
    setState(() {
      if (estDepart) {
        _departCtrl.text = zoneChoisie.nom;
      } else {
        _arriveeCtrl.text = zoneChoisie.nom;
      }
      // On applique la règle UCAD sur l'autre champ
      messageRegle = _appliquerRegleUcad(departModifie: estDepart);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          messageRegle == null
              ? 'Zone sélectionnée : ${zoneChoisie.nom}'
              : 'Zone sélectionnée : ${zoneChoisie.nom}. $messageRegle',
        ),
      ),
    );
  }

  // 5 devient "05"
  String _deuxChiffres(int n) => n.toString().padLeft(2, '0');

  Future<void> _publier() async {
    // 1. On vérifie les champs texte
    if (!_formKey.currentState!.validate()) return;

    // 2. Règle UCAD : un seul des deux bouts doit être UCAD
    if (_estUcad(_departCtrl.text) == _estUcad(_arriveeCtrl.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Le départ ou l\'arrivée doit être UCAD (mais pas les deux).'),
        ),
      );
      return;
    }

    // 3. On vérifie que la date et l'heure sont choisies
    if (_date == null || _heure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisis la date et l\'heure')),
      );
      return;
    }

    // 4. Une voiture est obligatoire
    if (_voitureId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute et choisis une voiture')),
      );
      return;
    }

    // 5. Caution à payer avant de publier (pas pour une simple modification)
    if (!_modification && !await assurerCaution(context)) return;

    setState(() {
      _envoiEnCours = true;
    });

    try {
      final Map<String, dynamic> donnees = {
        'voiture_id': _voitureId,
        'depart': _departCtrl.text.trim(),
        'arrivee': _arriveeCtrl.text.trim(),
        'date_depart':
            '${_date!.year}-${_deuxChiffres(_date!.month)}-${_deuxChiffres(_date!.day)}',
        'heure_depart':
            '${_deuxChiffres(_heure!.hour)}:${_deuxChiffres(_heure!.minute)}:00',
        'prix_par_place': int.parse(_prixCtrl.text),
        'places_dispo': int.parse(_placesCtrl.text),
        'etapes': _etapes,
      };
      if (_modification) {
        await ApiService.modifierTrajet(widget.trajet!['id'] as int, donnees);
      } else {
        await ApiService.creerTrajet(donnees);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _envoiEnCours = false;
        });
      }
    }
  }

  // Un champ texte réutilisable, pour ne pas répéter le même code 4 fois.
  // L'icône carte n'apparaît que si avecCarte = true (départ et arrivée).
  Widget _champ({
    required TextEditingController controleur,
    required String label,
    required IconData icone,
    TextInputType? clavier,
    String? Function(String?)? validateur,
    bool avecCarte = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controleur,
        keyboardType: clavier,
        validator: validateur,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icone),
          suffixIcon: avecCarte
              ? IconButton(
                  tooltip: 'Choisir sur la carte',
                  icon: const Icon(Icons.map_outlined,
                      color: Color(0xFF1E3A5F)),
                  onPressed: () => _choisirZoneSurCarte(
                    identical(controleur, _departCtrl),
                  ),
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  // Règle commune : le champ ne doit pas être vide
  String? _obligatoire(String? valeur) {
    if (valeur == null || valeur.trim().isEmpty) return 'Champ obligatoire';
    return null;
  }

  // Règle pour le prix : entier compris entre le minimum et le plafond
  String? _validerPrix(String? valeur) {
    final n = int.tryParse(valeur ?? '');
    if (n == null) return 'Entre un prix valide';
    if (n < kPrixMin || n > kPrixMax) {
      return 'Le prix par place doit être compris entre $kPrixMin et $kPrixMax FCFA';
    }
    return null;
  }

  // Règle pour les places : positif ET pas plus que la voiture choisie
  String? _validerPlaces(String? valeur) {
    final n = int.tryParse(valeur ?? '');
    if (n == null || n <= 0) return 'Entre un nombre supérieur à 0';
    final max = _placesMax;
    if (max != null && n > max) {
      return 'Cette voiture a $max place(s) passager au maximum';
    }
    return null;
  }

  // La zone "voiture" en haut du formulaire
  Widget _blocVoiture() {
    // 1) en cours de chargement
    if (_chargementVoitures) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: LinearProgressIndicator(),
      );
    }
    // 2) aucune voiture : on invite à en ajouter une
    if (_voitures.isEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0D6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pour publier un trajet, enregistre d\'abord ta voiture.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _ajouterVoiture,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une voiture'),
            ),
          ],
        ),
      );
    }
    // 3) au moins une voiture : liste déroulante
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<int>(
        value: _voitureId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Ma voiture',
          prefixIcon: const Icon(Icons.directions_car_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: _voitures
            .map((v) => DropdownMenuItem<int>(
                  value: v['id'] as int,
                  child: Text('${v['marque']} ${v['modele']} · ${v['matricule']}',
                      overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: (id) => setState(() => _voitureId = id),
        validator: (v) => v == null ? 'Choisis une voiture' : null,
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
        title: Text(_modification ? 'Modifier le trajet' : 'Nouveau trajet'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _blocVoiture(),
              _champ(
                controleur: _departCtrl,
                label: 'Lieu de départ',
                icone: Icons.trip_origin,
                validateur: _obligatoire,
                avecCarte: true, // icône carte : oui
              ),
              _champ(
                controleur: _arriveeCtrl,
                label: 'Lieu d\'arrivée',
                icone: Icons.location_on_outlined,
                validateur: _obligatoire,
                avecCarte: true, // icône carte : oui
              ),
              if (_chargementZones)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: LinearProgressIndicator(),
                )
              else if (_zones.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    _erreurZones == null
                        ? 'Aucune zone disponible.'
                        : 'Impossible de charger les zones : $_erreurZones',
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Points de passage (facultatif)',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text(
                        "Touche les zones dans l'ordre où tu les traverses.",
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: _zones
                            .map((z) => FilterChip(
                                  label: Text(z.nom),
                                  selected: _etapes.contains(z.nom),
                                  onSelected: (choisi) => setState(() {
                                    if (choisi) {
                                      _etapes.add(z.nom);
                                    } else {
                                      _etapes.remove(z.nom);
                                    }
                                  }),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              // Date et heure côte à côte
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _choisirDate,
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(
                          _date == null
                              ? 'Date'
                              : '${_deuxChiffres(_date!.day)}/${_deuxChiffres(_date!.month)}/${_date!.year}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _choisirHeure,
                        icon: const Icon(Icons.access_time, size: 18),
                        label: Text(
                          _heure == null
                              ? 'Heure'
                              : '${_deuxChiffres(_heure!.hour)}:${_deuxChiffres(_heure!.minute)}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Prix et places : pas d'icône carte
              _champ(
                controleur: _prixCtrl,
                label: 'Prix par place (FCFA)',
                icone: Icons.payments_outlined,
                clavier: TextInputType.number,
                validateur: _validerPrix,
              ),
              _champ(
                controleur: _placesCtrl,
                label: _placesMax == null
                    ? 'Nombre de places'
                    : 'Nombre de places (max $_placesMax)',
                icone: Icons.event_seat_outlined,
                clavier: TextInputType.number,
                validateur: _validerPlaces,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  // Pendant l'envoi, le bouton est désactivé (null)
                  onPressed: _envoiEnCours ? null : _publier,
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
                      : Text(_modification
                          ? 'Enregistrer les modifications'
                          : 'Publier le trajet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
