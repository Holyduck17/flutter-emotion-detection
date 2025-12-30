#!/usr/bin/env python3
"""
Debug test: Verify the TFLite model works with the exact preprocessing the Flutter app uses.
"""

import numpy as np
import tensorflow as tf
from PIL import Image
import random
from pathlib import Path

def test_with_flutter_preprocessing():
    print("🧪 Testing TFLite model with Flutter-style preprocessing\n")
    
    # Load model
    model_path = Path("runs_emotion_7class/trained_7class_v1/weights/best_saved_model/best_float32.tflite")
    
    interpreter = tf.lite.Interpreter(model_path=str(model_path))
    interpreter.allocate_tensors()
    
    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    
    print(f"Input shape: {input_details[0]['shape']}")
    print(f"Output shape: {output_details[0]['shape']}")
    
    # Create a test image (64x64, RGB)
    print("\n📊 Test 1: Random RGB Image")
    test_img = np.random.randint(0, 256, (64, 64, 3), dtype=np.uint8)
    
    # Convert to float and normalize like Flutter does
    img_float = test_img.astype(np.float32)
    img_normalized = img_float / 255.0
    
    # Reshape to [1, 64, 64, 3]
    input_data = np.expand_dims(img_normalized, axis=0)
    print(f"Input shape after preprocessing: {input_data.shape}")
    print(f"Input dtype: {input_data.dtype}")
    print(f"Input value range: [{input_data.min():.4f}, {input_data.max():.4f}]")
    
    # Run inference
    interpreter.set_tensor(input_details[0]['index'], input_data)
    interpreter.invoke()
    
    output_data = interpreter.get_tensor(output_details[0]['index'])
    print(f"Output shape: {output_data.shape}")
    print(f"Output dtype: {output_data.dtype}")
    print(f"Output values: {output_data[0]}")
    
    # Apply softmax
    def softmax(x):
        e_x = np.exp(x - np.max(x))
        return e_x / e_x.sum()
    
    probs = softmax(output_data[0])
    emotions = ['angry', 'disgust', 'fear', 'happy', 'sad', 'surprise', 'neutral']
    
    print(f"\n🎭 Probabilities:")
    for emotion, prob in zip(emotions, probs):
        print(f"  {emotion:12s}: {prob*100:6.2f}%")
    
    top_emotion = emotions[np.argmax(probs)]
    top_prob = np.max(probs)
    print(f"\n✅ Top emotion: {top_emotion} ({top_prob*100:.1f}%)")
    
    # Test 2: Create an image that should be happy (bright)
    print("\n\n📊 Test 2: Bright Image (should be happy)")
    bright_img = np.full((64, 64, 3), 200, dtype=np.uint8)
    bright_normalized = bright_img.astype(np.float32) / 255.0
    bright_input = np.expand_dims(bright_normalized, axis=0)
    
    interpreter.set_tensor(input_details[0]['index'], bright_input)
    interpreter.invoke()
    
    output_data = interpreter.get_tensor(output_details[0]['index'])
    probs = softmax(output_data[0])
    
    print(f"Output values: {output_data[0]}")
    for emotion, prob in zip(emotions, probs):
        print(f"  {emotion:12s}: {prob*100:6.2f}%")
    
    top_emotion = emotions[np.argmax(probs)]
    top_prob = np.max(probs)
    print(f"Top emotion: {top_emotion} ({top_prob*100:.1f}%)")
    
    # Test 3: Dark image (should be sad)
    print("\n\n📊 Test 3: Dark Image (should be sad)")
    dark_img = np.full((64, 64, 3), 50, dtype=np.uint8)
    dark_normalized = dark_img.astype(np.float32) / 255.0
    dark_input = np.expand_dims(dark_normalized, axis=0)
    
    interpreter.set_tensor(input_details[0]['index'], dark_input)
    interpreter.invoke()
    
    output_data = interpreter.get_tensor(output_details[0]['index'])
    probs = softmax(output_data[0])
    
    print(f"Output values: {output_data[0]}")
    for emotion, prob in zip(emotions, probs):
        print(f"  {emotion:12s}: {prob*100:6.2f}%")
    
    top_emotion = emotions[np.argmax(probs)]
    top_prob = np.max(probs)
    print(f"Top emotion: {top_emotion} ({top_prob*100:.1f}%)")

if __name__ == "__main__":
    test_with_flutter_preprocessing()
