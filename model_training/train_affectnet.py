"""
Train emotion classification model on AffectNet dataset.
AffectNet is the largest manually annotated facial expression database with diverse faces including Asian.

Setup:
1. Download AffectNet from: http://mohammadmahoor.com/affectnet-downloader/
   - Register at the website
   - Download the training and validation sets
   - Extract to a local directory

2. Install dependencies:
   pip install tensorflow opencv-python numpy pandas tqdm scikit-learn pillow

3. Run this script:
   python train_affectnet.py --data /path/to/affectnet/data --output ./affectnet_models
"""

import os
import sys
import argparse
import numpy as np
import cv2
from pathlib import Path
from tqdm import tqdm
import json

import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers, models
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from sklearn.model_selection import train_test_split

# AffectNet emotion labels (0-7)
AFFECTNET_LABELS = [
    "neutral",
    "happy", 
    "sad",
    "surprise",
    "fear",
    "disgust",
    "anger",
    "contempt"
]

# Map to 7-class FER2013 format (drop contempt)
FER2013_LABELS = [
    "neutral",
    "happy",
    "sad", 
    "surprise",
    "fear",
    "disgust",
    "angry"
]

def load_affectnet_images(data_dir, img_size=224):
    """
    Load AffectNet images and labels.
    Expected structure:
    affectnet_data/
        images/
            0000001.jpg
            0000002.jpg
            ...
        annotations/
            0000001.npy (contains emotion label)
    """
    print(f"Loading AffectNet images from {data_dir}...")
    
    images_dir = os.path.join(data_dir, "images")
    annotations_dir = os.path.join(data_dir, "annotations")
    
    if not os.path.exists(images_dir):
        print(f"ERROR: Images directory not found at {images_dir}")
        print("Expected AffectNet structure:")
        print("  affectnet_data/images/ (contains .jpg files)")
        print("  affectnet_data/annotations/ (contains .npy files with emotion labels)")
        return None, None
    
    images = []
    labels = []
    failed = 0
    
    image_files = sorted([f for f in os.listdir(images_dir) if f.endswith(('.jpg', '.png'))])
    
    print(f"Found {len(image_files)} images")
    
    for filename in tqdm(image_files, desc="Loading images"):
        try:
            # Load image
            img_path = os.path.join(images_dir, filename)
            img = cv2.imread(img_path)
            
            if img is None:
                failed += 1
                continue
            
            # Convert BGR to RGB
            img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
            
            # Resize to target size
            img = cv2.resize(img, (img_size, img_size))
            
            # Normalize
            img = img.astype(np.float32) / 255.0
            
            images.append(img)
            
            # Load annotation
            base_name = os.path.splitext(filename)[0]
            ann_path = os.path.join(annotations_dir, f"{base_name}.npy")
            
            if os.path.exists(ann_path):
                emotion_label = np.load(ann_path).item()
            else:
                # Try alternate annotation format
                emotion_label = 0  # Default to neutral
            
            # Skip contempt class (index 7), map to FER2013 classes
            if emotion_label == 7:
                # Contempt -> ignore or map to anger
                emotion_label = 6
            elif emotion_label > 7:
                emotion_label = emotion_label % 7
            
            labels.append(emotion_label)
            
        except Exception as e:
            failed += 1
            print(f"  Warning: Failed to load {filename}: {e}")
    
    print(f"Loaded {len(images)} images successfully, {failed} failed")
    
    if len(images) == 0:
        print("ERROR: No images loaded!")
        return None, None
    
    return np.array(images), np.array(labels)

def create_model(img_size=224, num_classes=7):
    """
    Create MobileNetV2-based emotion classification model.
    Optimized for mobile deployment.
    """
    print("Creating MobileNetV2-based emotion classifier...")
    
    # Load pre-trained MobileNetV2
    base_model = keras.applications.MobileNetV2(
        input_shape=(img_size, img_size, 3),
        include_top=False,
        weights='imagenet'
    )
    
    # Freeze base model layers
    base_model.trainable = False
    
    # Add custom classification head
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

