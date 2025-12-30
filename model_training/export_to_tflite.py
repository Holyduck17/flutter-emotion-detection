#!/usr/bin/env python3
"""
Export the trained 7-class emotion model to TFLite format.
"""

from pathlib import Path
from ultralytics import YOLO
import onnx

def main():
    print("🚀 Exporting 7-class emotion model to TFLite\n")
    
    # Load the trained model
    model_path = Path("runs_emotion_7class/trained_7class_v1/weights/best.pt")
    
    if not model_path.exists():
        print(f"❌ Model not found at {model_path}")
        return
    
    print(f"📦 Loading model from {model_path}...")
    model = YOLO(str(model_path))
    
    # Export to TFLite
    print("\n🔄 Exporting to TFLite format...")
    export_path = model.export(
        format='tflite',
        imgsz=64,
        half=False,
        int8=False,
        dynamic=False,
        simplify=True,
        verbose=True,
    )
    
    print(f"\n✨ Export complete!")
    print(f"📁 Exported model: {export_path}")
    
    # Copy to app assets
    asset_path = Path("../emotional_detection_app/assets/models/yolov8_emotion.tflite")
    if asset_path.parent.exists():
        import shutil
        print(f"\n📋 Copying to app assets...")
        shutil.copy(export_path, asset_path)
        print(f"✅ Copied to {asset_path}")
    else:
        print(f"⚠️  App assets directory not found at {asset_path.parent}")
    
    return export_path

if __name__ == "__main__":
    main()
