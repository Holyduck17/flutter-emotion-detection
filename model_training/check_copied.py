"""Check the copied model."""
import tensorflow as tf

model_path = r"c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\emotional_detection_app\assets\models\yolov8_emotion.tflite"

interp = tf.lite.Interpreter(model_path=model_path)
interp.allocate_tensors()

inp = interp.get_input_details()
out = interp.get_output_details()

print(f"Input shape: {inp[0]['shape']}")
print(f"Output shape: {out[0]['shape']}")

# The issue: output shape is [1, 2] but we need 3 for 3 emotions
# This is likely because the model is wrong or wasn't trained on all 3 classes properly
