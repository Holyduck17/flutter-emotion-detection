#!/usr/bin/env python3
"""
Test the 7-class emotion TFLite model to verify output shape.
"""

import numpy as np
import tensorflow as tf
from pathlib import Path

def test_emotion_model():
    print("🧪 Testing 7-class emotion TFLite model\n")
    
    # Load the model
    model_path = Path("runs_emotion_7class/trained_7class_v1/weights/best_saved_model/best_float32.tflite")
    
    if not model_path.exists():
        print(f"❌ Model not found at {model_path}")
        return
    
    print(f"📦 Loading TFLite model from {model_path}...")
    interpreter = tf.lite.Interpreter(model_path=str(model_path))
    interpreter.allocate_tensors()
    print("✓ Model loaded")
    
    # Get input/output tensor details
    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    
    print(f"\n📊 Input tensor details:")
    for i, inp in enumerate(input_details):
        print(f"  Input {i}:")
        print(f"    Shape: {inp['shape']}")
        print(f"    Type: {inp['dtype']}")
    
    print(f"\n📊 Output tensor details:")
    for i, out in enumerate(output_details):
        print(f"  Output {i}:")
        print(f"    Shape: {out['shape']}")
        print(f"    Type: {out['dtype']}")
    
    # Create dummy input
    input_shape = input_details[0]['shape']  # [1, 64, 64, 3]
    print(f"\n🎨 Creating dummy input with shape {input_shape}...")
    
    dummy_input = np.random.rand(*input_shape).astype(np.float32)
    
    # Run inference
    print("▶ Running inference...")
    interpreter.set_tensor(input_details[0]['index'], dummy_input)
    interpreter.invoke()
    
    # Get output
    output_data = interpreter.get_tensor(output_details[0]['index'])
    print(f"✓ Inference complete")
    
    print(f"\n📊 Output shape: {output_data.shape}")
    print(f"Output values (first row): {output_data[0]}")
    
    # Check if output has 7 classes (emotions)
    if output_data.shape[-1] == 7:
        print(f"\n✅ SUCCESS: Model outputs 7 classes as expected!")
        print(f"  Emotion classes: angry, disgust, fear, happy, sad, surprise, neutral")
    else:
        print(f"\n⚠️ WARNING: Expected 7 classes but got {output_data.shape[-1]}")
    
    # Apply softmax to get probabilities
    def softmax(x):
        e_x = np.exp(x - np.max(x))
        return e_x / e_x.sum()
    
    probs = softmax(output_data[0])
    emotions = ['angry', 'disgust', 'fear', 'happy', 'sad', 'surprise', 'neutral']
    
    print(f"\n🎭 Emotion probabilities:")
    for emotion, prob in zip(emotions, probs):
        bar = '█' * int(prob * 30)
        print(f"  {emotion:12s}: {prob*100:6.2f}% {bar}")

if __name__ == "__main__":
    test_emotion_model()
