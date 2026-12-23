class UserModel {
  final String id;
  final String name;
  final String re; // Registro do Empregado
  final String photoUrl; // URL da foto criptografada no Storage
  final List<double>? embedding; // Pode ser nulo se a Web ainda não gerou

  UserModel({
    required this.id,
    required this.name,
    required this.re,
    required this.photoUrl,
    this.embedding,
  });

  // 1. Converte o Objeto para JSON (Para salvar no Banco)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      're': re,
      'photoUrl': photoUrl,
      // Se tiver embedding, salva a lista. Se não, não salva nada.
      if (embedding != null) 'embedding': embedding,
    };
  }

  // 2. Cria o Objeto a partir do JSON (Ao ler do Banco)
  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      id: documentId, // O ID vem do nome do documento no Firestore
      name: map['name'] ?? '',
      re: map['re'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      // Truque para converter a lista dinâmica do JSON para List<double>
      embedding: map['embedding'] != null
          ? List<double>.from(map['embedding'])
          : null,
    );
  }
}
