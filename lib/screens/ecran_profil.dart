import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/carte_reservation.dart'; // pour kBleuCampus et kOrangeCampus
import 'auth/welcome_screen.dart';
import 'ecran_mes_informations.dart';
import 'ecran_mes_voitures.dart';
import '../widgets/entete_campus.dart';
import 'ecran_permis.dart';

class EcranProfil extends StatefulWidget {
  const EcranProfil({super.key});

  @override
  State<EcranProfil> createState() => _EcranProfilState();
}

class _EcranProfilState extends State<EcranProfil>
{
  Map<String, dynamic>? _profil; // les données reçues du serveur
  String? _erreur;               // message si le chargement échoue
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  // silencieux = true : on recharge sans afficher le cercle de chargement
  Future<void> _charger({bool silencieux = false}) async {
    if (!silencieux) {
      setState(() {
        _chargement = true;
        _erreur = null;
      });
    }
    try {
      final profil = await ApiService.monProfil();
      if (!mounted) return;
      setState(() {
        _profil = profil;
        _erreur = null;
        _chargement = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _chargement = false;
      });
    }
  }

  Future<void> _deconnexion() async {
    await ApiService.deconnexion(); // efface le token sur le téléphone
    if (!mounted) return;
    // On vide l'historique pour que "retour" ne ramène pas dans l'appli
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  // Fenêtre native "À propos" fournie par Flutter
  void _aPropos() {
    showAboutDialog(
      context: context,
      applicationName: 'CampusCar',
      applicationVersion: '1.0.0',
      applicationIcon: Icon(Icons.directions_car, color: kBleuCampus, size: 40),
      applicationLegalese: '© 2026 CampusCar',
      children: const [
        SizedBox(height: 12),
        Text('Application de covoiturage universitaire.'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
          ? _vueErreur()
          : _contenu(),
    );
  }

    // Icône d'avertissement avec pastille : le détail s'affiche au toucher
  Widget _bandeauAnnulations(Map<String, dynamic> p) {
    final n = (p['annulations_tardives'] ?? 0) as int;
    if (n == 0) return const SizedBox.shrink();
    final suspendu = p['suspendu'] == true;
    final couleur = suspendu ? const Color(0xFFB42318) : kOrangeCampus;
    final icone = suspendu ? Icons.block : Icons.warning_amber_rounded;
    final message = suspendu
        ? 'Compte suspendu : $n annulations tardives. Tu ne peux plus réserver ni publier de trajet.'
        : '$n annulation${n > 1 ? 's' : ''} tardive${n > 1 ? 's' : ''}. À 3, ton compte sera suspendu.';
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Avertissements',
              icon: Icon(icone, color: couleur, size: 28),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  icon: Icon(icone, color: couleur),
                  title: const Text('Avertissements'),
                  content: Text(message),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
                child: Text(
                  '$n',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Si le chargement échoue ----------
  Widget _vueErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
            const SizedBox(height: 8),
            // On garde la déconnexion ici : utile si le token a expiré
            TextButton(onPressed: _deconnexion, child: const Text('Se déconnecter')),
          ],
        ),
      ),
    );
  }

  // ---------- Écran normal ----------
  Widget _contenu() {
    final p = _profil!;
    final prenom = (p['first_name'] ?? '').toString();
    final nom = (p['last_name'] ?? '').toString();
    final photo = p['photo'] as String?; // null si pas de photo
    final roles = List<String>.from(p['roles'] ?? []);

    return Column(
      children: [
        Stack(
          children: [
            _entete(prenom, nom, photo, roles),
            Positioned(
              top: MediaQuery.of(context).padding.top + 4,
              left: 0,
              right: 0,
              child: _bandeauAnnulations(p),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child:
                Column(
                  children: [
                    _ligne(
                      icone: Icons.person_outline,
                      titre: 'Mes informations',
                      sousTitre: 'Nom, prénom, téléphone, email…',
                      onTap: () async {
                        final misAJour =
                        await Navigator.push<Map<String, dynamic>>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EcranMesInformations(profil: p),
                          ),
                        );

                        if (misAJour != null && mounted) {
                          setState(() => _profil = misAJour);
                        }
                      },
                    ),
                    const Divider(height: 1),
                     _ligne(
                      icone: Icons.badge_outlined,
                      titre: 'Mon permis',
                      sousTitre: 'Envoyer mon permis et suivre sa vérification',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const EcranPermis()),
                      ),
                    ),
                    const Divider(height: 1),
                    _ligne(
                      icone: Icons.directions_car_outlined,
                      titre: 'Mes voitures',
                      sousTitre: 'Voir ou ajouter un véhicule',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EcranMesVoitures(),
                          ),
                        );

                        // Actualiser le profil au retour
                        if (mounted) {
                          _charger(silencieux: true);
                        }
                      },
                    ),
                    const Divider(height: 1),
                    _ligne(
                      icone: Icons.info_outline,
                      titre: 'À propos de CampusCar',
                      sousTitre: 'Version et informations',
                      onTap: _aPropos,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _bandeau(),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
                onPressed: _deconnexion,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- En-tête bleu : photo, nom, pastilles de rôle ----------
  Widget _entete(String prenom, String nom, String? photo, List<String> roles) {
    return EnteteCampus(
      titre: 'Mon profil',
      contenu: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white24,
            backgroundImage: photo != null ? NetworkImage(photo) : null,
            // Affiche la cause dans la console si l'image ne charge pas
            onBackgroundImageError: photo != null
                ? (erreur, _) => debugPrint('Photo KO ($photo) : $erreur')
                : null,
            child: photo == null
                ? Text(_initiales(prenom, nom),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold))
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$prenom $nom',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: roles.map(_pastille).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initiales(String prenom, String nom) {
    final a = prenom.isNotEmpty ? prenom[0] : '';
    final b = nom.isNotEmpty ? nom[0] : '';
    return (a + b).toUpperCase();
  }

  // Petite pastille "Passager" ou "Chauffeur"
  Widget _pastille(String role) {
    final estChauffeur = role == 'chauffeur';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: estChauffeur ? kOrangeCampus : Colors.white24,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(estChauffeur ? Icons.directions_car : Icons.person,
              size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(estChauffeur ? 'Chauffeur' : 'Passager',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // Une ligne de rubrique (icône, titre, sous-titre, flèche)
  Widget _ligne({
    required IconData icone,
    required String titre,
    required String sousTitre,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icone, color: kBleuCampus),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(sousTitre),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  // Bandeau décoratif
  Widget _bandeau() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.eco_outlined, color: kOrangeCampus, size: 32),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ensemble, pour une mobilité plus durable',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('Moins de voitures, plus de solidarité !'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}