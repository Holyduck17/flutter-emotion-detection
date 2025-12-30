import cv2
import base64
import numpy as np
from flask import Flask, request, jsonify
from deepface import DeepFace
from io import BytesIO

app = Flask(__name__)

@app.route('/analyze_emotion', methods=['POST'])
def analyze_emotion():
    """
    Expects a POST request with image data (base64 encoded or binary)
    Returns emotion detection results
    """
    try:
        print(f"📥 Received request from {request.remote_addr}")
        print(f"📦 Request headers: {request.headers}")
        
        # Get image data from request
        if request.json is None:
            print("❌ No JSON data in request")
            return jsonify({'error': 'No JSON data provided'}), 400
            
        if 'image_base64' in request.json:
            # Base64 encoded image
            print("📸 Processing base64 image...")
            image_data = request.json['image_base64']
            image_bytes = base64.b64decode(image_data)
            nparr = np.frombuffer(image_bytes, np.uint8)
            frame = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
            print(f"✓ Image decoded: {frame.shape if frame is not None else 'Failed'}")
        elif 'file' in request.files:
            # Image file
            file = request.files['file']
            image_bytes = file.read()
            nparr = np.frombuffer(image_bytes, np.uint8)
            frame = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        else:
            print("❌ No image_base64 or file in request")
            return jsonify({'error': 'No image data provided'}), 400

        if frame is None:
            print("❌ Failed to decode image")
            return jsonify({'error': 'Invalid image data'}), 400

        # Analyze the frame for emotion
        print("🔍 Analyzing emotion with DeepFace...")
        result = DeepFace.analyze(frame, actions=['emotion'], enforce_detection=False)
        print(f"✓ DeepFace analysis complete: {result}")

        if isinstance(result, list) and len(result) > 0:
            # Get the first face detected
            face_result = result[0]
            dominant_emotion = face_result['dominant_emotion']
            emotion_scores = face_result['emotion']

            # Convert numpy float32 to Python float for JSON serialization
            confidence_value = float(emotion_scores.get(dominant_emotion, 0))
            all_emotions_dict = {k: float(v) for k, v in emotion_scores.items()}

            response = {
                'success': True,
                'emotion': dominant_emotion,
                'confidence': confidence_value,
                'all_emotions': all_emotions_dict
            }
            print(f"✓ Sending response: {response}")
            return jsonify(response)
        else:
            print("⚠️ No face detected in image")
            return jsonify({
                'success': False,
                'error': 'No face detected'
            }), 400

    except Exception as e:
        print(f"❌ Error: {type(e).__name__}: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({'status': 'ok'})

if __name__ == '__main__':
    print("🚀 Starting emotion detection API server on http://localhost:5000")
    print("📝 POST http://localhost:5000/analyze_emotion with image data")
    app.run(host='0.0.0.0', port=5000, debug=False)
