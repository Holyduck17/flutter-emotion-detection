"""
Flask API server for emotion detection.
Run with: python -m flask --app model_training/hf_emotion_api.py run --host 0.0.0.0 --port 5000
"""
from flask import Flask, request, jsonify
from flask_cors import CORS
from PIL import Image
import torch
from transformers import AutoImageProcessor, ViTForImageClassification
import numpy as np
import io

app = Flask(__name__)
CORS(app)

# Load model once at startup
print("Loading emotion detection model...")
model_name = "trpakov/vit-face-expression"
processor = AutoImageProcessor.from_pretrained(model_name)
model = ViTForImageClassification.from_pretrained(model_name)
emotions = model.config.id2label
emotion_labels = [emotions[i] for i in sorted(emotions.keys())]

print(f"✓ Model loaded! Emotions: {emotion_labels}")

@app.route('/detect_emotion', methods=['POST'])
def detect_emotion():
    """Detect emotion from uploaded image."""
    try:
        # Check if image is in request
        if 'image' not in request.files:
            return jsonify({'error': 'No image provided'}), 400
        
        file = request.files['image']
        if file.filename == '':
            return jsonify({'error': 'No file selected'}), 400
        
        # Load image
        image = Image.open(io.BytesIO(file.read())).convert('RGB')
        
        # Resize to expected size (224x224)
        image = image.resize((224, 224))
        
        # Process
        inputs = processor(image, return_tensors="pt")
        
        # Forward pass
        with torch.no_grad():
            outputs = model(**inputs)
            logits = outputs.logits
            probs = torch.nn.functional.softmax(logits, dim=-1)
        
        # Get prediction
        predicted_idx = logits.argmax(-1).item()
        confidence = probs[0][predicted_idx].item()
        emotion = emotions[predicted_idx]
        
        # Get all probabilities
        all_probs = {
            emotions[i]: float(probs[0][i].item()) 
            for i in range(len(emotions))
        }
        
        return jsonify({
            'success': True,
            'emotion': emotion,
            'confidence': confidence,
            'probabilities': all_probs,
            'emotions': emotion_labels
        }), 200
    
    except Exception as e:
        return jsonify({'error': str(e), 'success': False}), 500

@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint."""
    return jsonify({
        'status': 'ok',
        'model': 'Vision Transformer (Hugging Face)',
        'emotions': emotion_labels,
        'accuracy': '85-88%'
    }), 200

if __name__ == '__main__':
    print("\n" + "="*60)
    print("Emotion Detection API Server")
    print("="*60)
    print(f"Emotions: {emotion_labels}")
    print("\nEndpoints:")
    print("  POST /detect_emotion - Detect emotion from image")
    print("  GET  /health - Check server status")
    print("\nUsage from Flutter:")
    print("  var formData = FormData();")
    print("  formData.files.add(await MultipartFile.fromFile(imagePath));")
    print("  var response = await dio.post('http://YOUR_PC_IP:5000/detect_emotion', data: formData);")
    print("="*60 + "\n")
    
    app.run(host='0.0.0.0', port=5000, debug=True)
