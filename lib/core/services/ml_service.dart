import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class MLService {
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

    try {
      final labelsRaw = await rootBundle.loadString(labelsPath);
      _labels = labelsRaw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      _interpreter = await Interpreter.fromAsset(modelPath);

      final inputTensor = _interpreter!.getInputTensor(0);
      final shape = inputTensor.shape;
      if (shape.length >= 4) {
        _inputHeight = shape[1];
        _inputWidth = shape[2];
      }
      _inputType = inputTensor.type;

      debugPrint(
        'MLService loaded -> shape: $shape, type: $_inputType, labels: ${_labels.length}',
      );
    } catch (e) {
      debugPrint('MLService loadModel error: $e');
      rethrow;
    }
  }

 Future classifyImage(File imageFile) async {
    if (!isLoaded) {
      await loadModel();
    }

    if (_interpreter == null || _labels.isEmpty) {
      return null;
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      final resized = img.copyResize(
        decoded,
        width: _inputWidth,
        height: _inputHeight,
      );

      final input = _buildInput(resized);
      final output = List.generate(
        1,
        (_) => List.filled(_labels.length, 0.0),
      );

      _interpreter!.run(input, output);

      final scores = output[0];
      int bestIndex = 0;
      double bestScore = -1.0;

      for (int i = 0; i < _labels.length; i++) {
        final score = (scores[i] as num).toDouble();
        if (score > bestScore) {
          bestScore = score;
          bestIndex = i;
        }
      }

      final predictedLabel = _labels[bestIndex];
      debugPrint(
        'MLService result -> label: $predictedLabel, confidence: $bestScore',
      );

      return {
        'label': predictedLabel,
        'confidence': bestScore,
      };
    } catch (e) {
      debugPrint('MLService classifyImage error: $e');
      return null;
    }
  }

  Object _buildInput(img.Image image) {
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
      final buffer = Float32List(1 * _inputHeight * _inputWidth * 3);
      int idx = 0;
      for (int y = 0; y < _inputHeight; y++) {
        for (int x = 0; x < _inputWidth; x++) {
          final pixel = image.getPixel(x, y);
          buffer[idx++] = pixel.r.toDouble();
          buffer[idx++] = pixel.g.toDouble();
          buffer[idx++] = pixel.b.toDouble();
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