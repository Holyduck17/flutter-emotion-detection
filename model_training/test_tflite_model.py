"""Test the exported TFLite model to verify output format."""
import numpy as np
import tensorflow as tf
from PIL import Image

# Load the TFLite model
model_path = r"c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\emotional_detection_app\assets\models\yolov8_emotion.tflite"

interpreter = tf.lite.Interpreter(model_path=model_path)
interpreter.allocate_tensors()

# Get input and output details
input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

print("Input Details:")
for inp in input_details:
    print(f"  Name: {inp['name']}")
    print(f"  Shape: {inp['shape']}")
    print(f"  Type: {inp['dtype']}")

print("\nOutput Details:")
for i, out in enumerate(output_details):
    print(f"Output {i}:")
    print(f"  Name: {out['name']}")
    print(f"  Shape: {out['shape']}")
    print(f"  Type: {out['dtype']}")

# Create a dummy input (640x640 RGB image)
input_shape = input_details[0]['shape']
print(f"\nCreating dummy input with shape: {input_shape}")

# Generate random image data (normalized to 0-1)
dummy_input = np.random.rand(*input_shape).astype(np.float32)

# Set input
interpreter.set_tensor(input_details[0]['index'], dummy_input)

# Run inference
print("\nRunning inference...")
interpreter.invoke()

# Get output
print("\nRetrieving output...")
for i, out in enumerate(output_details):
    output_data = interpreter.get_tensor(out['index'])
    print(f"Output {i} shape: {output_data.shape}")
    print(f"Output {i} dtype: {output_data.dtype}")
    print(f"Output {i} sample values: {output_data.flat[:10]}")
    
    # Analyze the output
    if output_data.shape[1:] == (7, 8400):
        print(f"  → Detected YOLOv8 format: [batch, 7_channels, 8400_anchors]")
        print(f"  → Each channel has 8400 values")
        # Get max value from each channel to infer emotion
        for ch_idx in range(7):
            max_val = np.max(output_data[0, ch_idx, :])
            print(f"     Channel {ch_idx} max value: {max_val}")

print("\nModel test complete!")
