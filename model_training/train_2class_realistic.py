#!/usr/bin/env python3
"""
Train a REAL emotion classifier on the actual data we have (happy + sad).
Use data augmentation to increase the dataset.
"""

from ultralytics import YOLO
from pathlib import Path
import shutil

def create_real_training_dataset():
    """Prepare dataset from real images only"""
    print("🎨 Creating realistic training dataset from real images...\n")
    
    base_dir = Path(".")
    source_dir = base_dir / "emotion_dataset"  # Has happy and sad with real images
    output_dir = base_dir / "emotion_dataset_realistic"
    
    output_dir.mkdir(exist_ok=True)
    
    # Copy the real happy and sad images (which have augmentation)
    for split in ["train", "val", "test"]:
        for emotion in ["happy", "sad"]:
            src = source_dir / split / emotion
            dst = output_dir / split / emotion
            
            if src.exists():
                dst.mkdir(parents=True, exist_ok=True)
                for img in src.glob("*.jpg"):
                    shutil.copy(img, dst / img.name)
                
                count = len(list(dst.glob("*.jpg")))
                print(f"  {split}/{emotion}: {count} images")
    
    print(f"\n✅ Realistic dataset ready at {output_dir}")
    return output_dir

def train_realistic_model():
    print("🚀 Training 2-class emotion model (happy vs sad)\n")
    
    # Create dataset
    dataset_path = create_real_training_dataset()
    
    # Load pretrained model
    print("\n📦 Loading YOLOv8n-cls model...")
    model = YOLO('yolov8n-cls.pt')
    
    # Train
    print("🎯 Training...\n")
    results = model.train(
        data=str(dataset_path),
        epochs=50,
        imgsz=64,
        batch=16,
        device='cpu',
        patience=10,
        project='runs_emotion_realistic',
        name='trained_2class_v1',
    )
    
    print("\n✨ Training complete!")
    print(f"Best model: runs_emotion_realistic/trained_2class_v1/weights/best.pt")
    
    return results

def export_to_tflite():
    """Export trained model to TFLite"""
    print("\n🔄 Exporting to TFLite...")
    
    model_path = Path("runs_emotion_realistic/trained_2class_v1/weights/best.pt")
    if not model_path.exists():
        print(f"❌ Model not found at {model_path}")
        return
    
    model = YOLO(str(model_path))
    export_path = model.export(
        format='tflite',
        imgsz=64,
        half=False,
        int8=False,
        simplify=True,
    )
    
    print(f"✨ Exported: {export_path}")
    
    # Copy to app assets
    asset_path = Path("../emotional_detection_app/assets/models/yolov8_emotion_2class.tflite")
    if asset_path.parent.exists():
        shutil.copy(export_path, asset_path)
        print(f"✅ Copied to {asset_path}")

if __name__ == "__main__":
    train_realistic_model()
    export_to_tflite()
