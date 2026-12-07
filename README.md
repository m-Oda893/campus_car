# CampusCar : application mobile

CampusCar est une application de covoiturage pour les étudiants de l'UCAD (Dakar).
Elle met en relation des chauffeurs et des passagers qui font le même trajet vers le campus.
Cette application mobile (Flutter) communique avec l'API Django du dépôt
[campuscar_backend](https://github.com/m-Oda893/campuscar_backend).

## Problème résolu

Les déplacements quotidiens vers l'UCAD représentent un défi pour de nombreux étudiants,
notamment ceux qui résident en banlieue : embouteillages, durée des trajets, saturation des
transports en commun et coût des alternatives. CampusCar permet à un étudiant qui a une voiture
de proposer ses places, et aux autres de réserver à un prix encadré.

## Fonctionnalités

- Inscription en plusieurs étapes (infos, communauté, profil, mot de passe) et connexion
- Recherche de trajets par zone de départ et d'arrivée
- Publication de trajets par les chauffeurs, gestion de leurs voitures
- Envoi et vérification du permis de conduire
- Réservation de places, suivi des réservations (en attente, confirmée)
- Paiement de la caution et des places [simulé]
- Notifications
- Notation du chauffeur à la fin du trajet
- Consultation et modification du profil

## Technologies

- Flutter / Dart
- Communication avec une API REST (package `http`)
- Authentification par token, conservé sur le téléphone (`shared_preferences`)
- Backend : Django REST Framework + PostgreSQL

## Lancer le projet

Prérequis : Flutter installé, et le backend démarré (voir le README de
[campuscar_backend](https://github.com/m-Oda893/campuscar_backend)).

```bash
git clone https://github.com/m-Oda893/campus_car.git
cd campus_car
flutter pub get
flutter run
```

### Connecter l'application au backend

L'adresse de l'API est définie dans `lib/services/api_service.dart` (`baseUrl`).
Selon ta configuration :

- **Téléphone branché en USB** (valeur par défaut, `http://127.0.0.1:8000/api`) :
  `adb reverse tcp:8000 tcp:8000`
- **Émulateur Android** : remplace par `http://10.0.2.2:8000/api`
- **Téléphone en Wi-Fi** : utilise l'adresse IP locale de ton ordinateur,
  par exemple `http://192.168.1.10:8000/api`

### Comptes de démonstration

Le backend fournit des comptes de test (mot de passe commun `Demo1234!`),
par exemple `demo_chauffeur` et `demo_passager`. Voir le README du backend.

## Captures d'écran

<p>
   <img src="docs/screenshots/recherche.jpeg" width="200" />
  <img src="docs/screenshots/publication.jpeg" width="200" />
  <img src="docs/screenshots/reservation.jpeg" width="200" />
  <img src="docs/screenshots/notifications.jpeg" width="200" />
  <img src="docs/screenshots/signalement.jpeg" width="200" />
  <img src="docs/screenshots/permis.jpeg" width="200" />
  <img src="docs/screenshots/note.jpeg" width="200" />
</p>

## Auteure

Oda, étudiante en Licence 3 Informatique à l'UCAD.
https://github.com/m-Oda893