import 'package:face_access/core/face_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ana = VetorFacial(re: '1', nome: 'Ana', valores: [1, 0, 0]);
  const bia = VetorFacial(re: '2', nome: 'Bia', valores: [0, 1, 0]);
  const matcher = FaceMatcher();

  test('escolhe a pessoa mais parecida', () {
    final r = matcher.identificar([0.9, 0.3, 0], [ana, bia]);
    expect(r.pessoa?.re, '1');
  });

  test('não reconhece quem fica abaixo do limiar', () {
    final r = matcher.identificar([0, 0, 1], [ana, bia]);
    expect(r.pessoa, isNull);
  });

  test('não reconhece ninguém sem cadastros', () {
    expect(matcher.identificar([1, 0, 0], []).pessoa, isNull);
  });

  test('a escala do vetor não muda o resultado', () {
    final valor = FaceMatcher.similaridadeCosseno([1, 2, 3], [10, 20, 30]);
    expect(valor, closeTo(1, 1e-9));
  });

  test('vetor zerado não gera divisão por zero', () {
    expect(FaceMatcher.similaridadeCosseno([0, 0], [1, 1]), 0);
  });

  test('recusa vetores de tamanhos diferentes', () {
    expect(
      () => FaceMatcher.similaridadeCosseno([1], [1, 2]),
      throwsArgumentError,
    );
  });
}
