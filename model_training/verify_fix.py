#!/usr/bin/env python3
"""
Verify the fix works - no double softmax!
"""

import numpy as np
import tensorflow as tf
from pathlib import Path

model_path = Path("runs_emotion_7class/trained_7class_v1/weights/best_saved_model/best_float32.tflite")

interpreter = tf.lite.Interpreter(model_path=str(model_path))
interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# Test with different images
emotions = ['angry', 'disgust', 'fear', 'happy', 'sad', 'surprise', 'neutral']

print("Testing emotion detection WITHOUT double softmax\n")

for test_name, value in [("Dark", 50), ("Mid", 128), ("Bright", 200)]:
    test_input = np.full((1, 64, 64, 3), value/255.0, dtype=np.float32)
    
    interpreter.set_tensor(input_details[0]['index'], test_input)
    interpreter.invoke()
    
    output = interpreter.get_tensor(output_details[0]['index'])[0]
    
    print(f"Test: {test_name} image (value={value})")
    print(f"  Raw output (already softmax): {output}")
    print(f"  Sum: {output.sum():.6f}")
    
    # Find top
    top_idx = np.argmax(output)
    top_prob = output[top_idx]
    
    print(f"  TOP: {emotions[top_idx]} ({top_prob*100:.1f}%)")
    print()
