import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../core/encryption_service.dart';
import '../models/user_model.dart';

class FirebaseService {
  // Instâncias do Firebase
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // --- 1. FUNÇÃO DE CADASTRO (Upload + Banco) ---
  Future<void> registerUser({
    required String name,
    required String re,
    required File imageFile, // A foto original tirada da câmera
  }) async {
    try {
      // A. Ler os bytes da imagem
      Uint8List imageBytes = await imageFile.readAsBytes();

      // B. CRIPTOGRAFAR A IMAGEM
      Uint8List encryptedBytes = EncryptionService.criptografar(
        imageBytes,
        await EncryptionService.obterChave(),
      );

      // C. Gerar um nome único para o arquivo (ex: "users/123-abc.enc")
      String fileName = const Uuid().v4();
      Reference ref = _storage.ref().child(
        'users/$fileName.enc',
      ); // .enc para indicar encriptado

      // D. Fazer Upload dos bytes criptografados
      UploadTask uploadTask = ref.putData(encryptedBytes);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // E. Criar o Modelo do Usuário
      UserModel newUser = UserModel(
        id: fileName, // Usamos o mesmo ID do arquivo para facilitar
        name: name,
        re: re,
        photoUrl: downloadUrl,
        embedding: null, // Ainda não temos o embedding, o mobile gera depois
      );

      // F. Salvar no Firestore
      await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
    } catch (e) {
      throw Exception("Falha no cadastro: $e");
    }
  }

  // --- 2. FUNÇÃO DE SINCRONIZAÇÃO (Download) ---
  // Busca a lista de todos os usuários para salvar localmente depois
  Future<List<UserModel>> fetchAllUsers() async {
    // Se falhar, a tela mostra o erro em vez de uma lista vazia.
    QuerySnapshot snapshot = await _firestore.collection('users').get();

    return snapshot.docs.map((doc) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // --- 3. DELETAR USUÁRIO (A Limpeza Completa) ---
  Future<void> deleteUser(String userId, String photoUrl) async {
    try {
      // 1. Apagar do Firestore (Banco de Dados)
      await _firestore.collection('users').doc(userId).delete();

      // 2. Apagar do Storage (Foto)
      // O jeito certo é pegar a referência pela URL ou pelo ID.
      // Como salvamos o arquivo com o nome sendo o ID + .enc, podemos tentar montar a referência.
      // Mas o jeito mais seguro se tivermos a URL é:
      try {
        await _storage.refFromURL(photoUrl).delete();
      } catch (e) {
        print("Aviso: Foto já não existia ou erro ao apagar: $e");
      }
    } catch (e) {
      throw Exception("Erro ao deletar usuário: $e");
    }
  }
}
