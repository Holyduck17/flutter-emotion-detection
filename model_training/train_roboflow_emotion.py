"""
Train emotion classifier on Roboflow FaceEmotion dataset.

Dataset: FaceEmotion from Roboflow (406 images, 7 emotions)
Format: COCO (object detection with bounding boxes)
Link: https://universe.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k

Usage:
  python train_roboflow_emotion.py --data ./roboflow_faceemotion --output ./roboflow_models
"""

import os
import sys
import argparse
import json
import numpy as np
import cv2
from pathlib import Path
from tqdm import tqdm

import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers, models
from tensorflow.keras.preprocessing.image import ImageDataGenerator

# Emotion labels (from Roboflow dataset)
ROBOFLOW_LABELS = [
    "emotion",      # Default/unknown
    "happy",
    "sad",
    "angry",
    "neutral",
    "disgust",
    "fear",
    "surprise"
]

EMOTION_LABELS_7 = [
    "angry",
    "disgust",
    "fear",
    "happy",
    "sad",
    "surprise",
    "neutral"
]

def load_coco_dataset(data_dir, img_size=224):
    """
    Load Roboflow COCO format dataset.
    Extract bounding box crops and classify by emotion.
    """
    print(f"Loading Roboflow FaceEmotion dataset from {data_dir}...")
    
    images = []
    labels = []
    
    # Process train, valid, test splits
    for split in ['train', 'valid', 'test']:
        split_dir = os.path.join(data_dir, split)
        if not os.path.exists(split_dir):
            print(f"  Skipping {split} (not found)")
            continue
        
        images_dir = os.path.join(split_dir, 'images')
        ann_file = os.path.join(split_dir, '_annotations.coco.json')
        
        if not os.path.exists(ann_file):
            print(f"  Warning: No annotations found for {split}")
            continue
        
        print(f"\nProcessing {split} split...")
        
        # Load COCO annotations
        with open(ann_file, 'r') as f:
            coco_data = json.load(f)
        
        # Create emotion ID mapping
        emotion_map = {cat['id']: cat['name'].lower() for cat in coco_data.get('categories', [])}
        print(f"  Emotions: {emotion_map}")
        
        # Create image ID mapping
        img_map = {img['id']: img['file_name'] for img in coco_data.get('images', [])}
        
        # Process annotations
        for annotation in tqdm(coco_data.get('annotations', []), desc=f"Loading {split}"):
            try:
                img_id = annotation['image_id']
                cat_id = annotation['category_id']
                bbox = annotation.get('bbox', [0, 0, 224, 224])
                
                # Get image
                img_filename = img_map.get(img_id)
                if not img_filename:
                    continue
                
                img_path = os.path.join(images_dir, img_filename)
                if not os.path.exists(img_path):
                    continue
                
                img = cv2.imread(img_path)
                if img is None:
                    continue
                
                # Extract bounding box region
                x, y, w, h = [int(v) for v in bbox]
                face_region = img[max(0, y):min(img.shape[0], y+h), 
                                   max(0, x):min(img.shape[1], x+w)]
                
                if face_region.size == 0:
                    # Use full image if bbox invalid
                    face_region = img
                
                # Resize to target size
                face_region = cv2.resize(face_region, (img_size, img_size))
                
                # Convert BGR to RGB
                face_region = cv2.cvtColor(face_region, cv2.COLOR_BGR2RGB)
                
                # Normalize
                face_region = face_region.astype(np.float32) / 255.0
                
                images.append(face_region)
                
                # Get emotion label
                emotion = emotion_map.get(cat_id, 'neutral').lower()
                
                # Map to standard 7-class format
                try:
                    label_idx = EMOTION_LABELS_7.index(emotion)
                except ValueError:
                    # Try to map alternative names
                    if emotion in ['angry', 'anger', 'angry']:
                        label_idx = 0
                    elif emotion in ['disgust']:
                        label_idx = 1
                    elif emotion in ['fear']:
                        label_idx = 2
                    elif emotion in ['happy', 'happiness']:
                        label_idx = 3
                    elif emotion in ['sad', 'sadness']:
                        label_idx = 4
                    elif emotion in ['surprise', 'surprised']:
                        label_idx = 5
                    elif emotion in ['neutral']:
                        label_idx = 6
                    else:
                        label_idx = 6  # Default to neutral
                
                labels.append(label_idx)
                
            except Exception as e:
                print(f"  Warning: Failed to process annotation: {e}")
                continue
    
    print(f"\n✓ Loaded {len(images)} images")
    if len(images) > 0:
        print(f"  Shape: {np.array(images).shape}")
        print(f"  Labels: {np.bincount(labels)}")
    
    return np.array(images) if images else None, np.array(labels) if labels else None

