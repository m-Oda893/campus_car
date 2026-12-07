import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart';

class EcranReservations extends StatefulWidget {
  const EcranReservations({super.key});

  @override
  State<EcranReservations> createState() => _EcranReservationsState();
}

class _EcranReservationsState extends State<EcranReservations> {
  // On garde les deux chargements dans des variables
  // pour pouvoir les relancer quand on veut (après une action)
  late Future<List<dynamic>> _mesReservations;
  late Future<List<dynamic>> _demandesRecues;

  @override

  // Relance les deux appels à l'API puis redessine l'écran
  // Appelée une seule fois, quand l'écran est créé
  @override
  void initState() {
    super.initState();
    _recharger(); // remplit les deux variables avant le premier affichage
  }

  void _recharger() {

    setState(() {
      _mesReservations = ApiService.mesReservations();
      _demandesRecues = ApiService.reservationsRecues();
    });
  }

  @override
  Widget build(BuildContext context) {

    // 2 onglets : passager et chauffeur
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FB), // fond clair, les cartes blanches ressortent
        appBar: AppBar(
          backgroundColor: kBleuCampus,
          foregroundColor: Colors.white,
          title: const Text('Réservations'),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: kOrangeCampus,
            indicatorWeight: 3,
            tabs: [
              const Tab(text: 'Mes réservations'),
              Tab(
                // On réutilise le même chargement que la liste du dessous
                child: FutureBuilder<List<dynamic>>(
                  future: _demandesRecues,
                  builder: (context, snapshot) {
                    // On compte seulement les demandes encore en attente
                    final n = (snapshot.data ?? [])
                        .where((r) => r['statut'] == 'en_attente')
                        .length;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Demandes reçues'),
                        if (n > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: kOrangeCampus,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('$n',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _liste(_mesReservations, 'Tu n\'as aucune réservation.', coteChauffeur: false),
            _liste(_demandesRecues, 'Aucune demande reçue.', coteChauffeur: true),
          ],
        ),
      ),
    );
  }

  // Une liste générique : on lui donne le chargement et le message "vide"
  Widget _liste(Future<List<dynamic>> chargement, String messageVide,
      {required bool coteChauffeur}) {
    return FutureBuilder<List<dynamic>>(
      future: chargement,
      builder: (context, snapshot) {
        // 1) en cours de chargement
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        // 2) erreur (serveur éteint, mauvaise IP...)
        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}'));
        }
        // 3) liste vide
        final reservations = snapshot.data ?? [];
        if (reservations.isEmpty) {
          return Center(child: Text(messageVide));
        }
        // 4) on affiche les réservations (carte provisoire pour l'instant)
        return RefreshIndicator(
          onRefresh: () async => _recharger(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reservations.length,
            itemBuilder: (context, i) => CarteReservation(
              reservation: reservations[i] as Map<String, dynamic>,
              coteChauffeur: coteChauffeur,
              onChange: _recharger,
            ),
          ),
        );
      },
    );
  }
}