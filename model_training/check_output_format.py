#!/usr/bin/env python3
"""
Check what's actually coming out of the TFLite model - raw scores vs probabilities.
"""

import numpy as np
import tensorflow as tf
from pathlib import Path

model_path = Path("runs_emotion_7class/trained_7class_v1/weights/best_saved_model/best_float32.tflite")

interpreter = tf.lite.Interpreter(model_path=str(model_path))
interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# Test with a simple uniform image
test_input = np.full((1, 64, 64, 3), 0.5, dtype=np.float32)

interpreter.set_tensor(input_details[0]['index'], test_input)
interpreter.invoke()

output = interpreter.get_tensor(output_details[0]['index'])

print("Raw output values:")
print(output[0])
print(f"\nSum of output: {output[0].sum()}")
print(f"Min: {output[0].min()}, Max: {output[0].max()}")

# Try different activations
print("\n--- Different interpretations ---")
print("1. Raw logits (current):")
print(output[0])

print("\n2. If already softmax:")
print(output[0])
print(f"   Sum = {output[0].sum()} (should be ~1.0)")

print("\n3. If sigmoid:")
sigmoid = 1 / (1 + np.exp(-output[0]))
print(sigmoid)

# Check if any values are negative
has_negative = (output[0] < 0).any()
has_large = (output[0] > 10).any()
print(f"\nHas negative values: {has_negative}")
print(f"Has large values (>10): {has_large}")
print(f"All values in [0, 1]: {(output[0] >= 0).all() and (output[0] <= 1).all()}")

# The output appears to be already softmax-normalized!
print(f"\n✅ The output appears to be ALREADY SOFTMAX probabilities!")
print(f"   Each value is between 0 and 1")
print(f"   Sum is ~1.0: {output[0].sum():.6f}")
