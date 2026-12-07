import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utilitaires/validateurs.dart';

class Step2Communaute extends StatelessWidget {
  final String? typePersonnel;
  final ValueChanged<String?> onTypeChanged;
  final TextEditingController identifiantController;
  final TextEditingController mailInstitutionnelController;
  final bool showErrors;

  const Step2Communaute({
    super.key,
    required this.typePersonnel,
    required this.onTypeChanged,
    required this.identifiantController,
    required this.mailInstitutionnelController,
    this.showErrors = false,
  });

  bool get _hasAtLeastOne =>
      identifiantController.text.trim().isNotEmpty || mailInstitutionnelController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final bool typeError = showErrors && typePersonnel == null;
    final bool contactError = showErrors && !_hasAtLeastOne;

    // Erreur de format : seulement si le champ est rempli
    final String? erreurIdentifiant =
    showErrors && identifiantController.text.trim().isNotEmpty
        ? Validateurs.numeroCarte(identifiantController.text)
        : null;
    final String? erreurMail =
    showErrors && mailInstitutionnelController.text.trim().isNotEmpty
        ? Validateurs.emailInstitutionnel(mailInstitutionnelController.text)
        : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ta communauté',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFF1E3A5F)),
          ),
          const SizedBox(height: 24),
          _buildOption('Étudiant', typeError),
          _buildOption('Personnel', typeError),
          const SizedBox(height: 20),
          Text(
            'Renseigne au moins un des deux champs ci-dessous',
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          _buildField(
            'Identifiant (numéro de carte)',
            identifiantController,
            contactError || erreurIdentifiant != null,
            messageErreur: erreurIdentifiant,
          ),
          const SizedBox(height: 16),
          _buildField(
            'Email institutionnel (optionnel)',
            mailInstitutionnelController,
            contactError || erreurMail != null,
            keyboardType: TextInputType.emailAddress,
            messageErreur: erreurMail,
          ),
          if (contactError)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text('Au moins un des deux est requis', style: GoogleFonts.inter(fontSize: 12, color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController controller,
      bool hasError, {
        TextInputType? keyboardType,
        String? messageErreur,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.inter(color: hasError ? Colors.red : Colors.grey.shade600),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: hasError ? Colors.red : Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: hasError ? Colors.red : const Color(0xFF1E3A5F)),
            ),
          ),
        ),
        if (messageErreur != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(messageErreur, style: GoogleFonts.inter(fontSize: 12, color: Colors.red)),
          ),
      ],
    );
  }

  Widget _buildOption(String value, bool typeError) {
    final bool isSelected = typePersonnel == value;
    return GestureDetector(
      onTap: () => onTypeChanged(value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF1E3A5F) : (typeError ? Colors.red : Colors.grey.shade300),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF1E3A5F) : (typeError ? Colors.red : Colors.grey),
            ),
            const SizedBox(width: 12),
            Text(value, style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF1E3A5F))),
          ],
        ),
      ),
    );
  }
}