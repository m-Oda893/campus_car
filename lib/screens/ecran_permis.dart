import 'dart:io';
 
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
 
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart' show kBleuCampus, kOrangeCampus;
 
// Écran « Mon permis » : le chauffeur envoie son numéro de permis et la photo.
// L'administrateur vérifie ensuite dans l'admin Django (case « verifie »).
// Trois états renvoyés par le serveur : aucun, en_attente, verifie.
class EcranPermis extends StatefulWidget {
  const EcranPermis({super.key});
 
  @override
  State<EcranPermis> createState() => _EcranPermisState();
}
 
class _EcranPermisState extends State<EcranPermis> {
  final _formKey = GlobalKey<FormState>();
  final _numero = TextEditingController();
  final _selecteur = ImagePicker();
 
  late Future<Map<String, dynamic>> _permis;
  File? _photo;
  bool _enCours = false;
 
  @override
  void initState() {
    super.initState();
    _recharger();
  }
 
  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }
 
  void _recharger() {
    setState(() {
      _permis = ApiService.monPermis();
    });
  }
 
  Future<void> _choisirPhoto(ImageSource source) async {
    // On réduit la photo : un permis lisible n'a pas besoin de 12 Mo
    final fichier = await _selecteur.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (fichier != null) setState(() => _photo = File(fichier.path));
  }
 
  void _menuPhoto() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(context);
                _choisirPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.pop(context);
                _choisirPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
 
  Future<void> _envoyer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute la photo de ton permis.')),
      );
      return;
    }
    setState(() => _enCours = true);
    try {
      await ApiService.envoyerPermis(_numero.text.trim(), _photo!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permis envoyé. En attente de vérification.')),
      );
      _numero.clear();
      setState(() => _photo = null);
      _recharger();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }
 
  Widget _bandeau(IconData icone, Color couleur, String titre, String texte) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: couleur),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: couleur)),
                const SizedBox(height: 4),
                Text(texte),
              ],
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _formulaire(bool renvoi) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (renvoi)
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 4),
              child: Text('Renvoyer mon permis',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _numero,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Numéro de permis',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            validator: (v) =>
            (v == null || v.trim().length < 4) ? 'Numéro invalide.' : null,
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _menuPhoto,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black26),
              ),
              child: _photo == null
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 36),
                    SizedBox(height: 8),
                    Text('Ajouter la photo du permis'),
                  ],
                ),
              )
                  : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_photo!,
                    fit: BoxFit.cover, width: double.infinity),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kOrangeCampus,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _enCours ? null : _envoyer,
            child: _enCours
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Envoyer mon permis'),
          ),
        ],
      ),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: kBleuCampus,
        foregroundColor: Colors.white,
        title: const Text('Mon permis'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _permis,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snapshot.error}'),
                  TextButton(
                      onPressed: _recharger, child: const Text('Réessayer')),
                ],
              ),
            );
          }
 
          final statut = snapshot.data!['statut'] as String;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (statut == 'verifie')
                _bandeau(
                  Icons.verified,
                  const Color(0xFF1B7F4B),
                  'Permis vérifié',
                  'Tu peux ajouter une voiture et publier des trajets.',
                )
              else if (statut == 'en_attente') ...[
                _bandeau(
                  Icons.hourglass_top,
                  kOrangeCampus,
                  'En attente de vérification',
                  'Ton permis (${snapshot.data!['numero_permis']}) a bien été '
                      'envoyé. Un administrateur doit le valider avant que tu '
                      'puisses ajouter une voiture.',
                ),
                _formulaire(true),
              ] else ...[
                _bandeau(
                  Icons.info_outline,
                  kBleuCampus,
                  'Permis requis pour conduire',
                  'Pour ajouter une voiture et publier un trajet, envoie ton '
                      'numéro de permis et une photo lisible.',
                ),
                _formulaire(false),
              ],
            ],
          );
        },
      ),
    );
  }
}
 
