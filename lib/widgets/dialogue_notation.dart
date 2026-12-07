import 'package:flutter/material.dart';
import 'carte_reservation.dart' show kOrangeCampus;

// Ce que la boîte de dialogue renvoie quand on appuie sur « Envoyer »
class ResultatNotation {
  final int note;
  final String commentaire;
  ResultatNotation(this.note, this.commentaire);
}

// Ouvre la boîte. Renvoie null si la personne choisit « Plus tard ».
Future<ResultatNotation?> afficherDialogueNotation(
    BuildContext context, String nomChauffeur) {
  return showDialog<ResultatNotation>(
    context: context,
    builder: (_) => DialogueNotation(nomChauffeur: nomChauffeur),
  );
}

// StatefulWidget : il garde la note choisie même si le clavier s'ouvre
class DialogueNotation extends StatefulWidget {
  final String nomChauffeur;
  const DialogueNotation({super.key, required this.nomChauffeur});

  @override
  State<DialogueNotation> createState() => _DialogueNotationState();
}

class _DialogueNotationState extends State<DialogueNotation> {
  int _note = 0; // 0 = rien choisi
  final _commentaire = TextEditingController();

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Noter ${widget.nomChauffeur}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return GestureDetector(
                onTap: () => setState(() => _note = i + 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    i < _note ? Icons.star : Icons.star_border,
                    color: kOrangeCampus,
                    size: 40,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentaire,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Commentaire (facultatif)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Plus tard'),
        ),
        ElevatedButton(
          // Désactivé tant qu'aucune étoile n'est choisie
          onPressed: _note == 0
              ? null
              : () => Navigator.pop(
              context, ResultatNotation(_note, _commentaire.text.trim())),
          child: const Text('Envoyer'),
        ),
      ],
    );
  }
}