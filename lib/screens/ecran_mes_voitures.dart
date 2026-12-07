import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart' show kBleuCampus, kOrangeCampus;
import 'ecran_ajouter_voiture.dart';

class EcranMesVoitures extends StatefulWidget {
  const EcranMesVoitures({super.key});

  @override
  State<EcranMesVoitures> createState() => _EcranMesVoituresState();
}

class _EcranMesVoituresState extends State<EcranMesVoitures> {
  late Future<List<dynamic>> _voitures;

  @override
  void initState() {
    super.initState();
    _recharger();
  }

  void _recharger() {
    // Accolades obligatoires : setState n'accepte pas qu'on lui renvoie un Future
    setState(() {
      _voitures = ApiService.mesVoitures();
    });
  }

  Future<void> _ajouter() async {
    // On attend le retour de l'écran d'ajout : true = il faut recharger la liste
    final ajoutee = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EcranAjouterVoiture()),
    );
    if (ajoutee == true) _recharger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: kBleuCampus,
        foregroundColor: Colors.white,
        title: const Text('Mes voitures'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kOrangeCampus,
        foregroundColor: Colors.white,
        onPressed: _ajouter,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _voitures,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final voitures = snapshot.data ?? [];
          if (voitures.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tu n\'as pas encore de voiture.\n'
                      'Ajoutes-en une pour pouvoir publier un trajet.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: voitures.length,
            itemBuilder: (context, i) {
              final v = voitures[i] as Map<String, dynamic>;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE3E9F2)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.directions_car, color: kBleuCampus),
                  title: Text('${v['marque']} ${v['modele']}',
                          style: const TextStyle(
                          fontWeight: FontWeight.w600, color: kBleuCampus)),
                  subtitle: Text(
                      '${v['couleur']} · ${v['matricule']} · ${v['nbre_place']} places'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}