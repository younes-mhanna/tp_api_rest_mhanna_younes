# TP : Consommer une API REST en Flutter — Réponses

- **Établissement** : Université Mundiapolis – Casablanca
- **Filière** : 2ACINFO (Année universitaire 2026 – 2027)
- **Étudiant** : Mhanna Younes
- **Projet Flutter** : `tp_api_rest_mhanna_younes`
- **API utilisée** : JSONPlaceholder (`https://jsonplaceholder.typicode.com`)

---

## 4.4 Questions d'analyse (Q1 à Q10)

### Q1. Pourquoi `main.dart` n’importe-t-il plus `http` ni `dart:convert` ? Quel est le rôle de l’instruction `import 'pages/publications_page.dart';` ? Que se passe-t-il si on la supprime ?

- `main.dart` a désormais une seule responsabilité : démarrer l’application (`main()`) et configurer le widget racine `MaterialApp`. Il n’effectue plus de requêtes HTTP ni de décodage JSON : ces responsabilités sont déléguées à l’écran puis au service (`PublicationService`).
- L’instruction `import 'pages/publications_page.dart';` est un import relatif qui rend la classe `PublicationsPage` accessible dans `main.dart` afin de la définir comme page d’accueil (`home: const PublicationsPage()`).
- Si on la supprime, le compilateur Dart déclenche une erreur de compilation car `PublicationsPage` n’est plus définie dans la portée de `main.dart` (*Undefined name / class `PublicationsPage`*).

### Q2. Pourquoi importe-t-on `http` avec le préfixe `as http` ? Que signifie le paramètre `?_limit=10` dans l’URL ? Modifiez-le pour afficher 20 publications.

- Le préfixe `as http` crée un espace de noms (*namespace*) : on écrit `http.get(...)`, `http.post(...)`, `http.ClientException`, etc. Cela évite les conflits de noms avec d’autres bibliothèques (par exemple une fonction `get` ou `post` définie ailleurs) et rend le code plus lisible en montrant immédiatement que l’appel provient du package `http`.
- Le paramètre de requête `?_limit=10` indique à l’API JSONPlaceholder de limiter la réponse à **10 publications** au maximum au lieu des 100 disponibles.
- Pour afficher 20 publications dans le code de base, on remplace `?_limit=10` par `?_limit=20`. Dans la version finale avec pagination (Bonus), ce paramètre est contrôlé par la constante `_limiteParPage` dans `lib/pages/publications_page.dart` (actuellement fixée à `10` pour charger les pages de 10 en 10 ; la passer à `20` ou appeler `getPublications(limite: 20)` permet d’en afficher 20 par page).

### Q3. Pourquoi la variable `publications` est-elle déclarée avec le mot-clé `late` ?

Avec la *null-safety* de Dart, un attribut non nullable (`Future<List<Publication>>`) doit être initialisé soit à sa déclaration, soit dans le constructeur. Or, `publications` est initialisée dans `initState()` (qui est appelé juste après la création du `State`). Le mot-clé `late` indique au compilateur que la variable sera obligatoirement initialisée avant sa première lecture (dans `build()`), ce qui évite de la rendre nullable (`Future<List<Publication>>?`).

### Q4. Pourquoi `chargerPublications()` est-elle appelée dans `initState()` et non directement dans `build()` ?

La méthode `build()` peut être exécutée très fréquemment par Flutter (à chaque `setState()`, rotation d’écran, ouverture du clavier, animation, reconstruction d’un parent, etc.). Appeler `chargerPublications()` dans `build()` relancerait une requête HTTP à chaque reconstruction, ce qui gaspillerait la bande passante, ralentirait l’interface et pourrait créer une boucle infinie. `initState()` n’est appelée qu’**une seule fois** lors de l’insertion du widget dans l’arbre, ce qui garantit que la requête initiale est envoyée une seule fois.

### Q5. Que fait la fonction `jsonDecode` ? Quel est le type de la valeur qu’elle renvoie ici ?

