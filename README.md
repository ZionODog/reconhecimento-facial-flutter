# Face Access

Reconhecimento facial no próprio celular, feito como Trabalho de Conclusão de Curso. A câmera detecta o rosto, um modelo TensorFlow Lite o converte em 192 números e o app compara esse vetor com os cadastrados.

```mermaid
flowchart LR
    Camera --> MLKit[ML Kit: acha o rosto e o ângulo]
    MLKit --> Modelo[MobileFaceNet: vetor de 192 números]
    Modelo --> Comparacao[Similaridade de cosseno]
    Cofre[(Vetores criptografados no aparelho)] --> Comparacao
    Comparacao --> Resultado[Reconhecido ou desconhecido]
```

## Decisões técnicas

- **Comparação local.** O reconhecimento não depende de internet, e a imagem captada para reconhecer não sai do aparelho.
- **Nenhuma chave no código.** Uma chave AES-256 aleatória nasce no primeiro uso e fica no Keystore ou Keychain. Ela protege os vetores locais e as fotos enviadas ao Firebase, estas com AES-GCM e um IV novo por foto.
- **Comparador isolado.** [`face_matcher.dart`](app/lib/core/face_matcher.dart) não depende de câmera nem de Flutter e tem testes próprios.
- **Coleta mínima.** Só nome, registro e foto.

## Como rodar

Você precisa de um projeto seu no Firebase, com Authentication (e-mail e senha), Firestore e Storage.

```bash
cd app
flutter pub get
flutterfire configure
flutter run
```

1. Publique as regras de `firestore.rules` e `storage.rules`.
2. Crie seu usuário no Authentication.
3. No Firestore, crie o documento `admins/<uid do usuário>`. Só quem está nessa coleção acessa os cadastros.

Testes: `flutter test`, dentro de `app`.

## Limitações

Este é um estudo, não um controle de acesso pronto para uso:

- **Não há prova de vida.** Uma foto da pessoa pode enganar o sistema.
- **O limiar de 0,55 não foi calibrado.** Falta medir falsos positivos e negativos.
- **Os vetores ficam em um aparelho.** Outro celular exige novo cadastro, e as fotos na nuvem só abrem com a chave do aparelho que as enviou.
- **Não há registro dos acessos.**
- Biometria é dado pessoal sensível na LGPD: uso real exige base legal, prazo de retenção e forma de exclusão.

O modelo MobileFaceNet é de terceiros. Confira a licença da versão usada antes de redistribuir.
