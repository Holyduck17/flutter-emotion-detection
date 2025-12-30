"""
Train EfficientNetB0 emotion classifier on Roboflow dataset.
Better accuracy than MobileNetV2 with similar mobile size.
"""
import os
import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers, models
from tensorflow.keras.applications import EfficientNetB0
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.callbacks import EarlyStopping, ReduceLROnPlateau, ModelCheckpoint
import cv2
from pathlib import Path

EMOTION_LABELS = ["angry", "disgust", "fear", "happy", "sad", "surprise", "neutral"]
IMG_SIZE = 224

print("=" * 60)
print("Training EfficientNetB0 for Emotion Detection")
print("=" * 60)

# Check if Roboflow dataset exists
roboflow_path = Path("model_training/FaceEmotion_yolov8")
if not roboflow_path.exists():
    print(f"ERROR: Roboflow dataset not found at {roboflow_path}")
    print("Please ensure FaceEmotion_yolov8 directory exists")
    exit(1)

# Load Roboflow images into memory
print("\nLoading Roboflow FaceEmotion dataset...")
X_train, y_train = [], []
X_val, y_val = [], []
X_test, y_test = [], []

# Map Roboflow class names to emotion labels
label_map = {
    'happy': 'happy',
    'mad': 'angry',
    'sad': 'sad',
}

for split in ['train', 'val', 'test']:
    split_path = roboflow_path / split
    if not split_path.exists():
        print(f"  Skipping {split} (not found)")
        continue
    
    X, y = [], []
    for emotion_dir in split_path.iterdir():
        if not emotion_dir.is_dir():
            continue
        
        emotion_name = emotion_dir.name.lower()
        
        # Map Roboflow labels to standard labels
        if emotion_name in label_map:
            label = label_map[emotion_name]
        else:
            label = 'neutral'  # Unlabeled images → neutral
        
        label_idx = EMOTION_LABELS.index(label)
        
        # Load images from this emotion folder
        for img_path in emotion_dir.glob('*.jpg'):
            try:
                img = cv2.imread(str(img_path))
                if img is None:
                    continue
                img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
                img = cv2.resize(img, (IMG_SIZE, IMG_SIZE))
                img = img.astype('float32') / 255.0
                
                X.append(img)
                y.append(label_idx)
            except Exception as e:
                print(f"    Error loading {img_path}: {e}")
    
    if X:
        if split == 'train':
            X_train, y_train = X, y
        elif split == 'val':
            X_val, y_val = X, y
        else:
            X_test, y_test = X, y
    
    print(f"  {split:5s}: {len(X):3d} images")

X_train = np.array(X_train, dtype='float32')
y_train = np.array(y_train)
X_val = np.array(X_val, dtype='float32')
y_val = np.array(y_val)
X_test = np.array(X_test, dtype='float32')
y_test = np.array(y_test)

print(f"\nDataset shapes:")
print(f"  Train: {X_train.shape}, {y_train.shape}")
print(f"  Val:   {X_val.shape}, {y_val.shape}")
print(f"  Test:  {X_test.shape}, {y_test.shape}")

# Build EfficientNetB0 model
print("\nBuilding EfficientNetB0 model...")
base_model = EfficientNetB0(
    input_shape=(IMG_SIZE, IMG_SIZE, 3),
    include_top=False,
    weights='imagenet'
)

# Freeze base model
base_model.trainable = False

inputs = layers.Input(shape=(IMG_SIZE, IMG_SIZE, 3))
x = base_model(inputs, training=False)
x = layers.GlobalAveragePooling2D()(x)
x = layers.Dense(256, activation='relu')(x)
x = layers.Dropout(0.3)(x)
x = layers.Dense(128, activation='relu')(x)
x = layers.Dropout(0.2)(x)
outputs = layers.Dense(len(EMOTION_LABELS), activation='softmax')(x)

model = models.Model(inputs, outputs)

model.compile(
    optimizer=Adam(learning_rate=1e-3),
    loss='sparse_categorical_crossentropy',
    metrics=['accuracy']
)

