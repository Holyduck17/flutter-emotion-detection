#!/usr/bin/env python3
"""
Train YOLOv8 classification model for 7 emotions.
Output will be a proper 7-class classifier.
"""

import os
from pathlib import Path
from ultralytics import YOLO
import yaml

def create_data_yaml():
    """Create data.yaml for YOLOv8 training"""
    data = {
        'path': str(Path.cwd() / 'emotion_dataset_synthetic'),
        'train': 'train',
        'val': 'val',
        'test': 'test',
        'nc': 7,  # Number of classes
        'names': ['angry', 'disgust', 'fear', 'happy', 'sad', 'surprise', 'neutral']
    }
    
    yaml_path = Path('emotion_data.yaml')
    with open(yaml_path, 'w') as f:
        yaml.dump(data, f, default_flow_style=False)
    
    print(f"✅ Created {yaml_path}")
    return yaml_path

def main():
    print("🚀 Training YOLOv8 7-class Emotion Classifier\n")
    
    # Load YOLOv8 nano classification model
    print("📦 Loading YOLOv8n-cls model...")
    model = YOLO('yolov8n-cls.pt')
    
    # Use absolute path to dataset
    dataset_path = Path.cwd() / 'emotion_dataset_synthetic'
    print(f"📂 Dataset path: {dataset_path}")
    if not dataset_path.exists():
        print(f"❌ Dataset not found at {dataset_path}")
        return
    
    # Train the model - YOLOv8 classification expects dataset directory, not yaml
    print("\n🎯 Starting training...")
    results = model.train(
        data=str(dataset_path),
        epochs=30,
        imgsz=64,
        batch=16,
        device='cpu',  # Use CPU since CUDA not available
        patience=10,  # Early stopping patience
        project='runs_emotion_7class',
        name='trained_7class_v1',
        exist_ok=False,
        verbose=True,
        augment=True,
        lr0=0.01,
        lrf=0.001,
        momentum=0.937,
        weight_decay=0.0005,
        warmup_epochs=3,
    )
    
    print("\n✨ Training complete!")
    print(f"📊 Best weights: runs_emotion_7class/trained_7class_v1/weights/best.pt")
    
    return results

if __name__ == "__main__":
    main()
