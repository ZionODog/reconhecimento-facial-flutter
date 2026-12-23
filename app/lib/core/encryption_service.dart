import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// AES-256-GCM com uma chave aleatória criada no primeiro uso e guardada no
/// Keystore (Android) ou Keychain (iOS). Nenhuma chave fica no código.
class EncryptionService {
  static const _cofre = FlutterSecureStorage();
  static const _nomeDaChave = 'chave_biometria';
  static const _tamanhoIv = 12;

  static Future<Uint8List> obterChave() async {
    final salva = await _cofre.read(key: _nomeDaChave);
    if (salva != null) return base64Decode(salva);
    final nova = enc.Key.fromSecureRandom(32);
    await _cofre.write(key: _nomeDaChave, value: nova.base64);
    return nova.bytes;
  }

  /// O IV é novo a cada foto e vai no começo do resultado.
  static Uint8List criptografar(Uint8List dados, Uint8List chave) {
    final iv = enc.IV.fromSecureRandom(_tamanhoIv);
    final cifrado = _cifra(chave).encryptBytes(dados, iv: iv);
    return Uint8List.fromList([...iv.bytes, ...cifrado.bytes]);
  }

  static Uint8List descriptografar(Uint8List dados, Uint8List chave) {
    final iv = enc.IV(Uint8List.fromList(dados.sublist(0, _tamanhoIv)));
    final cifrado = enc.Encrypted(
      Uint8List.fromList(dados.sublist(_tamanhoIv)),
    );
    return Uint8List.fromList(_cifra(chave).decryptBytes(cifrado, iv: iv));
  }

  static enc.Encrypter _cifra(Uint8List chave) =>
      enc.Encrypter(enc.AES(enc.Key(chave), mode: enc.AESMode.gcm));
}
