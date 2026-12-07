import 'package:flutter/material.dart';

const _bleu = Color(0xFF1E3A5F);
const _ambre = Color(0xFFF59E0B);

class EcranPaiement extends StatefulWidget {
  final String titre;
  final String description;
  final int montant;
  final Future<Map<String, dynamic>> Function(String plateforme) onPayer;

  const EcranPaiement({
    super.key,
    required this.titre,
    required this.description,
    required this.montant,
    required this.onPayer,
  });

  @override
  State<EcranPaiement> createState() => _EcranPaiementState();
}

class _EcranPaiementState extends State<EcranPaiement> {
  final _formKey = GlobalKey<FormState>();
  String _plateforme = 'wave';
  bool _enCours = false;
  String? _erreur;
  String? _idTransaction;

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _payer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      await Future.delayed(const Duration(seconds: 2)); // simulation du traitement
      final r = await widget.onPayer(_plateforme);
      if (!mounted) return;
      setState(() {
        _idTransaction = r['id_transaction']?.toString();
        _enCours = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.toString().replaceFirst('Exception: ', '');
        _enCours = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titre),
        backgroundColor: _bleu,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _idTransaction != null ? _succes() : _formulaire(),
      ),
    );
  }

  Widget _succes() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 88),
          const SizedBox(height: 16),
          const Text('Paiement réussi',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('${widget.montant} FCFA',
              style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          Text('Transaction : $_idTransaction',
              style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _bleu,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Terminer'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulaire() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _ambre.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              
            ),
            const SizedBox(height: 20),
            Text(widget.description),
            const SizedBox(height: 20),
            Center(
              child: Text('${widget.montant} FCFA',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: _bleu)),
            ),
            const SizedBox(height: 24),
            const Text('Moyen de paiement',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'wave', label: Text('Wave')),
                  ButtonSegment(
                      value: 'orange_money', label: Text('Orange Money')),
                ],
                selected: {_plateforme},
                onSelectionChanged: (s) =>
                    setState(() => _plateforme = s.first),
              ),
            ),
            const SizedBox(height: 20),
                       const Text(
              'Le paiement sera prélevé sur le numéro de ton compte.',
              style: TextStyle(color: Colors.black54),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(_erreur!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _bleu,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _enCours ? null : _payer,
                child: _enCours
                    ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : Text('Payer ${widget.montant} FCFA'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}