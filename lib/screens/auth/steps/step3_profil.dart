import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

class Step3Profil extends StatelessWidget {
  final File? profileImage;
  final ValueChanged<File> onImageSelected;
  final bool showErrors;

  const Step3Profil({
    super.key,
    required this.profileImage,
    required this.onImageSelected,
    this.showErrors = false,
  });

  Future<void> _showPicker(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text('Caméra', style: GoogleFonts.inter()),
              onTap: () async {
                Navigator.pop(context);
                final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80);
                if (picked != null) onImageSelected(File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('Galerie', style: GoogleFonts.inter()),
              onTap: () async {
                Navigator.pop(context);
                final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
                if (picked != null) onImageSelected(File(picked.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasError = showErrors && profileImage == null;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ton profil',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFF1E3A5F)),
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: () => _showPicker(context),
              child: Container(
                height: 140,
                width: 140,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  shape: BoxShape.circle,
                  image: profileImage != null
                      ? DecorationImage(image: FileImage(profileImage!), fit: BoxFit.cover)
                      : null,
                  border: Border.all(color: hasError ? Colors.red : Colors.grey.shade300, width: hasError ? 2 : 1),
                ),
                child: profileImage == null
                    ? Icon(Icons.camera_alt_outlined, size: 36, color: Colors.grey.shade500)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              hasError ? 'Une photo de profil est requise' : 'Ajoute une photo de profil',
              style: GoogleFonts.inter(fontSize: 13, color: hasError ? Colors.red : Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }
}