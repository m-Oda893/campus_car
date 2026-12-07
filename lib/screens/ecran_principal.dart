import 'package:flutter/material.dart';
import 'ecran_mes_trajets.dart';
import 'ecran_recherche.dart';
import 'ecran_reservations.dart';
import 'ecran_profil.dart';
import 'dart:async';
import '../services/etat_notifications.dart';


class EcranPrincipal extends StatefulWidget {
  const EcranPrincipal({super.key});

  @override
  State<EcranPrincipal> createState() => _EcranPrincipalState();
}

class _EcranPrincipalState extends State<EcranPrincipal> {
  // Numéro de l'onglet affiché (0 = Accueil, 1 = Mes trajets, ...)
  int _ongletActuel = 0;

  Timer? _minuteur;

  @override
  void initState() {
    super.initState();
    // On repart de zéro (utile si on change de compte)
    EtatNotifications.nonLues.value = 0;
    EtatNotifications.rafraichir();
    // Pas de notification push : on interroge le serveur toutes les 30 secondes
    _minuteur = Timer.periodic(
      const Duration(seconds: 30),
          (_) => EtatNotifications.rafraichir(),
    );
  }

  @override
  void dispose() {
    _minuteur?.cancel(); // on arrête le minuteur quand l'écran disparaît
    super.dispose();
  }

  // Les 4 pages, dans le même ordre que les onglets.
  // Pour l'instant, 3 sont des textes provisoires.
  final List<Widget> _pages = [
    EcranRecherche(),    // à la place de AccueilScreen()
    EcranMesTrajets(),
    const EcranReservations(),
    const EcranProfil(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack affiche UNE seule page à la fois (celle de _ongletActuel)
      // mais garde les autres en vie, donc on ne perd pas leur état.
      body: IndexedStack(
        index: _ongletActuel,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _ongletActuel,
        onDestinationSelected: (numero) {
          setState(() {
            _ongletActuel = numero;
          });
          EtatNotifications.rafraichir(); // chiffre à jour à chaque changement d'onglet
        },
        backgroundColor: Colors.white,
        // La pastille claire derrière l'onglet actif
        indicatorColor: const Color(0xFFE3E9F4),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Color(0xFF1E3A5F)),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car, color: Color(0xFF1E3A5F)),
            label: 'Mes trajets',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_seat_outlined),
            selectedIcon: Icon(Icons.event_seat, color: Color(0xFF1E3A5F)),
            label: 'Réservations',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF1E3A5F)),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}