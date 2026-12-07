class OnboardingData {
  final String imagePath;
  final String title;
  final String description;

  OnboardingData({
    required this.imagePath,
    required this.title,
    required this.description,
  });
}

final List<OnboardingData> onboardingPages = [
  OnboardingData(
    imagePath: 'assets/images/onboarding1.svg',
    title: 'Partage tes trajets',
    description: 'Tu as une voiture ou tu fais un trajet régulier ? Propose des places à tes camarades.',
  ),
  OnboardingData(
    imagePath: 'assets/images/onboarding2.svg',
    title: 'Trouve ton trajet proche de toi',
    description: 'Recherche un trajet qui correspond à ton itinéraire et rejoins un conducteur proche de toi.',
  ),
  OnboardingData(
    imagePath: 'assets/images/onboarding3.svg',
    title: 'Voyage en toute confiance',
    description: 'Profils vérifiés, avis et notation après chaque trajet pour voyager en sécurité.',
  ),
];