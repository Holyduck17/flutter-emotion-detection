# 🎭 Emotion Detection Setup Guide

## Quick Start (3 Steps)

### Step 1: Install Dependencies
```powershell
cd "c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\face-emotion-recognition"
pip install flask deepface opencv-python numpy tensorflow
```

### Step 2: Start the Server
```powershell
python api_server.py
```
✅ You should see: `🚀 Starting emotion detection API server on http://localhost:5000`

### Step 3: Test the Server
```powershell
# In a new terminal window
python test_server.py
```

---

## Configuration Options

### For Android Emulator
✅ Already configured! The app uses `10.0.2.2:5000` which maps to `localhost` on your PC.

### For Real Android Device
1. **Get your PC's IP address:**
   ```powershell
   ipconfig
   ```
   Look for `IPv4 Address` (e.g., 192.168.1.100)

2. **Make sure PC and phone are on the same WiFi network**

3. **Update the Flutter app:**
   Edit `lib/services/huggingface_emotion_detector.dart`
   Change line 15:
   ```dart
   static const String _baseUrl = 'http://192.168.1.100:5000'; // Use your PC's IP
   ```

4. **Allow firewall access:**
   ```powershell
   # Run as Administrator
   netsh advfirewall firewall add rule name="Flask Server" dir=in action=allow protocol=TCP localport=5000
   ```

---

## Troubleshooting

### Server won't start
❌ Error: "Address already in use"
✅ Solution: Another app is using port 5000
```powershell
# Find what's using port 5000
netstat -ano | findstr :5000
# Kill that process (replace PID with the number shown)
taskkill /PID <PID> /F
```

### Flutter app can't connect
❌ Error: "Network error" or "Connection refused"
✅ Solutions:
1. Make sure server is running (`python api_server.py`)
2. Check firewall isn't blocking port 5000
3. For real device: Verify PC IP is correct
4. For real device: Ensure same WiFi network

### Slow detection
❌ Takes 10+ seconds
✅ Normal on first run! DeepFace downloads models (~100MB) on first use
   Subsequent detections will be faster (2-5 seconds)

---

## Testing Workflow

### Manual Test (Browser)
1. Start server: `python api_server.py`
2. Open: `http://localhost:5000/health`
3. Should see: `{"status":"ok"}`

### Automated Test
```powershell
python test_server.py
```

### Full Integration Test
1. Start Python server
2. Open Flutter app on device/emulator
3. Navigate to "Emotion Detection" page
4. Click "Test Detection"
5. Should see emotion result

---

## Performance Tips

### Optimize Server
- Use `enforce_detection=False` (already set) for faster processing
- Consider reducing image resolution in Flutter app before sending
- Run server on SSD for faster model loading

### Optimize Flutter App
- Resize images to 640x480 before sending
- Add loading indicator during detection
- Cache results to avoid duplicate API calls

---

## API Reference

### Endpoint: `/analyze_emotion`
**Method:** POST  
**Content-Type:** application/json

**Request:**
```json
{
  "image_base64": "<base64 encoded JPEG/PNG>"
}
```

**Response (Success):**
```json
{
  "success": true,
  "emotion": "happy",
  "confidence": 0.95,
  "all_emotions": {
    "happy": 0.95,
    "neutral": 0.03,
    "sad": 0.01,
    "angry": 0.005,
    "surprise": 0.004,
    "fear": 0.001,
    "disgust": 0.0005
  }
}
```

**Response (Error):**
```json
{
  "success": false,
  "error": "No face detected"
}
```

### Endpoint: `/health`
**Method:** GET  
**Response:** `{"status":"ok"}`

---

## Next Steps

After setup:
1. ✅ Test server with `test_server.py`
2. ✅ Update Flutter app IP if using real device
3. ✅ Test from Flutter app
4. ✅ Integrate with camera capture
5. ✅ Save results to Firebase

Happy coding! 🚀
