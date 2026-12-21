class Publication {
  final int id;
  final int userId;
  final String titre;
  final String contenu;

  const Publication({
    required this.id,
    required this.userId,
    required this.titre,
    required this.contenu,
  });

  factory Publication.fromJson(Map<String, dynamic> json) {
    return Publication(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      titre: (json['title'] as String?) ?? '',
      contenu: (json['body'] as String?) ?? '',
    );
  }
}
