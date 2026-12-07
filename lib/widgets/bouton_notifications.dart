import 'package:flutter/material.dart';
import '../screens/ecran_notifications.dart';
import '../services/etat_notifications.dart';
import 'carte_reservation.dart' show kOrangeCampus;

class BoutonNotifications extends StatelessWidget {
  const BoutonNotifications({super.key});

  Future<void> _ouvrir(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EcranNotifications()),
    );
    EtatNotifications.rafraichir(); // au retour, la pastille se met à jour
  }

  @override
  Widget build(BuildContext context) {
    // ValueListenableBuilder redessine la cloche quand le chiffre change
    return ValueListenableBuilder<int>(
      valueListenable: EtatNotifications.nonLues,
      builder: (context, nonLues, _) {
        return IconButton(
          onPressed: () => _ouvrir(context),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_outlined),
              if (nonLues > 0)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: kOrangeCampus, shape: BoxShape.circle),
                    child: Text(
                      nonLues > 9 ? '9+' : '$nonLues',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}