print(model.summary())

# Train phase 1: frozen base
print("\n" + "=" * 60)
print("PHASE 1: Training with frozen EfficientNet base")
print("=" * 60)

# Split train data for validation
np.random.seed(42)
indices = np.random.permutation(len(X_train))
split_idx = int(len(X_train) * 0.8)
train_indices = indices[:split_idx]
val_indices = indices[split_idx:]

X_tr, y_tr = X_train[train_indices], y_train[train_indices]
X_val_split, y_val_split = X_train[val_indices], y_train[val_indices]

history1 = model.fit(
    X_tr, y_tr,
    batch_size=16,
    epochs=15,
    validation_data=(X_val_split, y_val_split),
    callbacks=[
        EarlyStopping(monitor='val_loss', patience=5, restore_best_weights=True),
        ReduceLROnPlateau(monitor='val_loss', factor=0.5, patience=3, min_lr=1e-6),
    ],
    verbose=1
)

# Train phase 2: fine-tune last layers
print("\n" + "=" * 60)
print("PHASE 2: Fine-tuning last 30 layers of EfficientNet")
print("=" * 60)

base_model.trainable = True
for layer in base_model.layers[:-30]:
    layer.trainable = False

model.compile(
    optimizer=Adam(learning_rate=1e-5),
    loss='sparse_categorical_crossentropy',
    metrics=['accuracy']
)

history2 = model.fit(
    X_tr, y_tr,
    batch_size=8,
    epochs=10,
    validation_data=(X_val_split, y_val_split),
    callbacks=[
        EarlyStopping(monitor='val_loss', patience=5, restore_best_weights=True),
        ReduceLROnPlateau(monitor='val_loss', factor=0.5, patience=3, min_lr=1e-7),
        ModelCheckpoint('model_training/best_efficientnet_emotion.h5', save_best_only=True),
    ],
    verbose=1
)

# Evaluate
print("\n" + "=" * 60)
print("EVALUATION")
print("=" * 60)

test_loss, test_acc = model.evaluate(X_test, y_test, verbose=0)
print(f"Test Accuracy: {test_acc*100:.1f}%")
print(f"Test Loss: {test_loss:.4f}")

# Per-emotion accuracy
print("\nPer-emotion accuracy:")
predictions = np.argmax(model.predict(X_test), axis=1)
for i, emotion in enumerate(EMOTION_LABELS):
    mask = y_test == i
    if mask.sum() > 0:
        acc = (predictions[mask] == y_test[mask]).mean()
        count = mask.sum()
        print(f"  {emotion:10s}: {acc*100:5.1f}% ({count:2d} samples)")

# Save model
print("\nSaving models...")
model.save('model_training/emotion_efficientnet.h5')
print("✓ Saved emotion_efficientnet.h5")

# Convert to TFLite
print("\nConverting to TFLite...")
converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations = [tf.lite.Optimize.DEFAULT]
converter.target_spec.supported_ops = [
    tf.lite.OpsSet.TFLITE_BUILTINS,
    tf.lite.OpsSet.SELECT_TF_OPS
]

tflite_model = converter.convert()
with open('model_training/emotion_efficientnet.tflite', 'wb') as f:
    f.write(tflite_model)
print("✓ Saved emotion_efficientnet.tflite")

# Save labels
with open('assets/models/emotion_labels_efficientnet.txt', 'w') as f:
    for label in EMOTION_LABELS:
        f.write(label + '\n')
print("✓ Saved emotion labels")

# Copy to assets
import shutil
shutil.copy('model_training/emotion_efficientnet.tflite', 'assets/models/emotion_efficientnet.tflite')
print("✓ Copied to assets/models/")

print("\n" + "=" * 60)
print("TRAINING COMPLETE!")
print("=" * 60)
print(f"Model: emotion_efficientnet.tflite ({os.path.getsize('assets/models/emotion_efficientnet.tflite')/1024/1024:.1f} MB)")
print(f"Accuracy: {test_acc*100:.1f}%")
print(f"Labels: {EMOTION_LABELS}")
