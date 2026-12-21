import 'package:flutter/material.dart';

import '../services/publication_service.dart';

class AjoutPage extends StatefulWidget {
  final PublicationService? service;

  const AjoutPage({
    super.key,
    this.service,
  });

  @override
  State<AjoutPage> createState() => _AjoutPageState();
}

class _AjoutPageState extends State<AjoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _titreController = TextEditingController();
  final _contenuController = TextEditingController();

  late final PublicationService _service;
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PublicationService();
  }

  @override
  void dispose() {
    _titreController.dispose();
    _contenuController.dispose();
    super.dispose();
  }

  Future<void> _soumettre() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _enCours = true;
    });

    try {
      final nouvellePublication = await _service.creerPublication(
        _titreController.text.trim(),
        _contenuController.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context, nouvellePublication);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enCours = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle publication'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titreController,
                enabled: !_enCours,
                decoration: const InputDecoration(
                  labelText: 'Titre',
                  hintText: 'Saisissez le titre de la publication',
                  border: OutlineInputBorder(),
                ),
                validator: (valeur) {
                  if (valeur == null || valeur.trim().isEmpty) {
                    return 'Veuillez saisir un titre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contenuController,
                enabled: !_enCours,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Contenu',
                  hintText: 'Saisissez le contenu de la publication',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (valeur) {
                  if (valeur == null || valeur.trim().isEmpty) {
                    return 'Veuillez saisir le contenu';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _enCours ? null : _soumettre,
                icon: _enCours
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text('Publier'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
