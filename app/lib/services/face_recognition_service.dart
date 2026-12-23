import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceRecognitionService {
  Interpreter? _interpreter;

  // Tamanho padrão do MobileFaceNet.
  // Se der erro de "Input Shape", mude para 160.
  static const int INPUT_SIZE = 112;

  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/mobilefacenet.tflite',
      );
      print('Modelo de IA carregado com sucesso!');
    } catch (e) {
      print('ERRO AO CARREGAR MODELO: $e');
      throw Exception('Não foi possível carregar a IA.');
    }
  }

  Future<List<double>> getFaceEmbedding(File imageFile, Face face) async {
    if (_interpreter == null) await loadModel();

    // 1. Decodifica a imagem
    img.Image? originalImage = img.decodeImage(imageFile.readAsBytesSync());
    if (originalImage == null) throw Exception("Falha ao ler imagem");

    // 2. RECORTA COM MARGEM (PADDING) - MELHORIA DE EFICIÊNCIA
    // O ML Kit corta muito "apertado". A IA prefere ver o rosto todo.
    // Vamos aumentar a área em 20%.
    double margin = 0.20;

    int x = face.boundingBox.left.toInt();
    int y = face.boundingBox.top.toInt();
    int w = face.boundingBox.width.toInt();
    int h = face.boundingBox.height.toInt();

    // Calcula a margem
    int dx = (w * margin).toInt();
    int dy = (h * margin).toInt();

    // Aplica a margem garantindo que não saia da foto (evita crash)
    x = max(0, x - dx);
    y = max(0, y - dy);
    w = min(originalImage.width - x, w + (dx * 2));
    h = min(originalImage.height - y, h + (dy * 2));

    // Corta
    img.Image faceCrop = img.copyCrop(
      originalImage,
      x: x,
      y: y,
      width: w,
      height: h,
    );

    // 3. Redimensiona para o tamanho que a IA exige
    img.Image faceResized = img.copyResize(
      faceCrop,
      width: INPUT_SIZE,
      height: INPUT_SIZE,
    );

    // 4. Converte para Números
    List input = _imageToByteListFloat32(faceResized);

    // 5. Roda a IA
    // MobileFaceNet geralmente retorna 192 números. Se der erro, tente 128.
    List output = List.filled(1 * 192, 0).reshape([1, 192]);

    _interpreter!.run(input, output);

    return List<double>.from(output[0]);
  }

  // Converte Pixels (0-255) para Float Normalizado (-1 a 1)
  List _imageToByteListFloat32(img.Image image) {
    var convertedBytes = Float32List(1 * INPUT_SIZE * INPUT_SIZE * 3);
    var buffer = Float32List.view(convertedBytes.buffer);
    int pixelIndex = 0;

    for (var i = 0; i < INPUT_SIZE; i++) {
      for (var j = 0; j < INPUT_SIZE; j++) {
        var pixel = image.getPixel(j, i);
        buffer[pixelIndex++] = (pixel.r - 128) / 128; // R
        buffer[pixelIndex++] = (pixel.g - 128) / 128; // G
        buffer[pixelIndex++] = (pixel.b - 128) / 128; // B
      }
    }
    return convertedBytes.reshape([1, INPUT_SIZE, INPUT_SIZE, 3]);
  }
}