def train_model(model, X_train, y_train, X_val, y_val, epochs=20, batch_size=32):
    """Train the emotion classification model."""
    
    # Compile model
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
    
    # Callbacks
    callbacks = [
        keras.callbacks.EarlyStopping(
            monitor='val_loss',
            patience=5,
            restore_best_weights=True
        ),
        keras.callbacks.ReduceLROnPlateau(
            monitor='val_loss',
            factor=0.5,
            patience=3,
            min_lr=1e-7
        ),
        keras.callbacks.ModelCheckpoint(
            'best_affectnet_model.h5',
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

def export_to_tflite(model, output_path='emotion_affectnet.tflite', img_size=224):
    """Convert Keras model to TFLite format."""
    
    print(f"Converting model to TFLite...")
    
    # Convert to TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    converter.target_spec.supported_ops = [
        tf.lite.OpsSet.TFLITE_BUILTINS,
        tf.lite.OpsSet.SELECT_TF_OPS
    ]
    
    tflite_model = converter.convert()
    
    # Save TFLite model
    with open(output_path, 'wb') as f:
        f.write(tflite_model)
    
    print(f"✓ TFLite model saved to {output_path}")
    print(f"  Size: {os.path.getsize(output_path) / 1024 / 1024:.2f} MB")
    
    return output_path

def test_tflite_model(tflite_path, test_images, test_labels, labels_list):
    """Test TFLite model on test set."""
    
    print("Testing TFLite model...")
    
    # Load TFLite model
    interpreter = tf.lite.Interpreter(model_path=tflite_path)
    interpreter.allocate_tensors()
    
    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    
    print(f"Input shape: {input_details[0]['shape']}")
    print(f"Output shape: {output_details[0]['shape']}")
    
    correct = 0
    
    for img, label in tqdm(zip(test_images, test_labels), total=len(test_images), desc="Testing"):
        # Prepare input
        if input_details[0]['dtype'] == np.uint8:
            img_input = (img * 255).astype(np.uint8)
        else:
            img_input = img.astype(np.float32)
        
        img_input = np.expand_dims(img_input, axis=0)
        
        # Run inference
        interpreter.set_tensor(input_details[0]['index'], img_input)
        interpreter.invoke()
        output = interpreter.get_tensor(output_details[0]['index'])
        
        pred_label = np.argmax(output[0])
        
        if pred_label == label:
            correct += 1
    
    accuracy = correct / len(test_images) * 100
    print(f"\n✓ Test Accuracy: {accuracy:.2f}%")
    
    return accuracy

def main():
    parser = argparse.ArgumentParser(description="Train emotion classifier on AffectNet")
    parser.add_argument("--data", type=str, required=True, 
                       help="Path to AffectNet data directory")
    parser.add_argument("--output", type=str, default="./affectnet_models",
                       help="Output directory for models")
    parser.add_argument("--epochs", type=int, default=20,
                       help="Number of training epochs")
    parser.add_argument("--batch-size", type=int, default=32,
                       help="Batch size for training")
    parser.add_argument("--img-size", type=int, default=224,
                       help="Image size (height=width)")
    
    args = parser.parse_args()
    
    # Create output directory
    os.makedirs(args.output, exist_ok=True)
    
    # Load AffectNet data
    X, y = load_affectnet_images(args.data, img_size=args.img_size)
    
    if X is None:
        print("Failed to load AffectNet data")
        return
    
    print(f"Dataset shape: {X.shape}, Labels shape: {y.shape}")
    print(f"Class distribution: {np.bincount(y)}")
    
    # Split data
    X_train, X_temp, y_train, y_temp = train_test_split(
        X, y, test_size=0.3, random_state=42, stratify=y
    )
    X_val, X_test, y_val, y_test = train_test_split(
        X_temp, y_temp, test_size=0.5, random_state=42, stratify=y_temp
    )
    
    print(f"Train: {X_train.shape}, Val: {X_val.shape}, Test: {X_test.shape}")
    
    # Create and train model
    model, base_model = create_model(img_size=args.img_size, num_classes=7)
    print(model.summary())
    
    history = train_model(
        model, X_train, y_train, X_val, y_val,
        epochs=args.epochs,
        batch_size=args.batch_size
    )
    
    # Unfreeze base model for fine-tuning
    print("\nFine-tuning base model...")
    base_model.trainable = True
    for layer in base_model.layers[:-30]:
        layer.trainable = False
    
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=1e-5),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy']
    )
    
    history = train_model(
        model, X_train, y_train, X_val, y_val,
        epochs=10,
        batch_size=args.batch_size
    )
    
    # Evaluate on test set
    print("\nEvaluating on test set...")
    test_loss, test_acc = model.evaluate(X_test, y_test)
    print(f"Test Accuracy: {test_acc * 100:.2f}%")
    
    # Save Keras model
    keras_model_path = os.path.join(args.output, "emotion_affectnet.h5")
    model.save(keras_model_path)
    print(f"✓ Keras model saved to {keras_model_path}")
    
    # Export to TFLite
    tflite_path = os.path.join(args.output, "emotion_affectnet.tflite")
    export_to_tflite(model, tflite_path, img_size=args.img_size)
    
    # Test TFLite model
    test_tflite_model(tflite_path, X_test, y_test, FER2013_LABELS)
    
    # Save labels
    labels_path = os.path.join(args.output, "labels_affectnet.json")
    with open(labels_path, 'w') as f:
        json.dump(FER2013_LABELS, f)
    print(f"✓ Labels saved to {labels_path}")
    
    print("\n" + "="*50)
    print("Training complete!")
    print(f"Output directory: {args.output}")
    print("Files:")
    print(f"  - {keras_model_path}")
    print(f"  - {tflite_path}")
    print(f"  - {labels_path}")
    print("="*50)

if __name__ == "__main__":
    main()