- La fonction `jsonDecode` (fournie par `dart:convert`) analyse (*parse*) une chaîne de caractères au format JSON (`reponse.body`) et la transforme en structures de données Dart exploitables (`List`, `Map`, `String`, `num`, `bool`, `null`).
- Ici, le point d’accès `GET /posts` renvoie un tableau JSON `[ { ... }, { ... } ]`. `jsonDecode` retourne donc une **`List<dynamic>`** (dont chaque élément est en réalité un `Map<String, dynamic>`).

### Q6. Décrivez les trois états gérés par le `FutureBuilder` et ce qui est affiché à l’écran dans chacun d’eux.

1. **Chargement** (`snapshot.connectionState == ConnectionState.waiting`) : le `Future` est encore en cours d’exécution. L’écran affiche un indicateur de progression circulaire centré (`CircularProgressIndicator`).
2. **Erreur** (`snapshot.hasError`) : le `Future` s’est terminé avec une exception (absence de réseau, délai dépassé, code HTTP d’erreur, etc.). Dans le code de base, un texte `Erreur : ${snapshot.error}` s’affiche. Dans la version améliorée (Exercice 5), une icône d’erreur, un message clair en français et un bouton **« Réessayer »** sont affichés.
3. **Succès / Données reçues** (`snapshot.hasData`, ou après vérification des deux cas précédents) : le `Future` a réussi et renvoie la liste des publications (`snapshot.data`). L’écran affiche la liste défilante via `ListView.builder` (ou le message *« Aucune publication disponible »* si la liste est vide).

### Q7. Expliquez le fonctionnement du bouton « Actualiser ». Pourquoi faut-il appeler `setState()` ?

Le bouton « Actualiser » (icône `Icons.refresh` dans l’`AppBar`) appelle la méthode `actualiser()`. Celle-ci relance une nouvelle requête réseau en affectant un **nouveau `Future`** à la variable `publications`.

Il faut impérativement appeler `setState()` pour prévenir Flutter que l’état du widget a changé et déclencher une nouvelle exécution de `build()`. Sans `setState()`, la variable `publications` changerait en mémoire mais le `FutureBuilder` continuerait d’observer l’ancien `Future` déjà terminé et l’interface ne se mettrait pas à jour.

### Q8. Coupez la connexion Internet de l’émulateur puis cliquez sur « Actualiser ». Quel message s’affiche ? Ce message est-il compréhensible pour un utilisateur ?

- Dans le **code de base** (sans `try / catch`), l’application affiche une exception technique brute du type :
  `Erreur : ClientException with SocketException: Failed host lookup: 'jsonplaceholder.typicode.com' (OS Error: No address associated with hostname, errno = 7), uri=https://jsonplaceholder.typicode.com/posts?_limit=10`
- **Non**, ce message n’est pas compréhensible pour un utilisateur final : il contient du jargon réseau et technique en anglais (`SocketException`, `host lookup`, `errno`), sans indiquer clairement quoi faire.
- Dans la **version finale (Exercice 5)**, cette exception est interceptée et remplacée par le message en français : *« Aucune connexion Internet. Vérifiez votre réseau puis réessayez. »*, accompagné d’une icône et d’un bouton **« Réessayer »**.

*(Remarque : vérifiez visuellement ce comportement sur votre émulateur en activant le mode avion puis en appuyant sur « Actualiser » si une capture d’écran est demandée.)*

### Q9. Remplacez `/posts` par `/postsX` dans l’URL. Quel code de statut est renvoyé ? Quelle partie du code gère ce cas ?

- L’API renvoie le code de statut HTTP **`404` (`Not Found`)**, car la ressource `/postsX` n’existe pas.
- Dans le **code de base**, ce cas est géré par la branche `else` qui suit `if (reponse.statusCode == 200)` : elle lève `Exception('Impossible de charger les publications')`. L’exception est ensuite captée par le `FutureBuilder`, qui entre dans le bloc `if (snapshot.hasError)`.
- Dans la **version finale (`PublicationService`)**, la branche dédiée `else if (reponse.statusCode == 404)` lève explicitement `ApiException('Ressource introuvable (erreur HTTP 404).')`.

