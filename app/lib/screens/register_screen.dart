import 'dart:io';

import 'package:flutter/material.dart';

import '../core/tema.dart';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../core/face_matcher.dart';
import '../services/firebase_service.dart';
import '../services/vector_store.dart';
import '../services/face_recognition_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // --- VARIÁVEIS DE CONTROLE ---
  CameraController? _cameraController;
  Future<void>? _initializeControllerFuture;
  XFile? _capturedImage;
  CameraLensDirection _cameraDirection = CameraLensDirection.front;

  // Controles do Formulário
  final _nameController = TextEditingController();
  final _reController = TextEditingController();
  bool _isLoading = false;

  // Detector de Rostos
  final _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      enableClassification: true,
    ),
  );

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    _nameController.dispose();
    _reController.dispose();
    super.dispose();
  }

  // --- LÓGICA DA CÂMERA ---

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final cameraToUse = cameras.firstWhere(
      (camera) => camera.lensDirection == _cameraDirection,
      orElse: () => cameras.first,
    );

    if (_cameraController != null) {
      await _cameraController!.dispose();
    }

    _cameraController = CameraController(
      cameraToUse,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    _initializeControllerFuture = _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  void _toggleCamera() {
    setState(() {
      _cameraDirection = _cameraDirection == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;
    });
    _initCamera();
  }

  Future<void> _takePicture() async {
    try {
      await _initializeControllerFuture;
      final image = await _cameraController!.takePicture();

      // Validação com ML Kit
      final inputImage = InputImage.fromFilePath(image.path);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        _showError("Nenhum rosto detectado! Tente novamente.");
        return;
      }

      if (faces.length > 1) {
        _showError("Muitos rostos detectados. Cadastre uma pessoa por vez.");
        return;
      }

      setState(() {
        _capturedImage = image;
      });
    } catch (e) {
      _showError("Erro ao capturar foto: $e");
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: corErro));
  }

  // --- LÓGICA DE SALVAMENTO (NUVEM + LOCAL) ---

  Future<void> _submitForm() async {
    if (_capturedImage == null) return _showError("Tire uma foto primeiro.");
    if (_nameController.text.isEmpty) return _showError("Preencha o Nome.");
    if (_reController.text.isEmpty) return _showError("Preencha o RE.");

    setState(() => _isLoading = true);

    try {
      final firebaseService = FirebaseService();
      final recognitionService = FaceRecognitionService();

      // 1. Processar a Imagem para pegar o Embedding (IA)
      final inputImage = InputImage.fromFilePath(_capturedImage!.path);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty)
        throw Exception("Não foi possível processar o rosto para a IA.");

      List<double> embedding = await recognitionService.getFaceEmbedding(
        File(_capturedImage!.path),
        faces.first,
      );

      // 2. Enviar para o Firebase
      await firebaseService.registerUser(
        name: _nameController.text.trim(),
        re: _reController.text.trim(),
        imageFile: File(_capturedImage!.path),
      );

      // 3. Salvar o vetor neste aparelho, criptografado
      await VectorStore().salvar(
        VetorFacial(
          re: _reController.text.trim(),
          nome: _nameController.text.trim(),
          valores: embedding,
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Cadastro Completo!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError("Falha: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- INTERFACE GRÁFICA---

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. FUNDO TECH
        Container(decoration: fundo),

        // 2. CONTEÚDO
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              "Novo Usuário",
              style: TextStyle(color: corClara),
            ),
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: corClara),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // ÁREA DA CÂMERA
                Container(
                  height: 400,
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: corDestaque, width: 3),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: corDestaque.withOpacity(0.3),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        // O Video ou a Foto Capturada
                        SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: _capturedImage != null
                              ? Image.file(
                                  File(_capturedImage!.path),
                                  fit: BoxFit.cover,
                                )
                              : FutureBuilder<void>(
                                  future: _initializeControllerFuture,
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState ==
                                        ConnectionState.done) {
                                      return CameraPreview(_cameraController!);
                                    } else {
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: corDestaque,
                                        ),
                                      );
                                    }
                                  },
                                ),
                        ),

                        // Botão de Trocar Câmera (Só se não tiver tirado foto ainda)
                        if (_capturedImage == null)
                          Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.cameraswitch,
                                  color: corClara,
                                ),
                                onPressed: _toggleCamera,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // BOTÃO DE CAPTURAR
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ElevatedButton.icon(
                    onPressed: _capturedImage == null
                        ? _takePicture
                        : () => setState(
                            () => _capturedImage = null,
                          ), // Se já tiver foto, o botão vira "Tirar Outra"
                    icon: Icon(
                      _capturedImage == null ? Icons.camera_alt : Icons.refresh,
                      color: corClara,
                    ),
                    label: Text(
                      _capturedImage == null ? "CAPTURAR ROSTO" : "TIRAR OUTRA",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _capturedImage == null
                          ? corDestaque
                          : corErro,
                      foregroundColor: corClara,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // FORMULÁRIO
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    border: Border(
                      top: BorderSide(color: corClara.withOpacity(0.2)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Dados do Colaborador",
                        style: TextStyle(
                          color: corDestaque,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildDarkTextField(
                        _nameController,
                        "Nome Completo",
                        Icons.person,
                      ),
                      const SizedBox(height: 15),
                      _buildDarkTextField(
                        _reController,
                        "Registro (RE)",
                        Icons.badge,
                        TextInputType.number,
                      ),
                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  "FINALIZAR CADASTRO",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDarkTextField(
    TextEditingController controller,
    String label,
    IconData icon, [
    TextInputType? type,
  ]) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: corClara),
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: corClara.withOpacity(0.6)),
        prefixIcon: Icon(icon, color: corDestaque),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: corClara.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: corDestaque),
          borderRadius: BorderRadius.circular(10),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
      ),
    );
  }
}
