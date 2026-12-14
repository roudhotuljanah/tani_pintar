import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ClassificationResult {
  final String label;
  final double confidence;
  final Map<String, double> allScores;

  ClassificationResult({
    required this.label,
    required this.confidence,
    required this.allScores,
  });
}

class TfliteClassifier {
  Interpreter? _interpreter;
  List<String> _labels = [];

  int _inputHeight = 224;
  int _inputWidth = 224;
  TensorType _inputType = TensorType.float32;

  bool get isLoaded => _interpreter != null && _labels.isNotEmpty;

  Future<void> loadModel({
    String modelPath = 'assets/model.tflite',
    String labelsPath = 'assets/labels.txt',
  }) async {
    if (isLoaded) return;

    // 1. Load labels.txt
    final labelsData = await rootBundle.loadString(labelsPath);
    _labels = labelsData
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    // 2. Load model.tflite
    _interpreter = await Interpreter.fromAsset(modelPath);

    // 3. Cek input shape & tipe data otomatis
    final inputTensor = _interpreter!.getInputTensor(0);
    final shape = inputTensor.shape; // contoh: [1, 224, 224, 3]
    if (shape.length >= 4) {
      _inputHeight = shape[1];
      _inputWidth = shape[2];
    }
    _inputType = inputTensor.type;
  }

  Future<ClassificationResult> classifyImage(File imageFile) async {
    if (!isLoaded) {
      await loadModel();
    }

    final bytes = await imageFile.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Gagal membaca file gambar.');
    }

    // Resize gambar sesuai ukuran input model
    final resized = img.copyResize(
      decoded,
      width: _inputWidth,
      height: _inputHeight,
    );

    // Siapkan input & output buffer
    final Object inputData = _buildInputBuffer(resized);
    final numClasses = _labels.length;
    final outputBuffer = List.generate(
      1,
      (_) => List.filled(numClasses, 0.0),
    );

    // Jalankan inferensi
    _interpreter!.run(inputData, outputBuffer);

    final scores = outputBuffer[0];
    final Map<String, double> scoreMap = {};
    int bestIndex = 0;
    double bestScore = -1.0;

    for (int i = 0; i < numClasses; i++) {
      final value = scores[i].toDouble();
      scoreMap[_labels[i]] = value;
      if (value > bestScore) {
        bestScore = value;
        bestIndex = i;
      }
    }

    return ClassificationResult(
      label: _labels[bestIndex],
      confidence: bestScore,
      allScores: scoreMap,
    );
  }

  Object _buildInputBuffer(img.Image image) {
    if (_inputType == TensorType.uint8) {
      final buffer = Uint8List(1 * _inputHeight * _inputWidth * 3);
      int idx = 0;
      for (int y = 0; y < _inputHeight; y++) {
        for (int x = 0; x < _inputWidth; x++) {
          final pixel = image.getPixel(x, y);
          buffer[idx++] = pixel.r.toInt();
          buffer[idx++] = pixel.g.toInt();
          buffer[idx++] = pixel.b.toInt();
        }
      }
      return buffer.reshape([1, _inputHeight, _inputWidth, 3]);
    } else {
      // float32 (normalisasi 0.0 - 1.0; ubah ke pixel.r.toDouble() jika model sudah pakai Rescaling di dalam layer)
      final buffer = Float32List(1 * _inputHeight * _inputWidth * 3);
      int idx = 0;
      for (int y = 0; y < _inputHeight; y++) {
        for (int x = 0; x < _inputWidth; x++) {
          final pixel = image.getPixel(x, y);
          buffer[idx++] = pixel.r / 255.0;
          buffer[idx++] = pixel.g / 255.0;
          buffer[idx++] = pixel.b / 255.0;
        }
      }
      return buffer.reshape([1, _inputHeight, _inputWidth, 3]);
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}