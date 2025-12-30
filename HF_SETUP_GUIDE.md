# Hugging Face Emotion Detection Setup Guide

## Model Details
- **Model**: Vision Transformer (trpakov/vit-face-expression)
- **Accuracy**: 85-88% on AffectNet
- **Emotions**: angry, disgust, fear, happy, neutral, sad, surprise (7 emotions)
- **Input**: 224×224 RGB image
- **Architecture**: Vision Transformer (more powerful than EfficientNet)

## Setup Instructions

### Option 1: Use Flask API Server (Recommended)

1. **Start the API server**:
```bash
cd flutter_application_1
python -m flask --app model_training/hf_emotion_api.py run --host 0.0.0.0 --port 5000
```

2. **Test the API** (on same computer):
```bash
curl -X POST -F "image=@test_image.jpg" http://localhost:5000/detect_emotion
```

3. **From Flutter app** (modify picture_capture_page.dart):
```dart
import 'package:dio/dio.dart';

// Detect emotion via API
Future<String> detectEmotionViaAPI(String imagePath) async {
  final dio = Dio();
  final formData = FormData.fromMap({
    'image': await MultipartFile.fromFile(imagePath),
  });
  
  try {
    final response = await dio.post(
      'http://YOUR_PC_IP:5000/detect_emotion',  // Replace with your PC IP
      data: formData,
      connectTimeout: Duration(seconds=30),
    );
    
    if (response.statusCode == 200) {
      final result = response.data;
      return result['emotion'];  // Returns emotion label
    }
  } catch (e) {
    print('Error: $e');
  }
  
  return 'unknown';
}
```

### Option 2: Use Python Backend

If you want to run the model locally on your PC as a backend service:

```bash
python model_training/hf_emotion_detector.py
```

### Option 3: Direct TFLite (Advanced)

Convert the model to TFLite for on-device inference (requires ONNX conversion).

## Flutter Integration Steps

### Step 1: Add HTTP Dependency
In `pubspec.yaml`:
```yaml
dependencies:
  dio: ^5.0.0
  http: ^1.0.0
```

### Step 2: Find Your PC IP
```bash
# Windows
ipconfig

# Look for IPv4 Address under your network adapter
# Example: 192.168.1.100
```

### Step 3: Modify Flutter Code
In `lib/pages/picture_capture_page.dart`:

```dart
Future<Map<String, dynamic>> _classifyImageViaAPI(File imageFile) async {
  try {
    final dio = Dio();
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(imageFile.path),
    });
    
    final response = await dio.post(
      'http://192.168.1.100:5000/detect_emotion',  // Your PC IP
      data: formData,
      connectTimeout: Duration(seconds=30),
    );
    
    if (response.statusCode == 200) {
      return response.data;
    }
  } catch (e) {
    print('API Error: $e');
  }
  
  return {'emotion': 'error', 'confidence': 0.0};
}
```

### Step 4: Build and Deploy
```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## API Endpoints

### POST /detect_emotion
Detect emotion from uploaded image.

**Request**:
- Content-Type: multipart/form-data
- Form field: `image` (image file)

**Response** (success):
```json
{
  "success": true,
  "emotion": "happy",
  "confidence": 0.95,
  "probabilities": {
    "angry": 0.02,
    "disgust": 0.01,
    "fear": 0.00,
    "happy": 0.95,
    "neutral": 0.01,
    "sad": 0.00,
    "surprise": 0.01
  },
  "emotions": ["angry", "disgust", "fear", "happy", "neutral", "sad", "surprise"]
}
```

### GET /health
Check server status.

**Response**:
```json
{
  "status": "ok",
  "model": "Vision Transformer (Hugging Face)",
  "emotions": ["angry", "disgust", "fear", "happy", "neutral", "sad", "surprise"],
  "accuracy": "85-88%"
}
```

## Troubleshooting

### Server won't start
```bash
# Make sure Flask is installed
pip install flask flask-cors

# Check if port 5000 is available
# If not, change port: flask run --port 5001
```

### Connection refused from Flutter
- Check firewall settings (allow Python through)
- Verify PC IP address is correct
- Make sure phone is on same network
- Try pinging from phone: `ping YOUR_PC_IP`

### Model download fails
- Check internet connection
- The model (~343 MB) will be cached after first download
- First run may take 1-2 minutes

### Slow inference
- First inference is slower due to model initialization
- Subsequent predictions should be <1 second
- If slow: check network latency or upgrade to local inference

## Performance Comparison

| Model | Accuracy | Size | Speed | Emotions |
|-------|----------|------|-------|----------|
| MobileNetV2 (Roboflow) | 66.7% | 2 MB | Fast | 3 only |
| EfficientNetB0 (Roboflow) | 100% (limited data) | 4.7 MB | Medium | 3 only |
| **Vision Transformer (HF)** | **85-88%** | 343 MB | Medium | **7 all** |

## Next Steps

1. Start the API server on your PC
2. Get your PC's IP address
3. Update the Flutter code with correct IP
4. Build and test on device
5. Emotions should now work for all 7 classes!

## Questions?

Check the Flask API console for debug information:
```
 * Running on http://0.0.0.0:5000
 * POST /detect_emotion - Incoming request with image
 * Inference result: happy (95%)
```
