import os
os.environ['TF_CPP_MIN_LOG_LEVEL'] = '3'

import tensorflow as tf
import numpy as np

print("Loading Keras model...")
model = tf.keras.models.load_model('./roboflow_models/emotion_roboflow.keras')

print("Converting to TFLite (this may take a moment)...")

# Try simpler export without optimizations
try:
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    tflite_model = converter.convert()
    
    output_path = './roboflow_models/emotion_roboflow.tflite'
    with open(output_path, 'wb') as f:
        f.write(tflite_model)
    
    file_size_mb = os.path.getsize(output_path) / (1024 * 1024)
    print(f"✓ TFLite model saved: {output_path} ({file_size_mb:.2f} MB)")
    
except Exception as e:
    print(f"Standard conversion failed: {e}")
    print("Trying alternative export method...")
    
    # Alternative: Save as SavedModel first, then convert
    saved_model_path = './roboflow_models/saved_model'
    model.save(saved_model_path, save_format='tf')
    
    converter = tf.lite.TFLiteConverter.from_saved_model(saved_model_path)
    tflite_model = converter.convert()
    
    output_path = './roboflow_models/emotion_roboflow.tflite'
    with open(output_path, 'wb') as f:
        f.write(tflite_model)
    
    file_size_mb = os.path.getsize(output_path) / (1024 * 1024)
    print(f"✓ TFLite model saved: {output_path} ({file_size_mb:.2f} MB)")

# Save labels
labels = ['angry', 'disgust', 'fear', 'happy', 'sad', 'surprise', 'neutral']
labels_path = './roboflow_models/labels.txt'
with open(labels_path, 'w') as f:
    for label in labels:
        f.write(label + '\n')
print(f"✓ Labels saved: {labels_path}")

print("\n✓ Export complete!")
