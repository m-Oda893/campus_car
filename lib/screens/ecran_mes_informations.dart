import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart'; // kBleuCampus

class EcranMesInformations extends StatefulWidget {
  final Map<String, dynamic> profil; // reçu depuis l'écran Profil

  const EcranMesInformations({super.key, required this.profil});

  @override
  State<EcranMesInformations> createState() => _EcranMesInformationsState();
}

class _EcranMesInformationsState extends State<EcranMesInformations> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prenomCtrl;
  late final TextEditingController _nomCtrl;
  late final TextEditingController _telephoneCtrl;

  File? _nouvellePhoto; // null tant qu'on n'en a pas choisi une nouvelle
  bool _envoiEnCours = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profil;
    // Le formulaire démarre avec les valeurs actuelles
    _prenomCtrl = TextEditingController(text: (p['first_name'] ?? '').toString());
    _nomCtrl = TextEditingController(text: (p['last_name'] ?? '').toString());
    _telephoneCtrl = TextEditingController(text: (p['telephone'] ?? '').toString());
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _telephoneCtrl.dispose();
    super.dispose();
  }

  // "2004-04-09" devient "09/04/2004"
  String _formaterDate(String? iso) {
    if (iso == null || iso.isEmpty) return 'Non renseignée';
    final parties = iso.split('-');
    if (parties.length != 3) return iso;
    return '${parties[2]}/${parties[1]}/${parties[0]}';
  }

  String _texte(dynamic valeur) {
    final t = valeur?.toString() ?? '';
    return t.isEmpty ? 'Non renseigné' : t;
  }

  String _initiales() {
    final a = _prenomCtrl.text.trim();
    final b = _nomCtrl.text.trim();
    return ((a.isNotEmpty ? a[0] : '') + (b.isNotEmpty ? b[0] : '')).toUpperCase();
  }

  // Même logique que le step photo de l'inscription
  void _choisirPhoto() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Caméra'),
              onTap: () => _prendrePhoto(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galerie'),
              onTap: () => _prendrePhoto(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _prendrePhoto(BuildContext feuille, ImageSource source) async {
    Navigator.pop(feuille); // on ferme la feuille d'abord
    final choix = await ImagePicker().pickImage(source: source, imageQuality: 80);
    if (choix != null) {
      setState(() => _nouvellePhoto = File(choix.path));
    }
  }

  String? _obligatoire(String? v) {
    if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
    return null;
  }

  // Même règle que le serveur : au moins 9 chiffres
  String? _validerTelephone(String? v) {
    final chiffres = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (chiffres.length < 9) return 'Numéro de téléphone invalide';
    return null;
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    // On n'envoie que ce qui a réellement changé
    final p = widget.profil;
    final champs = <String, String>{};
    final prenom = _prenomCtrl.text.trim();
    final nom = _nomCtrl.text.trim();
    final tel = _telephoneCtrl.text.trim();
    if (prenom != (p['first_name'] ?? '').toString()) champs['first_name'] = prenom;
    if (nom != (p['last_name'] ?? '').toString()) champs['last_name'] = nom;
    if (tel != (p['telephone'] ?? '').toString()) champs['telephone'] = tel;

    if (champs.isEmpty && _nouvellePhoto == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Aucune modification.')));
      return;
    }

    setState(() => _envoiEnCours = true);
    try {
      final misAJour =
      await ApiService.modifierProfil(champs, photo: _nouvellePhoto);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
      // On renvoie le profil à jour à l'écran Profil
      Navigator.pop(context, misAJour);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  Widget _champ({
    required TextEditingController controleur,
    required String label,
    required IconData icone,
    TextInputType? clavier,
    required String? Function(String?) validateur,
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
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _ligneLecture(String libelle, String valeur) {
    return ListTile(
      title: Text(libelle,
          style: const TextStyle(fontSize: 13, color: Colors.black54)),
      subtitle: Text(valeur,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
    );
  }

  Widget _avatar() {
    final photoServeur = widget.profil['photo'] as String?;
    ImageProvider? image;
    if (_nouvellePhoto != null) {
      image = FileImage(_nouvellePhoto!);
    } else if (photoServeur != null) {
      image = NetworkImage(photoServeur);
    }

    return Center(
      child: GestureDetector(
        onTap: _choisirPhoto,
        child: Stack(
          children: [
            CircleAvatar(
              radius: 52,
              backgroundColor: kBleuCampus.withOpacity(0.15),
              backgroundImage: image,
              child: image == null
                  ? Text(_initiales(),
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: kBleuCampus))
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: kBleuCampus,
                child: const Icon(Icons.edit, size: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profil;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Mes informations'),
        backgroundColor: kBleuCampus,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _avatar(),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              children: [
                _champ(
                  controleur: _prenomCtrl,
                  label: 'Prénom',
                  icone: Icons.person_outline,
                  validateur: _obligatoire,
                ),
                _champ(
                  controleur: _nomCtrl,
                  label: 'Nom',
                  icone: Icons.person_outline,
                  validateur: _obligatoire,
                ),
                _champ(
                  controleur: _telephoneCtrl,
                  label: 'Téléphone',
                  icone: Icons.phone_outlined,
                  clavier: TextInputType.phone,
                  validateur: _validerTelephone,
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _envoiEnCours ? null : _enregistrer,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBleuCampus,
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
                  : const Text('Enregistrer'),
            ),
          ),
          const SizedBox(height: 20),
          // Ces informations ne se modifient pas
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                _ligneLecture('Email', _texte(p['email'])),
                const Divider(height: 1),
                _ligneLecture('Identifiant', _texte(p['identifiant'])),
                const Divider(height: 1),
                _ligneLecture('Statut',
                    p['est_personnel'] == true ? 'Personnel' : 'Étudiant'),
                const Divider(height: 1),
                _ligneLecture('Date de naissance',
                    _formaterDate(p['date_naissance'] as String?)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}