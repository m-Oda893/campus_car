import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utilitaires/validateurs.dart';

class Step4Motdepasse extends StatefulWidget {
  final TextEditingController motDePasseController;
  final TextEditingController confirmationController;
  final bool showErrors;

  const Step4Motdepasse({
    super.key,
    required this.motDePasseController,
    required this.confirmationController,
    this.showErrors = false,
  });

  @override
  State<Step4Motdepasse> createState() => _Step4MotdepasseState();
}

class _Step4MotdepasseState extends State<Step4Motdepasse> {
  bool _masquerMotDePasse = true;
  bool _masquerConfirmation = true;

  @override
  Widget build(BuildContext context) {
    final String? erreurMotDePasse = widget.showErrors
        ? Validateurs.motDePasseCreation(widget.motDePasseController.text)
        : null;
    final String? erreurConfirmation = widget.showErrors
        ? Validateurs.confirmationMotDePasse(
      widget.confirmationController.text,
      widget.motDePasseController.text,
    )
        : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ton mot de passe',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFF1E3A5F)),
          ),
          const SizedBox(height: 8),
          Text(
            'Minimum ${Validateurs.longueurMinMotDePasse} caractères.',
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          _buildField(
            'Mot de passe',
            widget.motDePasseController,
            masque: _masquerMotDePasse,
            onToggle: () => setState(() => _masquerMotDePasse = !_masquerMotDePasse),
            messageErreur: erreurMotDePasse,
          ),
          const SizedBox(height: 16),
          _buildField(
            'Confirmer le mot de passe',
            widget.confirmationController,
            masque: _masquerConfirmation,
            onToggle: () => setState(() => _masquerConfirmation = !_masquerConfirmation),
            messageErreur: erreurConfirmation,
          ),
        ],
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController controller, {
        required bool masque,
        required VoidCallback onToggle,
        String? messageErreur,
      }) {
    final bool hasError = messageErreur != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          obscureText: masque,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.inter(color: hasError ? Colors.red : Colors.grey.shade600),
            filled: true,
            fillColor: Colors.white,
            suffixIcon: IconButton(
              icon: Icon(masque ? Icons.visibility_off : Icons.visibility),
              onPressed: onToggle,
            ),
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
}