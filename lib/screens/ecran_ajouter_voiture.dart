import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart' show kBleuCampus;
import 'ecran_permis.dart';

class EcranAjouterVoiture extends StatefulWidget {
  const EcranAjouterVoiture({super.key});

  @override
  State<EcranAjouterVoiture> createState() => _EcranAjouterVoitureState();
}

class _EcranAjouterVoitureState extends State<EcranAjouterVoiture> {
  final _formKey = GlobalKey<FormState>(); // sert à valider tout le formulaire
  final _matricule = TextEditingController();
  final _marque = TextEditingController();
  final _modele = TextEditingController();
  final _couleur = TextEditingController();
  final _places = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    // On libère les contrôleurs quand l'écran disparaît
    _matricule.dispose();
    _marque.dispose();
    _modele.dispose();
    _couleur.dispose();
    _places.dispose();
    super.dispose();
  }

  String? _obligatoire(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _validerPlaces(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null || n < 1 || n > 8) return 'Entre 1 et 8 places';
    return null;
  }

  
Future<void> _enregistrer() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _enCours = true);

  try {
    await ApiService.ajouterVoiture({
      'matricule': _matricule.text.trim(),
      'marque': _marque.text.trim(),
      'modele': _modele.text.trim(),
      'couleur': _couleur.text.trim(),
      'nbre_place': int.parse(_places.text.trim()),
    });

    if (!mounted) return;
    Navigator.pop(context, true);

  } on ApiException catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.message),
        action: e.message.toLowerCase().contains('permis')
            ? SnackBarAction(
                label: 'Mon permis',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EcranPermis(),
                    ),
                  );
                },
              )
            : null,
      ),
    );

  } finally {
    if (mounted) {
      setState(() => _enCours = false);
    }
  }
}


  Widget _champ(String label, TextEditingController c,
      {String? Function(String?)? validateur,
        TextInputType? clavier,
        TextCapitalization majuscules = TextCapitalization.words,
        String? aide}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: c,
        keyboardType: clavier,
        textCapitalization: majuscules,
        validator: validateur ?? _obligatoire,
        decoration: InputDecoration(
          labelText: label,
          helperText: aide,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleuCampus,
        foregroundColor: Colors.white,
        title: const Text('Ajouter une voiture'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _champ('Matricule', _matricule,
                majuscules: TextCapitalization.characters,
                aide: 'Exemple : DK-1234-AB'),
            _champ('Marque', _marque),
            _champ('Modèle', _modele),
            _champ('Couleur', _couleur),
            _champ('Places passagers', _places,
                validateur: _validerPlaces,
                clavier: TextInputType.number,
                aide: 'Sans compter le chauffeur'),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: kBleuCampus,
                    foregroundColor: Colors.white),
                onPressed: _enCours ? null : _enregistrer,
                child: _enCours
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : const Text('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}