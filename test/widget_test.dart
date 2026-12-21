import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tp_api_rest_mhanna_younes/models/publication.dart';
import 'package:tp_api_rest_mhanna_younes/pages/publications_page.dart';
import 'package:tp_api_rest_mhanna_younes/services/publication_service.dart';

Map<String, dynamic> _postJson(int id, {String? title, String? body}) {
  return {
    'userId': 1,
    'id': id,
    'title': title ?? 'Titre publication $id',
    'body': body ?? 'Contenu complet de la publication $id',
  };
}

Widget _appTest(PublicationService service) {
  return MaterialApp(
    home: PublicationsPage(service: service),
  );
}

void main() {
  group('Modèle Publication', () {
    test('fromJson mappe correctement les clés JSON', () {
      final publication = Publication.fromJson({
        'id': 42,
        'userId': 7,
        'title': 'Mon titre',
        'body': 'Mon contenu',
      });

      expect(publication.id, 42);
      expect(publication.userId, 7);
      expect(publication.titre, 'Mon titre');
      expect(publication.contenu, 'Mon contenu');
    });
  });

  group('PublicationService', () {
    test('getPublications retourne la liste typée sur HTTP 200', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/posts');
        expect(request.url.queryParameters['_page'], '1');
        expect(request.url.queryParameters['_limit'], '10');
        return http.Response(
          jsonEncode([_postJson(1), _postJson(2)]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = PublicationService(client: client);
      final liste = await service.getPublications();

      expect(liste.length, 2);
      expect(liste.first.id, 1);
      expect(liste.first.titre, 'Titre publication 1');
    });

    test('getPublications lève une ApiException claire sur HTTP 404', () async {
      final client = MockClient((_) async => http.Response('Not found', 404));
      final service = PublicationService(client: client);

      expect(
        () => service.getPublications(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('404'),
          ),
        ),
      );
    });

    test('getPublications gère SocketException', () async {
      final client = MockClient(
        (_) async => throw const SocketException('No internet'),
      );
      final service = PublicationService(client: client);

      expect(
        () => service.getPublications(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Aucune connexion Internet'),
          ),
        ),
      );
    });

    test('getPublications gère TimeoutException', () async {
      final client = MockClient(
        (_) async => throw TimeoutException('Timeout'),
      );
      final service = PublicationService(client: client);

      expect(
        () => service.getPublications(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('délai de connexion'),
          ),
        ),
      );
    });

    test('getCommentaires retourne les commentaires sur HTTP 200', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/posts/1/comments');
        return http.Response(
          jsonEncode([
            {
              'postId': 1,
              'id': 1,
              'name': 'Commentaire test',
              'email': 'test@example.com',
              'body': 'Texte du commentaire',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = PublicationService(client: client);
      final commentaires = await service.getCommentaires(1);

      expect(commentaires.length, 1);
      expect(commentaires.first['email'], 'test@example.com');
    });

    test('creerPublication envoie POST et retourne la publication créée (201)',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/posts');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['title'], 'Nouveau titre');
        expect(payload['body'], 'Nouveau contenu');
        expect(payload['userId'], 1);

        return http.Response(
          jsonEncode({
            'id': 101,
            'userId': 1,
            'title': 'Nouveau titre',
            'body': 'Nouveau contenu',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = PublicationService(client: client);
      final creee =
          await service.creerPublication('Nouveau titre', 'Nouveau contenu');

      expect(creee.id, 101);
      expect(creee.titre, 'Nouveau titre');
      expect(creee.contenu, 'Nouveau contenu');
    });
  });

  group('Widgets et parcours utilisateur', () {
    testWidgets(
      'affiche la liste, filtre localement sans requête supplémentaire et gère la pagination',
      (tester) async {
        int nbRequetes = 0;

        final client = MockClient((request) async {
          nbRequetes++;
          final page = int.parse(request.url.queryParameters['_page'] ?? '1');
          if (page == 1) {
            final page1 = List.generate(
              10,
              (i) => _postJson(
                i + 1,
                title: i == 0 ? 'Flutter REST Guide' : 'Article numero ${i + 1}',
              ),
            );
            return http.Response(jsonEncode(page1), 200);
          }

          final page2 = List.generate(
            5,
            (i) => _postJson(i + 11, title: 'Article page 2 item ${i + 11}'),
          );
          return http.Response(jsonEncode(page2), 200);
        });

        final service = PublicationService(client: client);
        await tester.pumpWidget(_appTest(service));
        await tester.pumpAndSettle();

        expect(nbRequetes, 1);
        expect(find.text('Flutter REST Guide'), findsOneWidget);

        // Filtrage local insensible à la casse
        await tester.enterText(find.byType(TextField), 'flutter rest');
        await tester.pumpAndSettle();

        expect(nbRequetes, 1);
        expect(find.text('Flutter REST Guide'), findsOneWidget);
        expect(find.text('Article numero 2'), findsNothing);

        // Effacer la recherche puis scroller pour déclencher la page 2
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();
        expect(nbRequetes, 1);

        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();

        expect(nbRequetes, 2);

        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();

        expect(find.text('Article page 2 item 15'), findsOneWidget);
        expect(
          find.text('Toutes les publications ont été chargées'),
          findsOneWidget,
        );
      },
    );

    testWidgets('affiche le message vide si aucune publication n’est renvoyée',
        (tester) async {
      final client = MockClient((_) async => http.Response('[]', 200));
      final service = PublicationService(client: client);

      await tester.pumpWidget(_appTest(service));
      await tester.pumpAndSettle();

      expect(find.text('Aucune publication disponible'), findsOneWidget);
    });

    testWidgets('affiche une erreur en français et récupère via Réessayer',
        (tester) async {
      int tentative = 0;
      final client = MockClient((_) async {
        tentative++;
        if (tentative == 1) {
          throw const SocketException('Offline');
        }
        return http.Response(jsonEncode([_postJson(1)]), 200);
      });

      final service = PublicationService(client: client);
      await tester.pumpWidget(_appTest(service));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.textContaining('Aucune connexion Internet'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('Titre publication 1'), findsOneWidget);
    });

    testWidgets('navigue vers DetailPage et affiche les commentaires',
        (tester) async {
      final client = MockClient((request) async {
        if (request.url.path == '/posts') {
          return http.Response(
            jsonEncode([
              _postJson(
                1,
                title: 'Titre détaillé',
                body: 'Corps intégral de la publication',
              ),
            ]),
            200,
          );
        }
        if (request.url.path == '/posts/1/comments') {
          return http.Response(
            jsonEncode([
              {
                'postId': 1,
                'id': 1,
                'name': 'Alice',
                'email': 'alice@exemple.ma',
                'body': 'Super article !',
              },
            ]),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = PublicationService(client: client);
      await tester.pumpWidget(_appTest(service));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Titre détaillé'));
      await tester.pumpAndSettle();

      expect(find.text('Détails de la publication'), findsOneWidget);
      expect(find.text('Titre détaillé'), findsOneWidget);
      expect(find.text('Corps intégral de la publication'), findsOneWidget);
      expect(find.text('Commentaires'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('alice@exemple.ma'), findsOneWidget);
      expect(find.text('Super article !'), findsOneWidget);
    });

    testWidgets(
      'navigue vers AjoutPage, valide les champs, envoie POST et ajoute en haut',
      (tester) async {
        final client = MockClient((request) async {
          if (request.method == 'GET' && request.url.path == '/posts') {
            return http.Response(
              jsonEncode([_postJson(1, title: 'Ancienne publication')]),
              200,
            );
          }
          if (request.method == 'POST' && request.url.path == '/posts') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 101,
                'userId': payload['userId'],
                'title': payload['title'],
                'body': payload['body'],
              }),
              201,
            );
          }
          return http.Response('Not found', 404);
        });

        final service = PublicationService(client: client);
        await tester.pumpWidget(_appTest(service));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        // Validation des champs obligatoires
        await tester.tap(find.text('Publier'));
        await tester.pumpAndSettle();

        expect(find.text('Veuillez saisir un titre'), findsOneWidget);
        expect(find.text('Veuillez saisir le contenu'), findsOneWidget);

        // Saisie valide
        final champs = find.byType(TextFormField);
        await tester.enterText(champs.at(0), 'Ma nouvelle publication');
        await tester.enterText(champs.at(1), 'Contenu créé via POST');
        await tester.tap(find.text('Publier'));
        await tester.pumpAndSettle();

        // SnackBar avec l'id retourné
        expect(
          find.text('Publication créée avec succès (id : 101)'),
          findsOneWidget,
        );

        // La nouvelle publication apparaît en haut de la liste
        final premierTitre = find.descendant(
          of: find.byType(ListTile).first,
          matching: find.text('Ma nouvelle publication'),
        );
        expect(premierTitre, findsOneWidget);
      },
    );
  });
}
