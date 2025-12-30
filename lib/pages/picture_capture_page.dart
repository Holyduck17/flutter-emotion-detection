import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import '../constants/app_colors.dart';
import '../services/huggingface_emotion_detector.dart';
import '../services/firestore_service.dart';
import '../services/firebase_auth_service.dart';
import '../config/app_config.dart';
import 'package:image/image.dart' as img;
import 'package:network_info_plus/network_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PictureCapturePage extends StatefulWidget {
  const PictureCapturePage({super.key, this.username});
  final String? username;

  @override
  State<PictureCapturePage> createState() => _PictureCapturePageState();
}

class _PictureCapturePageState extends State<PictureCapturePage> with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  HuggingFaceEmotionDetector? _emotionDetector;
  FirestoreService? _firestoreService;
  FirebaseAuthService? _authService;
  
  bool _isLoading = false;
  bool _isCameraReady = false;
  bool _isRealTimeMode = true;
  bool _isProcessing = false;
  bool _isServerConnected = false;
  bool _isPsychiatrist = false;
  
  String? _detectedEmotion;
  double? _confidence;
  List<CameraDescription>? _cameras;
  String? _selectedPatientName;
  int _currentCameraIndex = 0;
  
  Timer? _realTimeTimer;
  Timer? _serverCheckTimer;
  AnimationController? _animationController;
  Animation<double>? _fadeAnimation;
  
  static const int CONFIDENCE_THRESHOLD = 60; // 60% confidence required to save to Firestore
  static const int FRAME_INTERVAL = 500; // Process frame every 500ms (real-time detection)

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController!, curve: Curves.easeIn),
    );
    _animationController!.forward();
    _initializeCamera();
    _initializeDetector();
    _initializeServices();
    _checkUserRole();
    _startRealTimeDetection();
    _startServerHealthCheck();
  }

  Future<void> _checkUserRole() async {
    final user = _authService?.currentUser;
    if (user != null) {
      final profile = await _authService!.getUserProfile(user.uid);
      if (profile != null && profile['role'] == 'psychiatry') {
        setState(() => _isPsychiatrist = true);
        // Show patient selection dialog
        _showPatientSelectionDialog();
      }
    }
  }

  Future<void> _showPatientSelectionDialog() async {
    final patientNameController = TextEditingController();
    
    final patientName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Patient Note'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter a patient name or identifier for your records:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: patientNameController,
              decoration: const InputDecoration(
                labelText: 'Patient Name/ID',
                hintText: 'e.g., John Doe or Patient #123',
                prefixIcon: Icon(Icons.person),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 8),
            const Text(
              'This is just a label for your reference',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (patientNameController.text.trim().isNotEmpty) {
                Navigator.pop(ctx, patientNameController.text.trim());
              }
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    
    if (patientName != null && patientName.isNotEmpty) {
      setState(() {
        _selectedPatientName = patientName;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Detecting for: $patientName'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      // If cancelled, go back
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _startServerHealthCheck() async {
    // Try to auto-discover server first if not connected
    await _autoDiscoverServer();
    
    // Check server connection immediately
    await _checkServerConnection();
    
    // Then check every 10 seconds
    _serverCheckTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _checkServerConnection();
    });
  }

  Future<void> _autoDiscoverServer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentIP = prefs.getString('deepface_server_ip');
      
      // If we already have an IP that works, skip discovery
      if (currentIP != null && currentIP.isNotEmpty) {
        final testUrl = 'http://$currentIP/health';
        try {
          final response = await http.get(Uri.parse(testUrl)).timeout(const Duration(seconds: 1));
          if (response.statusCode == 200) {
            print('✓ Server already configured at $currentIP');
            return; // Server is reachable, no need to discover
          }
        } catch (e) {
          print('⚠️ Saved server IP not reachable, trying auto-discovery...');
        }
      }
      
      // Get WiFi IP to determine subnet
      final info = NetworkInfo();
      final wifiIP = await info.getWifiIP();
      
      if (wifiIP == null || wifiIP.isEmpty) {
        print('⚠️ Not connected to WiFi, skipping auto-discovery');
        return;
      }
      
      print('📡 Auto-discovering server on network $wifiIP...');
      
      // Extract subnet
      final parts = wifiIP.split('.');
      if (parts.length != 4) return;
      
      final subnet = '${parts[0]}.${parts[1]}.${parts[2]}';
      
      // Common IPs to check for server
      final ipsToCheck = [
        parts[3], // Same as device
        '1',      // Router
        '100', '101', '102', '103', '104', '105',
        '150', '151', '152', '153', '154', '155',
        '2', '10', '20', '50',
      ];
      
      // Scan for server (quick scan with 500ms timeout per IP)
      for (final lastOctet in ipsToCheck) {
        final testIP = '$subnet.$lastOctet:5000';
        
        try {
          final response = await http.get(
            Uri.parse('http://$testIP/health'),
          ).timeout(const Duration(milliseconds: 500));
          
          if (response.statusCode == 200) {
            print('✓ Server found at $testIP');
            await prefs.setString('deepface_server_ip', testIP);
            
            // Update the emotion detector with new server IP
            _emotionDetector = HuggingFaceEmotionDetector(apiKey: AppConfig.getApiKey());
            
            if (mounted) {
              setState(() {
                _isServerConnected = true;
              });
            }
            return; // Found server, stop scanning
          }
        } catch (e) {
          // This IP didn't work, try next
          continue;
        }
      }
      
      print('⚠️ No server found on network');
    } catch (e) {
      print('Error during auto-discovery: $e');
    }
  }

  Future<void> _checkServerConnection() async {
    if (_emotionDetector == null) return;
    
    final isConnected = await _emotionDetector!.checkServerConnection();
    if (mounted && isConnected != _isServerConnected) {
      setState(() {
        _isServerConnected = isConnected;
      });
    }
  }

  Future<void> _initializeServices() async {
    _firestoreService = FirestoreService();
    _authService = FirebaseAuthService();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isEmpty) {
        _showError('No camera found on device');
        return;
      }

      // Find front camera by default
      _currentCameraIndex = _cameras!.indexWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
      );
      if (_currentCameraIndex == -1) {
        _currentCameraIndex = 0;
      }

      _cameraController = CameraController(
        _cameras![_currentCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() => _isCameraReady = true);
      }
    } catch (e) {
      _showError('Camera initialization failed: $e');
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras == null || _cameras!.length < 2) {
      _showError('No other camera available');
      return;
    }

    setState(() {
      _isCameraReady = false;
      _isProcessing = true;
    });

    try {
      // Switch to next camera
      _currentCameraIndex = (_currentCameraIndex + 1) % _cameras!.length;

      await _cameraController?.dispose();
      
      _cameraController = CameraController(
        _cameras![_currentCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      
      if (mounted) {
        setState(() {
          _isCameraReady = true;
          _isProcessing = false;
        });
      }
    } catch (e) {
      _showError('Failed to flip camera: $e');
      setState(() {
        _isCameraReady = false;
        _isProcessing = false;
      });
    }
  }

  @override
  void dispose() {
    // Stop all timers
    _realTimeTimer?.cancel();
    _serverCheckTimer?.cancel();
    
    // Dispose camera and animation controllers
    _cameraController?.dispose();
    _animationController?.dispose();
    
    // Reset state variables for fresh start next time
    _isProcessing = false;
    _isCameraReady = false;
    _detectedEmotion = null;
    _confidence = null;
    
    super.dispose();
  }

  void _initializeDetector() {
    try {
      _emotionDetector = HuggingFaceEmotionDetector(apiKey: AppConfig.getApiKey());
    } catch (e) {
      print('Error initializing detector: $e');
    }
  }

  void _startRealTimeDetection() {
    if (!_isRealTimeMode || _emotionDetector == null) return;
    
    _realTimeTimer = Timer.periodic(
      Duration(milliseconds: FRAME_INTERVAL),
      (_) => _processFrame(),
    );
  }

  Future<void> _processFrame() async {
    if (_isProcessing || _cameraController == null || !_isCameraReady) {
      print('⏭️ Skipping frame: processing=\$_isProcessing, camera=\$(_cameraController == null), ready=\$_isCameraReady');
      return;
    }
    if (!mounted) return;

    setState(() => _isProcessing = true);

    try {
      print('📸 Capturing frame for emotion detection...');
      
      // Capture image
      final XFile imageFile = await _cameraController!.takePicture();
      final bytes = await imageFile.readAsBytes();
      print('✓ Frame captured: ${bytes.length} bytes');
      
      // Convert to JPEG and resize for faster processing
      final image = img.decodeImage(bytes);
      if (image == null) throw Exception('Failed to decode image');
      
      // Resize to 360x480 for ultra-fast real-time detection
      final resized = img.copyResize(image, 
        width: image.width > 480 ? 360 : image.width,
        height: image.height > 480 ? 480 : image.height);
      
      final jpegBytes = Uint8List.fromList(img.encodeJpg(resized, quality: 75));
      print('✓ Image optimized: ${jpegBytes.length} bytes (ultra-fast processing)');
      
      // Send to emotion detection API
      print('🔄 Sending to emotion detector...');
      final result = await _emotionDetector!.detectFromBytes(jpegBytes);
      print('✓✓✓ EMOTION DETECTED: ${result.emotion} (${result.confidence.toStringAsFixed(1)}%)');
      
      if (!mounted) return;
      
      setState(() {
        _detectedEmotion = result.emotion;
        _confidence = result.confidence;
      });

      print('✓ UI updated with emotion: ${result.emotion}');

      // Auto-save if confidence is high
      if (result.confidence >= CONFIDENCE_THRESHOLD) {
        print('✓ Confidence >= $CONFIDENCE_THRESHOLD%, saving to Firestore...');
        await _saveEmotionRecord(result.emotion, result.confidence, jpegBytes);
        _showAutoCapture(result.emotion, result.confidence);
      }
    } catch (e) {
      print('❌ ERROR in _processFrame: \$e');
      print('📍 Stack trace: ${StackTrace.current}');
      // Continue processing even if one frame fails
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _saveEmotionRecord(String emotion, double confidence, Uint8List imageBytes) async {
    try {
      final user = _authService?.currentUser;
      print('🔥 Saving emotion record: user=${user?.uid}, emotion=$emotion, confidence=${confidence.toStringAsFixed(1)}%');
      
      if (user == null) {
        print('❌ No user logged in, cannot save');
        _showError('User not logged in');
        return;
      }

      String imageBase64 = '';
      
      // Convert image to base64
      if (imageBytes.isNotEmpty) {
        try {
          print('📸 Converting image to base64...');
          imageBase64 = base64Encode(imageBytes);
          print('✅ Image converted: ${imageBase64.length} characters');
        } catch (e) {
          print('⚠️ Base64 encoding failed: $e');
          // Continue without image
        }
      }

      print('⏳ Saving emotion record to Firestore with image...');
      
      await _firestoreService?.addEmotionRecord(
        userId: user.uid,
        emotion: emotion,
        confidence: confidence,
        timestamp: DateTime.now().toString(),
        imageBase64: imageBase64,
        patientName: _isPsychiatrist ? _selectedPatientName : null,
      );
      print('✅ Successfully saved emotion record to Firestore!');
      
      if (_isPsychiatrist && _selectedPatientName != null) {
        print('📝 Patient note: $_selectedPatientName');
      }
    } catch (e) {
      print('❌ Error saving emotion record: $e');
      print('📍 Error type: ${e.runtimeType}');
      _showError('Failed to save: ${e.toString()}');
    }
  }

  void _showAutoCapture(String emotion, double confidence) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '✓ Captured: ${emotion.toUpperCase()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Confidence: ${confidence.toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _captureAndDetect() async {
    if (_cameraController == null || !_isCameraReady) {
      _showError('Camera not ready');
      return;
    }

    if (_emotionDetector == null) {
      _showError('Emotion detector not initialized');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Capture image
      final XFile imageFile = await _cameraController!.takePicture();
      
      // Read image bytes
      final bytes = await imageFile.readAsBytes();
      
      // Convert to JPEG if needed
      final image = img.decodeImage(bytes);
      if (image == null) {
        throw Exception('Failed to decode image');
      }
      
      // Encode as JPEG
      final jpegBytes = Uint8List.fromList(img.encodeJpg(image));
      
      // Send to emotion detection API
      final result = await _emotionDetector!.detectFromBytes(jpegBytes);
      
      if (mounted) {
        setState(() {
          _detectedEmotion = result.emotion;
          _confidence = result.confidence;
        });
        _showSuccess('Emotion detected successfully!');
      }
    } on Exception catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.contains('Network error') || errorMsg.contains('Connection') || errorMsg.contains('connect')) {
        _showError('Cannot connect to server\n\nCheck:\n• Python server is running\n• Phone and PC on same WiFi\n• Server IP: 192.168.112.129');
      } else if (errorMsg.contains('No face detected')) {
        _showError('No face detected\n\nPlease position your face clearly in the blue frame');
      } else {
        _showError('Detection failed\n\n${errorMsg.replaceAll('Exception: ', '')}');
      }
    } catch (e) {
      _showError('Unexpected error\n\n$e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Detection Failed',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(fontSize: 16))),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  IconData _getEmotionIcon(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return Icons.sentiment_very_satisfied;
      case 'sad':
        return Icons.sentiment_dissatisfied;
      case 'angry':
        return Icons.sentiment_very_dissatisfied;
      case 'surprise':
      case 'surprised':
        return Icons.sentiment_neutral;
      case 'fear':
        return Icons.psychology;
      case 'disgust':
        return Icons.sick;
      case 'neutral':
      default:
        return Icons.sentiment_neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          // Server connection status indicator - smaller and compact
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 8, right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: _isServerConnected
                  ? Colors.blue.withOpacity(0.2)
                  : Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isServerConnected ? Colors.blue : Colors.red,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isServerConnected ? Icons.cloud_done : Icons.cloud_off,
                  color: _isServerConnected ? Colors.blue : Colors.red,
                  size: 12,
                ),
                const SizedBox(width: 4),
                Text(
                  _isServerConnected ? 'OK' : 'OFF',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    color: _isServerConnected ? Colors.blue : Colors.red,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: !_isCameraReady
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      // Camera Preview
                      SizedBox(
                        width: double.infinity,
                        child: CameraPreview(_cameraController!),
                      ),
                      // Overlay guide + Real-time indicator
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Real-time status badge
                            if (_isRealTimeMode)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.green.withOpacity(0.5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.fiber_manual_record, color: Colors.white, size: 12),
                                    SizedBox(width: 8),
                                    Text(
                                      'LIVE DETECTION',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 20),
                            Container(
                              width: 250,
                              height: 250,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _isProcessing ? Colors.green : AppColors.primary,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Center(
                                child: Text(
                                  'Position your face\nin the frame',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    backgroundColor: Colors.black54,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Camera flip button - bottom right
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.flip_camera_android_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                            onPressed: _isCameraReady ? _flipCamera : null,
                            tooltip: 'Flip Camera',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom controls - Beautiful gradient design
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.black.withOpacity(0.95),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Result Display
                      if (_detectedEmotion != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary.withOpacity(0.3),
                                AppColors.primaryLight.withOpacity(0.2),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.primary, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _getEmotionIcon(_detectedEmotion!),
                                    color: AppColors.primary,
                                    size: 32,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _detectedEmotion!.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check_circle, color: Colors.greenAccent, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${_confidence!.toStringAsFixed(1)}% Confident',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      
                      // Control Buttons Row
                      Row(
                        children: [
                          // Toggle Real-time Mode
                          Expanded(
                            child: Container(
                              height: 60,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: _isRealTimeMode
                                      ? [Colors.green.shade600, Colors.green.shade700]
                                      : [Colors.grey.shade600, Colors.grey.shade700],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  if (_isRealTimeMode)
                                    BoxShadow(
                                      color: Colors.green.withOpacity(0.4),
                                      blurRadius: 12,
                                    ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      _isRealTimeMode = !_isRealTimeMode;
                                      if (_isRealTimeMode) {
                                        _startRealTimeDetection();
                                      } else {
                                        _realTimeTimer?.cancel();
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(30),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isRealTimeMode ? Icons.videocam : Icons.videocam_off,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _isRealTimeMode ? 'LIVE' : 'OFF',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Manual Capture Button
                          Expanded(
                            child: Container(
                              height: 60,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: _isLoading
                                      ? [Colors.grey, Colors.grey.shade700]
                                      : [AppColors.primary, AppColors.primaryLight],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.4),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _isLoading ? null : _captureAndDetect,
                                  borderRadius: BorderRadius.circular(30),
                                  child: Center(
                                    child: _isLoading
                                        ? Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: const [
                                              SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Analyzing...',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          )
                                        : Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: const [
                                              Icon(Icons.camera_alt, color: Colors.white),
                                              SizedBox(width: 8),
                                              Text(
                                                'CAPTURE',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.info_outline, color: Colors.white60, size: 14),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Live mode: auto saves when confident',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

