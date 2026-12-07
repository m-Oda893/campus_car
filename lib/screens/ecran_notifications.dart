import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart' show kBleuCampus, kOrangeCampus;

class EcranNotifications extends StatefulWidget {
  const EcranNotifications({super.key});

  @override
  State<EcranNotifications> createState() => _EcranNotificationsState();
}

class _EcranNotificationsState extends State<EcranNotifications> {
  late Future<List<dynamic>> _notifs;

  @override
  void initState() {
    super.initState();
    _notifs = ApiService.mesNotifications();
  }

  void _recharger() {
    setState(() {
      _notifs = ApiService.mesNotifications();
    });
  }

  // Icône et couleur selon le type de notification
  (IconData, Color) _style(String type) {
    switch (type) {
      case 'demande_recue':
        return (Icons.person_add_alt_1, kBleuCampus);
      case 'demande_confirmee':
        return (Icons.check_circle, const Color(0xFF1B7F3B));
      case 'demande_refusee':
        return (Icons.cancel, const Color(0xFFB42318));
      case 'reservation_annulee':
      case 'trajet_annule':
        return (Icons.block, const Color(0xFF5B6675));
      case 'trajet_termine':
        return (Icons.star, kOrangeCampus);
      default:
        return (Icons.notifications, kBleuCampus);
    }
  }

  // "2026-10-25T22:46:57Z" -> "Il y a 5 min"
  String _quand(String iso) {
    final diff = DateTime.now().difference(DateTime.parse(iso).toLocal());
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    return 'Il y a ${diff.inDays} j';
  }

  Future<void> _ouvrir(Map<String, dynamic> n) async {
    if (n['lue'] == true) return;
    try {
      await ApiService.marquerNotificationLue(n['id'] as int);
      _recharger();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _toutLire() async {
    try {
      await ApiService.toutMarquerLu();
      _recharger();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleuCampus,
        foregroundColor: Colors.white,
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: _toutLire,
            child: const Text('Tout lire',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _notifs,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final liste = snapshot.data!;
          // Tirer vers le bas pour actualiser (pas de notification push)
          return RefreshIndicator(
            onRefresh: () async {
              _recharger();
              await _notifs;
            },
            child: liste.isEmpty
                ? ListView(children: const [
              SizedBox(height: 200),
              Center(child: Text('Aucune notification')),
            ])
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: liste.length,
              itemBuilder: (context, i) {
                final n = liste[i] as Map<String, dynamic>;
                final lue = n['lue'] == true;
                final (icone, couleur) = _style(n['type'] as String);
                return GestureDetector(
                  onTap: () => _ouvrir(n),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      // Non lue : fond bleu clair. Lue : fond blanc.
                      color: lue ? Colors.white : const Color(0xFFEEF3FA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE3E9F2)),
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
                              Text(
                                n['message'] as String,
                                style: TextStyle(
                                  fontWeight: lue
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(_quand(n['cree_le'] as String),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black45)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}