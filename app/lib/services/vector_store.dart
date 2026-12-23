import 'package:hive/hive.dart';

import '../core/encryption_service.dart';
import '../core/face_matcher.dart';

/// Guarda os vetores faciais neste aparelho, em uma caixa criptografada.
/// A chave é o RE, porque duas pessoas podem ter o mesmo nome.
class VectorStore {
  static Future<Box> _abrir() async => Hive.openBox(
    'vetores_faciais',
    encryptionCipher: HiveAesCipher(await EncryptionService.obterChave()),
  );

  Future<void> salvar(VetorFacial vetor) async {
    final caixa = await _abrir();
    await caixa.put(vetor.re, {'nome': vetor.nome, 'valores': vetor.valores});
  }

  Future<List<VetorFacial>> listar() async {
    final caixa = await _abrir();
    return [
      for (final re in caixa.keys)
        VetorFacial(
          re: re as String,
          nome: caixa.get(re)['nome'] as String,
          valores: List<double>.from(caixa.get(re)['valores']),
        ),
    ];
  }

  Future<void> remover(String re) async => (await _abrir()).delete(re);
}