def create_model(img_size=224, num_classes=7):
    """Create emotion classification model."""
    
    print("Creating MobileNetV2-based classifier...")
    
    # Load pre-trained MobileNetV2
    base_model = keras.applications.MobileNetV2(
        input_shape=(img_size, img_size, 3),
        include_top=False,
        weights='imagenet'
    )
    
    base_model.trainable = False
    
    # Add classification head
    model = models.Sequential([
        base_model,
        layers.GlobalAveragePooling2D(),
        layers.Dense(256, activation='relu'),
        layers.Dropout(0.5),
        layers.Dense(128, activation='relu'),
        layers.Dropout(0.3),
        layers.Dense(num_classes, activation='softmax')
    ])
    
    return model, base_model

def train_model(model, X_train, y_train, X_val, y_val, epochs=30, batch_size=16):
    """Train the model."""
    
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=1e-3),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy']
    )
    
    # Data augmentation
    train_datagen = ImageDataGenerator(
        rotation_range=20,
        width_shift_range=0.2,
        height_shift_range=0.2,
        horizontal_flip=True,
        zoom_range=0.2,
        shear_range=0.15,
        fill_mode='nearest'
    )
    
    callbacks = [
        keras.callbacks.EarlyStopping(
            monitor='val_loss',
            patience=5,
            restore_best_weights=True
        ),
        keras.callbacks.ReduceLROnPlateau(
            monitor='val_loss',
            factor=0.5,
            patience=3
        ),
        keras.callbacks.ModelCheckpoint(
            'best_roboflow_model.h5',
            monitor='val_accuracy',
            save_best_only=True
        )
    ]
    
    print("Training model...")
    history = model.fit(
        train_datagen.flow(X_train, y_train, batch_size=batch_size),
        validation_data=(X_val, y_val),
        epochs=epochs,
        callbacks=callbacks,
        verbose=1
    )
    
    return history

def export_to_tflite(model, output_path='emotion_roboflow.tflite'):
    """Export to TFLite."""
    
    print(f"Converting to TFLite...")
    
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    
    tflite_model = converter.convert()
    
    with open(output_path, 'wb') as f:
        f.write(tflite_model)
    
    size_mb = os.path.getsize(output_path) / 1024 / 1024
    print(f"✓ TFLite model saved: {output_path} ({size_mb:.2f} MB)")
    
    return output_path

def main():
    parser = argparse.ArgumentParser(description="Train on Roboflow FaceEmotion dataset")
    parser.add_argument("--data", type=str, required=True, help="Path to Roboflow dataset")
    parser.add_argument("--output", type=str, default="./roboflow_models", help="Output directory")
    parser.add_argument("--epochs", type=int, default=20, help="Training epochs")
    parser.add_argument("--batch-size", type=int, default=16, help="Batch size")
    
    args = parser.parse_args()
    
    os.makedirs(args.output, exist_ok=True)
    
    # Load dataset
    X, y = load_coco_dataset(args.data)
    
    if X is None or len(X) == 0:
        print("ERROR: No data loaded!")
        return
    
    # Split data
    from sklearn.model_selection import train_test_split
    
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    X_train, X_val, y_train, y_val = train_test_split(
        X_train, y_train, test_size=0.2, random_state=42, stratify=y_train
    )
    
    print(f"Train: {X_train.shape}, Val: {X_val.shape}, Test: {X_test.shape}")
    
    # Create and train model
    model, base_model = create_model()
    history = train_model(model, X_train, y_train, X_val, y_val, 
                         epochs=args.epochs, batch_size=args.batch_size)
    
    # Fine-tune
    print("\nFine-tuning...")
    base_model.trainable = True
    for layer in base_model.layers[:-30]:
        layer.trainable = False
    
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=1e-5),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy']
    )
    
    history = train_model(model, X_train, y_train, X_val, y_val, 
                         epochs=10, batch_size=args.batch_size)
    
    # Evaluate
    test_loss, test_acc = model.evaluate(X_test, y_test)
    print(f"\n✓ Test Accuracy: {test_acc * 100:.2f}%")
    
    # Save models
    keras_path = os.path.join(args.output, "emotion_roboflow.h5")
    model.save(keras_path)
    print(f"✓ Keras model: {keras_path}")
    
    tflite_path = os.path.join(args.output, "emotion_roboflow.tflite")
    export_to_tflite(model, tflite_path)
    
    # Save labels
    labels_path = os.path.join(args.output, "labels.json")
    with open(labels_path, 'w') as f:
        json.dump(EMOTION_LABELS_7, f)
    
    print(f"\n" + "="*50)
    print("Training complete!")
    print(f"  Model: {tflite_path}")
    print(f"  Labels: {labels_path}")
    print("="*50)

if __name__ == "__main__":
    main()
