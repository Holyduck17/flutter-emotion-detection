import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

/// VGG-based Emotion Detector
/// Detects 7 emotions: angry, disgust, fear, happy, neutral, sad, surprise
class VGGEmotionDetector {
  late Interpreter _interpreter;
  final List<String> emotionLabels = [
    'angry',
    'disgust',
    'fear',
    'happy',
    'neutral',
    'sad',
    'surprise'
  ];

  // Model expects 48x48 grayscale input
  static const int inputSize = 48;
  static const int inputChannels = 1; // Grayscale

  /// Initialize the VGG emotion detector
  Future<void> initialize() async {
    try {
      print('Loading VGG Emotion Detector model...');
      _interpreter = await Interpreter.fromAsset('assets/models/emotion_vgg.tflite');
      print('✓ VGG model loaded successfully');
      print('Input: 1x$inputSize x$inputSize x$inputChannels');
      print('Output: 1x7 (7 emotions)');
    } catch (e) {
      print('✗ Error loading VGG model: $e');
      rethrow;
    }
  }

  /// Detect emotion from image bytes
  Future<EmotionResult> detectFromBytes(Uint8List imageBytes) async {
    try {
      // Decode image
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Failed to decode image');

      return _detectFromImage(image);
    } catch (e) {
      print('✗ Error detecting emotion: $e');
      rethrow;
    }
  }

  /// Detect emotion from img.Image object
  Future<EmotionResult> detectFromImage(img.Image image) async {
    return _detectFromImage(image);
  }

  /// Internal emotion detection logic
  Future<EmotionResult> _detectFromImage(img.Image image) async {
    try {
      print('Processing image: ${image.width}x${image.height}');

      // Step 1: Resize to 48x48
      final resized = img.copyResize(image, width: inputSize, height: inputSize);
      print('✓ Resized to ${inputSize}x$inputSize');

      // Step 2: Convert to grayscale
      final grayscale = <double>[];
      for (int y = 0; y < inputSize; y++) {
        for (int x = 0; x < inputSize; x++) {
          final pixel = resized.getPixelSafe(x, y);
          // Calculate grayscale: 0.299*R + 0.587*G + 0.114*B
          final gray = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255.0;
          grayscale.add(gray);
        }
      }
      print('✓ Converted to grayscale: ${grayscale.length} pixels');

      // Step 3: Reshape to [1, 48, 48, 1]
      final input = [grayscale];
      print('✓ Input reshaped to [1, 48, 48, 1]');

      // Step 4: Run inference
      final output = List<double>.filled(7, 0);
      _interpreter.run(input, output);
      print('✓ Inference complete');

      // Step 5: Extract results
      final scores = output;
      print('Raw scores: ${scores.map((s) => s.toStringAsFixed(4)).toList()}');

      // Find emotion with highest confidence
      int maxIndex = 0;
      double maxScore = scores[0];
      for (int i = 1; i < scores.length; i++) {
        if (scores[i] > maxScore) {
          maxScore = scores[i];
          maxIndex = i;
        }
      }

      final emotion = emotionLabels[maxIndex];
      final confidence = maxScore;

      print('✓ Detected: $emotion (${(confidence * 100).toStringAsFixed(1)}%)');

      return EmotionResult(
        emotion: emotion,
        confidence: confidence,
        allScores: Map.fromEntries(
          emotionLabels.asMap().entries.map(
                (e) => MapEntry(e.value, scores[e.key])
              )
        )
      );
    } catch (e) {
      print('✗ Error in emotion detection: $e');
      rethrow;
    }
  }

  /// Dispose resources
  void dispose() {
    try {
      _interpreter.close();
      print('✓ VGG model disposed');
    } catch (e) {
      print('Error disposing model: $e');
    }
  }
}

/// Result of emotion detection
class EmotionResult {
  final String emotion;
  final double confidence;
  final Map<String, double> allScores;

  EmotionResult({
    required this.emotion,
    required this.confidence,
    required this.allScores,
  });

  @override
  String toString() =>
      'EmotionResult(emotion: $emotion, confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
}
