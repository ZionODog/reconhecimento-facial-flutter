import 'dart:math';

class VetorFacial {
  final String re;
  final String nome;
  final List<double> valores;

  const VetorFacial({
    required this.re,
    required this.nome,
    required this.valores,
  });
}

class Resultado {
  /// Pessoa reconhecida, ou null quando ninguém passou do limiar.
  final VetorFacial? pessoa;
  final double similaridade;

  const Resultado(this.pessoa, this.similaridade);
}

/// Compara rostos já convertidos em vetores. Não depende de câmera nem de
/// Flutter, então dá para testar sozinho.
class FaceMatcher {
  /// Ponto de partida, não um valor calibrado. Antes de uso real, meça a taxa
  /// de falsos positivos e negativos com fotos do ambiente de verdade.
  final double limiar;

  const FaceMatcher({this.limiar = 0.55});

  Resultado identificar(List<double> rosto, Iterable<VetorFacial> cadastrados) {
    VetorFacial? melhor;
    var maior = -1.0;
    for (final pessoa in cadastrados) {
      final valor = similaridadeCosseno(rosto, pessoa.valores);
      if (valor > maior) {
        maior = valor;
        melhor = pessoa;
      }
    }
    return Resultado(maior > limiar ? melhor : null, maior);
  }

  /// Vai de -1 a 1: quanto maior, mais parecidos.
  static double similaridadeCosseno(List<double> a, List<double> b) {
    if (a.length != b.length) {
      throw ArgumentError('Vetores de tamanhos diferentes.');
    }
    var produto = 0.0, normaA = 0.0, normaB = 0.0;
    for (var i = 0; i < a.length; i++) {
      produto += a[i] * b[i];
      normaA += a[i] * a[i];
      normaB += b[i] * b[i];
    }
    if (normaA == 0 || normaB == 0) return 0;
    return produto / (sqrt(normaA) * sqrt(normaB));
  }
}
