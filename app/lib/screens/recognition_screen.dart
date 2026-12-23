import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/tema.dart';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../services/face_recognition_service.dart';
import '../core/face_matcher.dart';
import '../services/vector_store.dart';

class RecognitionScreen extends StatefulWidget {
  const RecognitionScreen({super.key});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen> {
  CameraController? _cameraController;
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  final FaceMatcher _matcher = const FaceMatcher();
  List<VetorFacial> _cadastrados = [];

  // IA do ML Kit
  final _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      enableClassification: true, // Importante para detectar rotação da cabeça
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  Timer? _scanTimer;
  bool _isProcessing = false;
  String _statusMessage = "Iniciando Câmera...";
  Color _statusColor = corClara;

  @override
  void initState() {
    super.initState();
    _startSystem();
  }

  @override
  void dispose() {
    _scanTimer?.cancel(); // Para o loop ao sair
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  Future<void> _startSystem() async {
    await _recognitionService.loadModel();
    await _syncUsers();

    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await _cameraController!.initialize();

    if (mounted) setState(() {});

    // Inicia o Loop Automático
    _startAutoScan();
  }

  Future<void> _syncUsers() async {
    setState(() => _statusMessage = "Sincronizando...");
    _cadastrados = await VectorStore().listar();
    if (!mounted) return;
    setState(() => _statusMessage = "Aguardando Rosto...");
  }

  void _startAutoScan() {
    _scanTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_cameraController != null &&
          _cameraController!.value.isInitialized &&
          !_isProcessing) {
        _scanFace();
      }
    });
  }

  Future<void> _scanFace() async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      XFile photo = await _cameraController!.takePicture();
      File file = File(photo.path);

      final inputImage = InputImage.fromFile(file);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        if (mounted)
          setState(() {
            _statusMessage = "Nenhum rosto visível";
            _statusColor = corDestaque;
          });
        return;
      }

      Face face = faces.first;

      // FILTRO DE QUALIDADE: Verifica se está olhando para frente
      if ((face.headEulerAngleY ?? 0).abs() > 15 ||
          (face.headEulerAngleZ ?? 0).abs() > 15) {
        if (mounted)
          setState(() {
            _statusMessage = "Olhe diretamente para a câmera";
            _statusColor = corDestaque;
          });
        return;
      }

      if (mounted) setState(() => _statusMessage = "Analisando...");

      // Gera Embedding
      List<double> currentEmbedding = await _recognitionService
          .getFaceEmbedding(file, face);

      // Compara
      _identifyPerson(currentEmbedding);
    } catch (e) {
      print("Erro Scan: $e");
    } finally {
      _isProcessing = false;
    }
  }

  void _identifyPerson(List<double> newFaceVector) {
    if (!mounted) return;
    final resultado = _matcher.identificar(newFaceVector, _cadastrados);
    final pessoa = resultado.pessoa;
    setState(() {
      if (pessoa != null) {
        _statusMessage = "RECONHECIDO:\n${pessoa.nome.toUpperCase()}";
        _statusColor = Colors.green;
      } else {
        _statusMessage = "DESCONHECIDO";
        _statusColor = corErro;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Color borderColor = _statusColor == Colors.green
        ? Colors.greenAccent
        : _statusColor;
    if (_statusMessage.contains("Aguardando") ||
        _statusMessage.contains("Iniciando")) {
      borderColor = corClara.withOpacity(0.3);
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          "Reconhecimento Facial",
          style: TextStyle(color: corClara, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: corClara),
      ),
      body: Stack(
        children: [
          // 1. FUNDO
          Container(decoration: fundo),

          // 2. CONTEÚDO
          Column(
            children: [
              const SizedBox(height: 100),

              // CÂMERA
              Expanded(
                flex: 3,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: borderColor.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child:
                          _cameraController != null &&
                              _cameraController!.value.isInitialized
                          ? CameraPreview(_cameraController!)
                          : const Center(
                              child: CircularProgressIndicator(
                                color: corDestaque,
                              ),
                            ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // STATUS
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    border: const Border(
                      top: BorderSide(color: corDestaque, width: 1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _statusColor == Colors.green
                            ? Icons.check_circle
                            : _statusColor == corErro
                            ? Icons.cancel
                            : Icons.face,
                        size: 50,
                        color: _statusColor,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _statusMessage,
                        style: TextStyle(
                          color: _statusColor,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const Spacer(),
                      if (_isProcessing)
                        const LinearProgressIndicator(
                          color: corDestaque,
                          backgroundColor: Colors.white10,
                        )
                      else
                        const Text(
                          "Modo Automático Ativo",
                          style: TextStyle(color: Colors.white24),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
