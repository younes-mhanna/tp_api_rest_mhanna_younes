import 'package:flutter/material.dart';

import '../models/publication.dart';
import '../services/publication_service.dart';
import 'ajout_page.dart';
import 'detail_page.dart';

class PublicationsPage extends StatefulWidget {
  final PublicationService? service;

  const PublicationsPage({
    super.key,
    this.service,
  });

  @override
  State<PublicationsPage> createState() => _PublicationsPageState();
}

class _PublicationsPageState extends State<PublicationsPage> {
  static const int _limiteParPage = 10;

  late final PublicationService _service;
  late Future<List<Publication>> publications;

  final List<Publication> _toutesLesPublications = [];
  final TextEditingController _rechercheController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _recherche = '';
  int _pageActuelle = 1;
  bool _chargementPageSuivante = false;
  bool _aPlusDePages = true;
  String? _erreurPagination;
  int _generationChargement = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PublicationService();
    _scrollController.addListener(_onScroll);
    publications = _chargerPremierePage(_generationChargement);
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<Publication>> _chargerPremierePage(int generation) async {
    final resultat = await _service.getPublications(
      page: 1,
      limite: _limiteParPage,
    );

    if (mounted && generation == _generationChargement) {
      _toutesLesPublications
        ..clear()
        ..addAll(resultat);
      _pageActuelle = 1;
      _aPlusDePages = resultat.length == _limiteParPage;
      _chargementPageSuivante = false;
      _erreurPagination = null;
    }

    return resultat;
  }

  void actualiser() {
    setState(() {
      _generationChargement++;
      _pageActuelle = 1;
      _chargementPageSuivante = false;
      _aPlusDePages = true;
      _erreurPagination = null;
      _toutesLesPublications.clear();
      publications = _chargerPremierePage(_generationChargement);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_recherche.trim().isNotEmpty) return;
    if (_chargementPageSuivante || !_aPlusDePages) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _chargerPageSuivante();
    }
  }

  Future<void> _chargerPageSuivante() async {
    if (_chargementPageSuivante ||
        !_aPlusDePages ||
        _recherche.trim().isNotEmpty) {
      return;
    }

    final generation = _generationChargement;
    setState(() {
      _chargementPageSuivante = true;
      _erreurPagination = null;
    });

    try {
      final pageSuivante = _pageActuelle + 1;
      final nouvellesPublications = await _service.getPublications(
        page: pageSuivante,
        limite: _limiteParPage,
      );

      if (!mounted || generation != _generationChargement) return;

      setState(() {
        final idsExistants = _toutesLesPublications.map((p) => p.id).toSet();
        for (final publication in nouvellesPublications) {
          if (idsExistants.add(publication.id)) {
            _toutesLesPublications.add(publication);
          }
        }
        _pageActuelle = pageSuivante;
        _aPlusDePages = nouvellesPublications.length == _limiteParPage;
        _chargementPageSuivante = false;
      });
    } catch (e) {
      if (!mounted || generation != _generationChargement) return;

      setState(() {
        _chargementPageSuivante = false;
        _erreurPagination = '$e';
      });
    }
  }

  Future<void> _ouvrirAjout() async {
    final nouvellePublication = await Navigator.push<Publication>(
      context,
      MaterialPageRoute(
        builder: (_) => AjoutPage(service: widget.service),
      ),
    );

    if (!mounted || nouvellePublication == null) return;

    setState(() {
      _toutesLesPublications.insert(0, nouvellePublication);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Publication créée avec succès (id : ${nouvellePublication.id})',
        ),
      ),
    );
  }

  List<Publication> get _listeFiltree {
    final requete = _recherche.trim().toLowerCase();
    if (requete.isEmpty) {
      return _toutesLesPublications;
    }
    return _toutesLesPublications
        .where((p) => p.titre.toLowerCase().contains(requete))
        .toList();
  }

  Widget _construireMessageVideScrollable(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 80),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      ],
    );
  }

  Widget _construirePiedDePage() {
    if (_chargementPageSuivante) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_erreurPagination != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            Text(
              _erreurPagination!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _chargerPageSuivante,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          'Toutes les publications ont été chargées',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Publications'),
        actions: [
          IconButton(
            onPressed: actualiser,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _ouvrirAjout,
        tooltip: 'Nouvelle publication',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _rechercheController,
              onChanged: (valeur) {
                setState(() {
                  _recherche = valeur;
                });
              },
              decoration: InputDecoration(
                hintText: 'Rechercher par titre...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _recherche.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _rechercheController.clear();
                          setState(() {
                            _recherche = '';
                          });
                        },
                        icon: const Icon(Icons.clear),
                        tooltip: 'Effacer la recherche',
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Publication>>(
              future: publications,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 56,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: actualiser,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final listeFiltree = _listeFiltree;
                final afficherPiedDePage = _recherche.trim().isEmpty &&
                    (_chargementPageSuivante ||
                        _erreurPagination != null ||
                        !_aPlusDePages);

                return RefreshIndicator(
                  onRefresh: () async {
                    actualiser();
                    try {
                      await publications;
                    } catch (_) {
                      // L'erreur est gérée par le FutureBuilder.
                    }
                  },
                  child: _toutesLesPublications.isEmpty
                      ? _construireMessageVideScrollable(
                          'Aucune publication disponible',
                        )
                      : listeFiltree.isEmpty
                          ? _construireMessageVideScrollable(
                              'Aucune publication ne correspond à votre recherche.',
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: listeFiltree.length +
                                  (afficherPiedDePage ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= listeFiltree.length) {
                                  return _construirePiedDePage();
                                }

                                final publication = listeFiltree[index];

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      child: Text('${publication.id}'),
                                    ),
                                    title: Text(
                                      publication.titre,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      publication.contenu,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => DetailPage(
                                            publication: publication,
                                            service: widget.service,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