### Q10. Quel est l’inconvénient d’utiliser `List<dynamic>` et l’accès `publication['title']` ? Quelle erreur obtiendrait-on en écrivant `publication['titre']` ?

- Avec `List<dynamic>` et des `Map` non typées, il n’y a **aucune vérification statique à la compilation** ni autocomplétion des champs. Les fautes de frappe sur les noms de clés ou les erreurs de type ne sont détectées qu’à l’exécution (risque de plantage en production).
- Si on écrit `publication['titre']` alors que la clé JSON s’appelle `'title'`, la `Map` ne lève pas d’erreur sur la clé absente mais renvoie `null`. Lorsqu’on passe cette valeur à `Text(publication['titre'])` (qui attend une `String` non nullable), Dart lève une erreur à l’exécution :
  `TypeError: type 'Null' is not a subtype of type 'String'`.

---

## Exercice 4 – Tirer pour actualiser (Q11)

### Q11. Pourquoi le paramètre `onRefresh` doit-il renvoyer un `Future` ?

Le widget `RefreshIndicator` doit savoir précisément **combien de temps** garder l’indicateur de chargement (la roue qui tourne) visible. Le `Future` retourné par `onRefresh` permet au `RefreshIndicator` d’attendre la fin de l’opération asynchrone (`await publications;`) avant de masquer automatiquement l’animation de rafraîchissement.

---

## 6. Questions de synthèse (Q12 à Q15)

### Q12. Quelle est la différence entre une opération synchrone et asynchrone ? Donnez un exemple concret dans ce TP.

- Une opération **synchrone** s’exécute immédiatement et bloque la suite du programme jusqu’à ce qu’elle soit terminée.
  *Exemple dans ce TP* : le filtrage local des publications par titre (`_listeFiltree` avec `.where(...)` et `.toLowerCase()`), ou la construction des widgets dans `build()`.
- Une opération **asynchrone** prend un certain temps et s’exécute sans bloquer le thread principal (l’interface graphique reste fluide et réactive) ; elle renvoie un `Future<T>` dont le résultat est récupéré plus tard avec `await` ou un `FutureBuilder`.
  *Exemple dans ce TP* : la requête réseau `await _service.getPublications(...)` (ou `getCommentaires`, `creerPublication`).

### Q13. Citez deux avantages de l’utilisation d’une classe modèle (`Publication`) par rapport à `Map<String, dynamic>`.

1. **Sécurité de typage à la compilation** : les fautes de frappe (ex. `publication.tirte`) et les incompatibilités de types sont détectées immédiatement par l’analyseur Dart avant même de lancer l’application.
2. **Autocomplétion et meilleure maintenabilité** : l’IDE propose automatiquement les attributs (`id`, `userId`, `titre`, `contenu`), et le mapping JSON est centralisé dans un seul endroit (`Publication.fromJson`), ce qui facilite les évolutions de l’API (on peut aussi utiliser des noms d’attributs en français découplés des clés JSON anglaises).

### Q14. Quel code de statut HTTP indique une création réussie ? Et une ressource introuvable ?

- **Création réussie** : **`201`** (`Created`).
- **Ressource introuvable** : **`404`** (`Not Found`).

### Q15. Quelles autres solutions que `FutureBuilder` connaissez-vous pour gérer l’état d’une application Flutter (citez-en au moins deux) ?

On peut notamment utiliser :
- **Provider** (avec `ChangeNotifier` / `ChangeNotifierProvider`) ;
- **Riverpod** (avec `FutureProvider` / `AsyncNotifier`) ;
- **BLoC / Cubit** (`flutter_bloc`) ;
- **ValueNotifier / ValueListenableBuilder** ou **StreamBuilder** (solutions intégrées à Flutter) ;
- **GetX**.
