class Validateurs {
  static final RegExp _regexEmail =
  RegExp(r'^[\w.\-]+@ucad\.edu\.sn$', caseSensitive: false);

  // 4 chiffres + 5 caractères alphanumériques (ex : 20232D9UJ)
  static final RegExp _regexCarte = RegExp(r'^\d{4}[A-Za-z0-9]{5}$');

  static const int longueurMinMotDePasse = 8;

  /// Champ unique : email institutionnel OU numéro de carte
  static String? identifiant(String? valeur) {
    final v = valeur?.trim() ?? '';
    if (v.isEmpty) return 'Renseigne ton email ou ton numéro de carte';

    if (v.contains('@')) {
      return _regexEmail.hasMatch(v)
          ? null
          : 'Utilise ton email institutionnel (@ucad.edu.sn)';
    }

    return _regexCarte.hasMatch(v)
        ? null
        : 'Numéro de carte invalide (ex : 20232D9UJ)';
  }

  /// Pour l'inscription : l'email doit être institutionnel
  static String? emailInstitutionnel(String? valeur) {
    final v = valeur?.trim() ?? '';
    if (v.isEmpty) return 'Renseigne ton email institutionnel';
    return _regexEmail.hasMatch(v)
        ? null
        : 'Utilise ton email institutionnel (@ucad.edu.sn)';
  }

  /// Pour l'inscription : le numéro de carte seul
  static String? numeroCarte(String? valeur) {
    final v = valeur?.trim() ?? '';
    if (v.isEmpty) return 'Renseigne ton numéro de carte';
    return _regexCarte.hasMatch(v)
        ? null
        : 'Numéro de carte invalide (ex : 20232D9UJ)';
  }

  /// Pour la connexion : le mot de passe ne doit pas être vide
  static String? motDePasse(String? valeur) {
    if (valeur == null || valeur.isEmpty) return 'Entre ton mot de passe';
    return null;
  }

  /// Pour l'inscription : minimum 8 caractères
  static String? motDePasseCreation(String? valeur) {
    if (valeur == null || valeur.isEmpty) return 'Choisis un mot de passe';
     if (valeur.length < longueurMinMotDePasse) {
      return 'Minimum $longueurMinMotDePasse caractères';
    }
    return null;
  }

  /// Pour l'inscription : la confirmation doit être identique
  static String? confirmationMotDePasse(String? valeur, String motDePasse) {
    if (valeur == null || valeur.isEmpty) return 'Confirme ton mot de passe';
    if (valeur != motDePasse) return 'Les mots de passe ne correspondent pas';
    return null;
  }

  /// Normalise l'identifiant avant l'envoi au backend
  static String normaliserIdentifiant(String valeur) {
    final v = valeur.trim();
    return v.contains('@') ? v.toLowerCase() : v.toUpperCase();
  }
}