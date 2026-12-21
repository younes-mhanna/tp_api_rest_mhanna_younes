import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/publication.dart';

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class PublicationService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const Duration _delaiMaximal = Duration(seconds: 10);

  final http.Client? _client;

  PublicationService({this._client});

  Future<http.Response> _get(Uri url) {
    final client = _client;
    final requete = client != null ? client.get(url) : http.get(url);
    return requete.timeout(_delaiMaximal);
  }

  Future<http.Response> _post(
    Uri url, {
    required Map<String, String> headers,
    required String body,
  }) {
    final client = _client;
    final requete = client != null
        ? client.post(url, headers: headers, body: body)
        : http.post(url, headers: headers, body: body);
    return requete.timeout(_delaiMaximal);
  }

  Future<List<Publication>> getPublications({
    int limite = 10,
    int page = 1,
  }) async {
    final url = Uri.parse('$baseUrl/posts?_page=$page&_limit=$limite');

    try {
      final reponse = await _get(url);

      if (reponse.statusCode == 200) {
        final donnees = jsonDecode(reponse.body) as List<dynamic>;
        return donnees
            .map((e) => Publication.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (reponse.statusCode == 404) {
        throw const ApiException('Ressource introuvable (erreur HTTP 404).');
      } else {
        throw ApiException(
          'Erreur du serveur (code HTTP ${reponse.statusCode}).',
        );
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Aucune connexion Internet. Vérifiez votre réseau puis réessayez.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le délai de connexion a expiré (10 secondes). Veuillez réessayer.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Impossible de joindre le serveur. Vérifiez votre connexion Internet.',
      );
    } on FormatException {
      throw const ApiException(
        'Les données reçues du serveur sont invalides.',
      );
    } catch (_) {
      throw const ApiException(
        'Une erreur inattendue est survenue lors du chargement des publications.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getCommentaires(int idPublication) async {
    final url = Uri.parse('$baseUrl/posts/$idPublication/comments');

    try {
      final reponse = await _get(url);

      if (reponse.statusCode == 200) {
        final liste = jsonDecode(reponse.body) as List<dynamic>;
        return liste.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } else if (reponse.statusCode == 404) {
        throw const ApiException('Ressource introuvable (erreur HTTP 404).');
      } else {
        throw ApiException(
          'Erreur du serveur (code HTTP ${reponse.statusCode}).',
        );
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Aucune connexion Internet. Vérifiez votre réseau puis réessayez.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le délai de connexion a expiré (10 secondes). Veuillez réessayer.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Impossible de joindre le serveur. Vérifiez votre connexion Internet.',
      );
    } on FormatException {
      throw const ApiException(
        'Les données reçues du serveur sont invalides.',
      );
    } catch (_) {
      throw const ApiException(
        'Une erreur inattendue est survenue lors du chargement des commentaires.',
      );
    }
  }

  Future<Publication> creerPublication(String titre, String contenu) async {
    final url = Uri.parse('$baseUrl/posts');

    try {
      final reponse = await _post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'title': titre,
          'body': contenu,
          'userId': 1,
        }),
      );

      if (reponse.statusCode == 201) {
        final json = jsonDecode(reponse.body) as Map<String, dynamic>;
        return Publication.fromJson(json);
      } else {
        throw ApiException(
          'Impossible de créer la publication (code HTTP ${reponse.statusCode}).',
        );
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Aucune connexion Internet. Vérifiez votre réseau puis réessayez.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le délai de connexion a expiré (10 secondes). Veuillez réessayer.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Impossible de joindre le serveur. Vérifiez votre connexion Internet.',
      );
    } on FormatException {
      throw const ApiException(
        'Les données reçues du serveur sont invalides.',
      );
    } catch (_) {
      throw const ApiException(
        'Une erreur inattendue est survenue lors de la création de la publication.',
      );
    }
  }
}
