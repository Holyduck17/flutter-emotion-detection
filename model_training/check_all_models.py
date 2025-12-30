"""Check all TFLite models."""
import tensorflow as tf
import glob

models = glob.glob(r"c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\model_training\runs_emotion\**\*.tflite", recursive=True)

for model_path in models:
    print(f"\n{'='*80}")
    print(f"Model: {model_path.split(chr(92))[-1]}")
    try:
        interpreter = tf.lite.Interpreter(model_path=model_path)
        interpreter.allocate_tensors()
        
        input_details = interpreter.get_input_details()
        output_details = interpreter.get_output_details()
        
        print(f"Input shape: {input_details[0]['shape']}")
        print(f"Output shape: {output_details[0]['shape']}")
    except Exception as e:
        print(f"Error: {e}")
