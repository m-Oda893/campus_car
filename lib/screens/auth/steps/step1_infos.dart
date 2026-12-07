import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class Step1Infos extends StatelessWidget {
  final TextEditingController prenomController;
  final TextEditingController nomController;
  final TextEditingController telephoneController;
  final TextEditingController dateNaissanceController;
  final bool showErrors;

  const Step1Infos({
    super.key,
    required this.prenomController,
    required this.nomController,
    required this.telephoneController,
    required this.dateNaissanceController,
    this.showErrors = false,
  });

  static final RegExp _phoneRegex = RegExp(r'^(70|75|76|77|78)\d{7}$');
  static const List<String> _moisFr = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];

  void _showDatePicker(BuildContext context) {
    DateTime tempDate = DateTime(2003, 1, 1);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      dateNaissanceController.text =
                      '${tempDate.day} ${_moisFr[tempDate.month - 1]} ${tempDate.year}';
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Valider',
                      style: GoogleFonts.inter(color: const Color(0xFF1E3A5F), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 220,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: tempDate,
                  minimumDate: DateTime(1950),
                  maximumDate: DateTime.now(),
                  onDateTimeChanged: (value) => tempDate = value,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tes infos',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFF1E3A5F)),
          ),
          const SizedBox(height: 24),
          _buildField('Prénom', prenomController, showErrors: showErrors),
          const SizedBox(height: 16),
          _buildField('Nom', nomController, showErrors: showErrors),
          const SizedBox(height: 16),
          _buildField(
            'Téléphone',
            telephoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
            showErrors: showErrors,
            customError: showErrors && telephoneController.text.isNotEmpty && !_phoneRegex.hasMatch(telephoneController.text)
                ? 'Numéro invalide (ex : 77 123 45 67)'
                : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            'Date de naissance',
            dateNaissanceController,
            readOnly: true,
            onTap: () => _showDatePicker(context),
            showErrors: showErrors,
          ),
        ],
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController controller, {
        TextInputType? keyboardType,
        bool readOnly = false,
        VoidCallback? onTap,
        List<TextInputFormatter>? inputFormatters,
        bool showErrors = false,
        String? customError,
      }) {
    final bool isEmpty = controller.text.trim().isEmpty;
    final bool hasError = (showErrors && isEmpty) || customError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          onTap: onTap,
          inputFormatters: inputFormatters,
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
        if (customError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(customError, style: GoogleFonts.inter(fontSize: 12, color: Colors.red)),
          ),
      ],
    );
  }
}