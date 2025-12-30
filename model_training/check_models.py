"""Check the yolov8n-cls models."""
import tensorflow as tf

models = [
    r"c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\model_training\yolov8n-cls_saved_model\yolov8n-cls_float32.tflite",
    r"c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1\emotional_detection_app\assets\models\yolov8_emotion.tflite"
]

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
        
        # Test with dummy input
        import numpy as np
        inp_shape = input_details[0]['shape']
        dummy = np.random.rand(*inp_shape).astype(np.float32)
        interpreter.set_tensor(input_details[0]['index'], dummy)
        interpreter.invoke()
        
        output = interpreter.get_tensor(output_details[0]['index'])
        print(f"Output actual shape after inference: {output.shape}")
        print(f"Sample output values: {output.flat[:10]}")
        
    except Exception as e:
        print(f"Error: {e}")
        import traceback
        traceback.print_exc()
