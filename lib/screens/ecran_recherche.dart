import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_trajet.dart';
import 'ecran_details_trajet.dart';
import '../widgets/bouton_notifications.dart';
import '../models/zone.dart';
import 'package:latlong2/latlong.dart';
import 'ecran_choisir_point.dart';

class EcranRecherche extends StatefulWidget {
  const EcranRecherche({super.key});

  @override
  State<EcranRecherche> createState() => _EcranRechercheState();
}

class _EcranRechercheState extends State<EcranRecherche> {
  final _departCtrl = TextEditingController();
  final _arriveeCtrl = TextEditingController();
  final _departFocus = FocusNode();
  final _arriveeFocus = FocusNode();
  List<Zone> _zones = [];
  DateTime? _date; // facultative
  TimeOfDay? _heure; // facultative
  static const _libellePoint = 'Point choisi sur la carte';
  LatLng? _departPoint;
  LatLng? _arriveePoint;

  List<dynamic> _resultats = [];
  bool _chargement = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chargerZones();
    _rechercher();
  }

  // Si ça échoue, on ignore : le champ reste un champ texte normal
  Future<void> _chargerZones() async {
    try {
      final zones = await ApiService.zones();
      if (!mounted) return;
      setState(() => _zones = zones);
    } catch (_) {}
  }

  @override
  void dispose() {
    _departCtrl.dispose();
    _arriveeCtrl.dispose();
    _departFocus.dispose();
    _arriveeFocus.dispose();
    super.dispose();
  }

  String _deuxChiffres(int n) => n.toString().padLeft(2, '0');

  Future<void> _choisirDate() async {
    final choix = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now(),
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


  Future<void> _choisirSurCarte(bool depart) async {
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => EcranChoisirPoint(
          titre: depart ? 'Ton point de départ' : 'Ta destination',
          initial: depart ? _departPoint : _arriveePoint,
        ),
      ),
    );
    if (point == null || !mounted) return;
    setState(() {
      if (depart) {
        _departPoint = point;
        _departCtrl.text = _libellePoint;
      } else {
        _arriveePoint = point;
        _arriveeCtrl.text = _libellePoint;
      }
    });
  }

 Future<void> _rechercher() async {
  setState(() {
    _chargement = true;
    _erreur = null;
  });

  try {
    final departTexte = _departCtrl.text.trim();
    final arriveeTexte = _arriveeCtrl.text.trim();

    final resultats = await ApiService.rechercherTrajets(
      // Si le point vient de la carte, on n'envoie pas le texte indicatif.
      depart: departTexte == _libellePoint ? null : departTexte,
      arrivee: arriveeTexte == _libellePoint ? null : arriveeTexte,

      date: _date == null
          ? null
          : '${_date!.year}-${_deuxChiffres(_date!.month)}-${_deuxChiffres(_date!.day)}',

      heure: _heure == null
          ? null
          : '${_deuxChiffres(_heure!.hour)}:${_deuxChiffres(_heure!.minute)}',

      departLat: departTexte == _libellePoint
          ? _departPoint?.latitude
          : null,
      departLng: departTexte == _libellePoint
          ? _departPoint?.longitude
          : null,

      arriveeLat: arriveeTexte == _libellePoint
          ? _arriveePoint?.latitude
          : null,
      arriveeLng: arriveeTexte == _libellePoint
          ? _arriveePoint?.longitude
          : null,
    );

    if (!mounted) return;
    setState(() {
      _resultats = resultats;
    });
  } catch (e) {
    if (!mounted) return;
    setState(() {
      _erreur = '$e';
    });
  } finally {
    if (mounted) {
      setState(() {
        _chargement = false;
      });
    }
  }
}
  // Ouvre l'écran de détails d'un trajet
  Future<void> _ouvrirDetails(Map<String, dynamic> trajet) async {
    final demandeEnvoyee = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EcranDetailsTrajet(trajet: trajet, peutReserver: true),
      ),
    );
    // Si la demande est partie, on prévient et on rafraîchit la liste
    if (demandeEnvoyee == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demande envoyée au chauffeur')),
      );
      _rechercher();
    }
  }

  
  // Un champ blanc arrondi, utilisé pour départ et arrivée
  Widget _champRecherche(
    TextEditingController controleur,
    FocusNode focus,
    String indice,
    IconData icone,
    VoidCallback surCarte,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, contraintes) {
          return RawAutocomplete<Zone>(
            textEditingController: controleur,
            focusNode: focus,
            displayStringForOption: (z) => z.nom,

            optionsBuilder: (valeur) {
              final texte = valeur.text.trim();

              if (texte.isEmpty) return _zones;

              return _zones.where((z) => z.correspond(texte));
            },

            onSelected: (zone) {
              // On conserve la zone choisie.
              controleur.text = zone.nom;

              // On ferme le clavier et les suggestions.
              focus.unfocus();

              // On invalide l'ancien point GPS.
              if (identical(controleur, _departCtrl)) {
                _departPoint = null;
              } else {
                _arriveePoint = null;
              }
            },

            fieldViewBuilder: (
              context,
              ctrl,
              node,
              onSubmit,
            ) {
              return TextField(
                controller: ctrl,
                focusNode: node,
                textInputAction: TextInputAction.search,

                onChanged: (texte) {
                  if (texte != _libellePoint) {
                    if (identical(controleur, _departCtrl)) {
                      _departPoint = null;
                    } else {
                      _arriveePoint = null;
                    }
                  }
                },

                onSubmitted: (_) {
                  node.unfocus();
                  _rechercher();
                },

                decoration: InputDecoration(
                  hintText: indice,
                  prefixIcon: Icon(icone),
                  suffixIcon: IconButton(
                    tooltip: 'Choisir sur la carte',
                    icon: const Icon(Icons.map_outlined),
                    onPressed: surCarte,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              );
            },

            optionsViewBuilder: (
              context,
              onSelected,
              options,
            ) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: Colors.white,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: 220,
                      maxWidth: contraintes.maxWidth,
                    ),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, i) {
                        final zone = options.elementAt(i);

                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.place_outlined),
                          title: Text(zone.nom),
                          onTap: () {
                            onSelected(zone);
                          },
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }



  // Ce qui s'affiche sous le panneau de recherche
  Widget _corps() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_erreur!, textAlign: TextAlign.center),
        ),
      );
    }
    if (_resultats.isEmpty) {
      return const Center(child: Text('Aucun trajet trouvé'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _resultats.length,
      itemBuilder: (context, i) {
        return CarteTrajet(
          trajet: _resultats[i],
          onDetails: () => _ouvrirDetails(_resultats[i] as Map<String, dynamic>),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const bleuNuit = Color(0xFF1E3A5F);
    const ambre = Color(0xFFF59E0B);
    final styleBouton = OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Colors.white54),
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: bleuNuit,
        foregroundColor: Colors.white,
        title: const Text('CampusCar'),
          actions: const [BoutonNotifications()],
          // qui se trouve dans l'AppBar de ton accueil_screen.dart
      ),
      body: Column(
        children: [
          // ---------- Panneau de recherche (fond bleu nuit) ----------
          Container(
            color: bleuNuit,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Où allez-vous ?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _champRecherche(_departCtrl, _departFocus, 'Départ',
                    Icons.trip_origin, () => _choisirSurCarte(true)),
                _champRecherche(_arriveeCtrl, _arriveeFocus, 'Arrivée',
                    Icons.location_on_outlined, () => _choisirSurCarte(false)),
                Row(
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
                        style: styleBouton,
                      ),
                    ),
                    if (_date != null)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => setState(() => _date = null),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _choisirHeure,
                        icon: const Icon(Icons.access_time, size: 18),
                        label: Text(
                          _heure == null
                              ? 'Heure'
                              : '${_deuxChiffres(_heure!.hour)}:${_deuxChiffres(_heure!.minute)}',
                        ),
                        style: styleBouton,
                      ),
                    ),
                    if (_heure != null)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => setState(() => _heure = null),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _rechercher,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ambre,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Chercher'),
                  ),
                ),
              ],
            ),
          ),
          // ---------- Résultats ----------
          Expanded(child: _corps()),
        ],
      ),
    );
  }
}