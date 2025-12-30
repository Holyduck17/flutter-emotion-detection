import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../services/vgg_emotion_detector.dart';
import '../services/local_storage_service.dart';
import '../constants/app_colors.dart';
import 'emotion_record_page.dart';

class PictureCapturePage extends StatefulWidget {
  const PictureCapturePage({super.key, this.username});
  final String? username;

  @override
  State<PictureCapturePage> createState() => _PictureCapturePageState();
}

class _PictureCapturePageState extends State<PictureCapturePage> {
  CameraController? _controller;
  VGGEmotionDetector? _emotionDetector;
  bool _initializing = true;
  bool _isProcessing = false;
  String? _lastDetectedEmotion;
  double? _lastConfidence;
  bool _autoCapturingEnabled = true;
  DateTime _lastEmotionTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeEmotionDetector();
    _initializeCamera();
  }

  Future<void> _initializeEmotionDetector() async {
    try {
      _emotionDetector = VGGEmotionDetector();
      await _emotionDetector!.initialize();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Emotion detector loaded'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('✗ Error initializing emotion detector: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✗ Error: $e'), duration: const Duration(seconds: 3)),
        );
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showError('No cameras available');
        return;
      }

      // Use front (selfie) camera
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        frontCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (!mounted) return;

      // Start emotion detection stream
      _startRealTimeDetection();

      setState(() => _initializing = false);
    } catch (e) {
      _showError('Camera error: $e');
    }
  }

  void _startRealTimeDetection() {
    _controller?.startImageStream((CameraImage cameraImage) async {
      if (_isProcessing || !_autoCapturingEnabled) return;
      _isProcessing = true;

      try {
        // Convert YUV420 to RGB
        final image = _convertYUV420ToImage(cameraImage);
        if (image == null) {
          _isProcessing = false;
          return;
        }

        // Extract center 50% of image (where face likely is)
        final centerSize = (image.width < image.height ? image.width : image.height) * 0.5;
        final left = (image.width - centerSize) / 2;
        final top = (image.height - centerSize) / 2;

        final croppedImage = img.copyCrop(
          image,
          x: left.toInt(),
          y: top.toInt(),
          width: centerSize.toInt(),
          height: centerSize.toInt(),
        );

        // Resize to 48x48 for emotion model
        final resizedImage = img.copyResize(croppedImage, width: 48, height: 48);

        // Run emotion detection
        if (_emotionDetector != null) {
          final imageBytes = Uint8List.fromList(img.encodePng(resizedImage));
          final result = await _emotionDetector!.detectFromBytes(imageBytes);

          // Limit updates to 1 per second to avoid spam
          final now = DateTime.now();
          if (now.difference(_lastEmotionTime).inMilliseconds > 1000) {
            if (mounted) {
              setState(() {
                _lastDetectedEmotion = result.emotion;
                _lastConfidence = result.confidence;
              });
            }
            _lastEmotionTime = now;

            print('✓ Emotion: ${result.emotion} (${(result.confidence * 100).toStringAsFixed(1)}%)');

            // Save to history
            if (widget.username != null) {
              await LocalStorageService.addEmotionHistoryRecord(
                username: widget.username!,
                emotion: result.emotion,
                timestamp: DateTime.now(),
              );
            }
          }
        }
      } catch (e) {
        print('Error: $e');
      } finally {
        _isProcessing = false;
      }
    });
  }

  img.Image? _convertYUV420ToImage(CameraImage image) {
    try {
      final int width = image.width;
      final int height = image.height;
      final int uvPixelStride = image.planes[1].bytesPerPixel ?? 1;

      final img.Image imgImage = img.Image(width: width, height: height);

      final yPlane = image.planes[0];
      final uPlane = image.planes[1];
      final vPlane = image.planes[2];

      final yBytes = yPlane.bytes;
      final uBytes = uPlane.bytes;
      final vBytes = vPlane.bytes;

      for (int h = 0; h < height; h++) {
        for (int w = 0; w < width; w++) {
          final uvIndex = (h ~/ 2) * uPlane.bytesPerRow + (w ~/ 2) * uvPixelStride;
          final yIndex = h * yPlane.bytesPerRow + w;

          final y = yBytes[yIndex];
          final u = uBytes[uvIndex];
          final v = vBytes[uvIndex];

          int r = (y + 1.402 * (v - 128)).toInt().clamp(0, 255);
          int g = (y - 0.344136 * (u - 128) - 0.714136 * (v - 128)).toInt().clamp(0, 255);
          int b = (y + 1.772 * (u - 128)).toInt().clamp(0, 255);

          imgImage.setPixelRgba(w, h, r, g, b, 255);
        }
      }

      return imgImage;
    } catch (e) {
      print('✗ Error converting YUV to image: $e');
      return null;
    }
  }

  void _toggleAutoCapture() {
    setState(() => _autoCapturingEnabled = !_autoCapturingEnabled);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _autoCapturingEnabled ? '✓ Real-time detection enabled' : '✗ Real-time detection disabled',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _getEmotionEmoji(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return '😊';
      case 'sad':
        return '😢';
      case 'angry':
        return '😠';
      case 'fear':
        return '😨';
      case 'surprise':
        return '😲';
      case 'disgust':
        return '🤢';
      case 'neutral':
        return '😐';
      default:
        return '😶';
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _emotionDetector?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Real-Time Emotion Detection'),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _autoCapturingEnabled ? Icons.videocam : Icons.videocam_off,
              color: Colors.white,
            ),
            onPressed: _toggleAutoCapture,
            tooltip: _autoCapturingEnabled ? 'Disable auto-capture' : 'Enable auto-capture',
          ),
        ],
      ),
      body: _initializing
          ? const Center(child: CircularProgressIndicator())
          : _controller == null
              ? Center(
                  child: Text(
                    'Unable to initialize camera',
                    style: theme.textTheme.bodyLarge,
                  ),
                )
              : Stack(
                  children: [
                    // Camera preview
                    CameraPreview(_controller!),

                    // Top info bar
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.4),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Center emotion display
                    if (_lastDetectedEmotion != null)
                      Positioned.fill(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _getEmotionEmoji(_lastDetectedEmotion!),
                                  style: const TextStyle(fontSize: 80),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  _lastDetectedEmotion!.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 48,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Confidence: ${(_lastConfidence! * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned.fill(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.face_outlined,
                                  color: Colors.white,
                                  size: 60,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Point your face toward camera\nCenter region will be analyzed',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Bottom info
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _autoCapturingEnabled ? '🎥 Real-time detection active' : '⏸️ Real-time detection paused',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.secondary,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EmotionRecordPage(
              username: widget.username,
            ),
          ),
        ),
        child: const Icon(Icons.history, color: Colors.white),
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

