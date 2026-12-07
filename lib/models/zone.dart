class Zone {
  final String nom;
  final List<String> alias;
  final double? latitude;
  final double? longitude;

  Zone({required this.nom, required this.alias, this.latitude, this.longitude});

  factory Zone.fromJson(Map<String, dynamic> json) => Zone(
    nom: json['nom'],
    alias: List<String>.from(json['alias'] ?? []),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  /// Vrai si ce que tape l'utilisateur correspond au nom ou à un alias.
  bool correspond(String texte) {
    final t = texte.toLowerCase().trim();
    if (t.isEmpty) return false;
    return nom.toLowerCase().contains(t) ||
        alias.any((a) => a.toLowerCase().contains(t));
  }
}