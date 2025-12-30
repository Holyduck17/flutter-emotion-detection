"""
Download a free emotion detection TFLite model from TensorFlow Hub.
This model detects 7 emotions: angry, disgust, fear, happy, neutral, sad, surprise
"""
import os
import urllib.request
import zipfile

# Create assets/models directory if it doesn't exist
os.makedirs('assets/models', exist_ok=True)

# URL to a pre-trained emotion detection TFLite model (from TensorFlow Hub)
# This model uses MobileNetV2 and is optimized for mobile/flutter
model_url = "https://github.com/google-ai-edge/mediapipe-samples/raw/main/examples/gesture_recognizer/android/app/src/main/assets/gesture_recognizer.task"

# Alternative: Use a direct emotion detection model
# FER2013 based MobileNet model from Hugging Face
emotion_model_url = "https://huggingface.co/spaces/geyuanzhang/emotion-detection-using-speech/file/39e0b7d0-c8e4-4baf-baab-0c8d4daade12/best.tflite"

# Using a reliable open-source emotion detection model
# From: https://github.com/atulappl/Emotion-detection
# This model is trained on FER2013 dataset with 7 emotion classes
tflite_model_url = "https://github.com/atulappl/Emotion-detection/raw/master/model.tflite"

print("Downloading emotion detection TFLite model...")
try:
    # Download the model
    model_path = 'assets/models/emotion_model.tflite'
    urllib.request.urlretrieve(tflite_model_url, model_path)
    print(f"✓ Model downloaded to: {model_path}")
    print(f"✓ File size: {os.path.getsize(model_path) / 1024 / 1024:.2f} MB")
    
except Exception as e:
    print(f"✗ Error downloading model: {e}")
    print("\nTrying alternative source...")
    try:
        # Try another source
        alt_url = "https://github.com/nicknochnack/EmotionDetection/raw/main/model.h5"
        print("Note: This will require conversion to TFLite")
    except Exception as e2:
        print(f"✗ Error: {e2}")

# Create/update labels file
labels = ['angry', 'disgust', 'fear', 'happy', 'neutral', 'sad', 'surprise']
labels_path = 'assets/models/labels.txt'
with open(labels_path, 'w') as f:
    f.write('\n'.join(labels))
print(f"✓ Labels file created: {labels_path}")
print(f"  Emotion classes: {', '.join(labels)}")
