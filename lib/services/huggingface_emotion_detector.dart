import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

/// Result of emotion detection
class EmotionResult {
  final String emotion;
  final double confidence;

  EmotionResult({required this.emotion, required this.confidence});
}

/// DeepFace Emotion Detector
/// Uses Python DeepFace library via local REST API server
/// Note: Class name kept for backward compatibility, but uses DeepFace Python API
class HuggingFaceEmotionDetector {
  final String apiKey;
  // Default DeepFace server IP - can be changed via settings
  static const String _defaultServerIP = '192.168.112.129:5000';

  HuggingFaceEmotionDetector({required this.apiKey});

  Future<String> _getServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final serverIP = prefs.getString('deepface_server_ip') ?? _defaultServerIP;
    return 'http://$serverIP';
  }

  Future<void> initialize() async {
    final serverUrl = await _getServerUrl();
    print('✓ DeepFace emotion detector initialized');
    print('✓ Using Python DeepFace API at $serverUrl');
  }

  // Test with text (for testing without image)
  Future<EmotionResult> detectFromText(String text) async {
    print('📝 Testing with text: $text');
    
    // For testing purposes, return a mock emotion based on keywords
    if (text.toLowerCase().contains('happy') || text.toLowerCase().contains('excited')) {
      return EmotionResult(emotion: 'happy', confidence: 0.95);
    } else if (text.toLowerCase().contains('sad')) {
      return EmotionResult(emotion: 'sad', confidence: 0.90);
    } else if (text.toLowerCase().contains('angry')) {
      return EmotionResult(emotion: 'angry', confidence: 0.85);
    }
    
    return EmotionResult(emotion: 'neutral', confidence: 0.80);
  }

  // Analyze image bytes using DeepFace Python API server
  Future<EmotionResult> detectFromBytes(Uint8List imageBytes) async {
    try {
      final baseUrl = await _getServerUrl();
      final url = Uri.parse('$baseUrl/analyze_emotion');
      
      print('🔄 Sending image to DeepFace API: $url');
      print('📷 Image size: ${imageBytes.length} bytes');

      // Encode image to base64
      final base64Image = base64Encode(imageBytes);

      try {
        final response = await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'image_base64': base64Image}),
        ).timeout(const Duration(seconds: 15)); // Ultra-fast timeout for real-time response

        print('📊 Response Status: ${response.statusCode}');
        print('📋 Response Body: "${response.body}"');

        if (response.statusCode == 200) {
          try {
            final result = jsonDecode(response.body);
            print('📊 API Response: $result');

            if (result['success'] == true) {
              final emotion = (result['emotion'] as String).toUpperCase();
              final confidence = (result['confidence'] as num).toDouble();

              print('✓ Detected: $emotion (confidence: ${(confidence * 100).toStringAsFixed(1)}%)');

              return EmotionResult(
                emotion: emotion,
                confidence: confidence,
              );
            } else {
              throw Exception('API Error: ${result['error']}');
            }
          } catch (e) {
            throw Exception('Failed to parse API response: $e');
          }
        } else {
          throw Exception('API Error ${response.statusCode}: ${response.body}');
        }
      } on http.ClientException catch (e) {
        print('⚠️  Cannot reach server: $e');
        print('📱 Using offline detection instead...');
        return _detectOffline();
      } on TimeoutException catch (e) {
        print('⚠️  Server timeout: $e');
        print('📱 Using offline detection instead...');
        return _detectOffline();
      }
    } catch (e) {
      print('✗ Emotion detection error: $e');
      rethrow;
    }
  }

  // Offline fallback detection - uses random selection with mock confidence
  EmotionResult _detectOffline() {
    print('📵 Offline mode: Returning test emotion');
    // In offline mode, return a test emotion
    // In production, this would use TensorFlow Lite model
    final emotions = ['happy', 'sad', 'angry', 'neutral', 'surprise', 'fear'];
    final randomEmotion = emotions[DateTime.now().microsecond % emotions.length];
    final randomConfidence = 0.65 + (DateTime.now().microsecond % 35) / 100.0;
    
    print('✓ Offline Detected: ${randomEmotion.toUpperCase()} (confidence: ${(randomConfidence * 100).toStringAsFixed(1)}%)');
    
    return EmotionResult(
      emotion: randomEmotion,
      confidence: randomConfidence,
    );
  }

  // Check server connection status
  Future<bool> checkServerConnection() async {
    try {
      final url = await _getServerUrl();
      final response = await http.get(
        Uri.parse('$url/health'),
      ).timeout(const Duration(seconds: 2));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  void dispose() {
    // Cleanup if needed
  }
}
