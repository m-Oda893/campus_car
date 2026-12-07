import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_trajet.dart';
import 'ecran_creer_trajet.dart';
import 'ecran_details_trajet.dart';
import '../widgets/bouton_notifications.dart';



class EcranMesTrajets extends StatefulWidget {
  const EcranMesTrajets({super.key});

  @override
  State<EcranMesTrajets> createState() => _EcranMesTrajetsState();
}

class _EcranMesTrajetsState extends State<EcranMesTrajets> {
  // "Future" = une réponse qui n'est pas encore arrivée
  late Future<List<dynamic>> _trajets;

  @override
  void initState() {
    super.initState();
    // On lance la demande une seule fois, à l'ouverture de l'écran
    _trajets = ApiService.mesTrajets();
  }

  // Relance le chargement des trajets puis redessine l'écran
  void _recharger() {
    setState(() {
      _trajets = ApiService.mesTrajets();
    });
  }

  Future<void> _annulerTrajet(Map<String, dynamic> trajet) async {
    // On demande confirmation : l'action est définitive
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler ce trajet ?'),
        content: const Text(
          'Les réservations en attente ou confirmées seront annulées. '
              'Cette action est définitive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Non, le garder'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB42318)),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
    // Si elle a fermé la boîte sans confirmer, on s'arrête là
    if (confirme != true || !mounted) return;

    try {
      await ApiService.annulerTrajet(trajet['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Trajet annulé.')));
      _recharger(); // la carte passera au badge "Annulé"
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _terminerTrajet(Map<String, dynamic> trajet) async {
    // Confirmation : les demandes en attente seront annulées
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminer ce trajet ?'),
        content: const Text(
          'Les demandes encore en attente seront annulées. '
              'Les passagers confirmés pourront te noter.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Pas encore'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Oui, terminer'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    try {
      await ApiService.terminerTrajet(trajet['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Trajet terminé.')));
      _recharger(); // la carte passera au badge "Terminé"
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }


  Future<void> _modifierTrajet(Map<String, dynamic> trajet) async {
    // On ouvre le formulaire prérempli et on attend son résultat
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EcranCreerTrajet(trajet: trajet)),
    );
    if (modifie != true || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Trajet modifié.')));
    _recharger();
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A5F),
        foregroundColor: Colors.white,
        title: const Text('Mes trajets'),
        actions: const [BoutonNotifications()],
      ),

      //bouton flottant

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFF59E0B),
        foregroundColor: Colors.black87,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau trajet'),
        onPressed: () async {
          // On ouvre le formulaire et on attend son résultat
          final cree = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EcranCreerTrajet()),
          );
          // S'il renvoie true, on recharge la liste depuis l'API
          if (cree == true) {
            setState(() {
              _trajets = ApiService.mesTrajets();
            });
          }
        },
      ),

      // FutureBuilder surveille la réponse et redessine l'écran
      // selon l'état : en attente, erreur ou données reçues
      body: FutureBuilder<List<dynamic>>(
        future: _trajets,
        builder: (context, snapshot) {
          // En attente : on affiche un cercle qui tourne
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Erreur : on affiche le message
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          // Données reçues
          final trajets = snapshot.data!;
          if (trajets.isEmpty) {
            return const Center(child: Text("Tu n'as pas encore de trajet"));
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: trajets.length,
            itemBuilder: (context, i) {
              return CarteTrajet(
                trajet: trajets[i],
                onAnnuler: () => _annulerTrajet(trajets[i] as Map<String, dynamic>),
                onTerminer: () => _terminerTrajet(trajets[i] as Map<String, dynamic>),
                onModifier: () => _modifierTrajet(trajets[i] as Map<String, dynamic>),
                onDetails: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EcranDetailsTrajet(
                        trajet: trajets[i],
                        peutReserver: false,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}