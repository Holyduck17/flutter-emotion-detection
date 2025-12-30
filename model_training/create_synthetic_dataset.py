#!/usr/bin/env python3
"""
Create synthetic emotion dataset using OpenCV augmentation only.
"""

import os
from pathlib import Path
import cv2
import numpy as np
import random

EMOTIONS = ["angry", "disgust", "fear", "happy", "sad", "surprise", "neutral"]

def augment_image_cv2(img, seed=None):
    """Create augmented version of image using OpenCV only"""
    if seed is not None:
        np.random.seed(seed)
    
    # Random transformations
    h, w = img.shape[:2]
    
    # 1. Random rotation
    angle = np.random.randint(-15, 15)
    M = cv2.getRotationMatrix2D((w//2, h//2), angle, 1.0)
    img = cv2.warpAffine(img, M, (w, h))
    
    # 2. Random brightness
    brightness = np.random.uniform(0.7, 1.3)
    img = cv2.convertScaleAbs(img, alpha=brightness, beta=0)
    
    # 3. Random blur
    if np.random.random() > 0.5:
        kernel_size = np.random.choice([3, 5])
        img = cv2.GaussianBlur(img, (kernel_size, kernel_size), 0)
    
    # 4. Random flip
    if np.random.random() > 0.5:
        img = cv2.flip(img, 1)
    
    return np.clip(img, 0, 255).astype(np.uint8)

def create_synthetic_dataset():
    """Create synthetic emotion dataset with augmentation"""
    base_dir = Path(".")
    source_dir = base_dir / "emotion_dataset"
    output_dir = base_dir / "emotion_dataset_synthetic"
    
    output_dir.mkdir(exist_ok=True)
    
    print("🎨 Creating augmented emotion dataset...\n")
    
    for split in ["train", "val", "test"]:
        split_dir = source_dir / split
        if not split_dir.exists():
            continue
        
        print(f"Processing {split} split:")
        
        for emotion in EMOTIONS:
            emotion_dir = split_dir / emotion
            output_emotion_dir = output_dir / split / emotion
            output_emotion_dir.mkdir(parents=True, exist_ok=True)
            
            if emotion_dir.exists():
                images = list(emotion_dir.glob("*.jpg"))
                
                if images:
                    # For train split, create more augmentations
                    augment_count = 8 if split == "train" else 3
                    
                    for idx, img_path in enumerate(images):
                        img = cv2.imread(str(img_path))
                        if img is None:
                            continue
                        
                        # Save original
                        cv2.imwrite(str(output_emotion_dir / f"{img_path.stem}_orig.jpg"), img)
                        
                        # Save augmented versions
                        for aug_idx in range(1, augment_count):
                            aug_img = augment_image_cv2(img.copy(), seed=idx*augment_count+aug_idx)
                            out_name = f"{img_path.stem}_aug{aug_idx}.jpg"
                            cv2.imwrite(str(output_emotion_dir / out_name), aug_img)
                    
                    saved_count = len(list(output_emotion_dir.glob("*.jpg")))
                    print(f"  ✅ {emotion}: {len(images)} → {saved_count} images")
                else:
                    # Create synthetic data for missing emotions
                    target_count = 40 if split == "train" else 10
                    
                    for i in range(target_count):
                        # Create synthetic face-like image (64x64, 3 channels)
                        img = np.random.randint(50, 200, (64, 64, 3), dtype=np.uint8)
                        
                        # Add eyes (circles)
                        cv2.circle(img, (20, 22), 4, (80, 80, 80), -1)
                        cv2.circle(img, (44, 22), 4, (80, 80, 80), -1)
                        
                        # Add mouth area (rectangle)
                        mouth_y = 40 + (5 if "happy" in emotion or "surprise" in emotion else 0)
                        cv2.rectangle(img, (18, mouth_y), (46, mouth_y+8), (100, 100, 100), 2)
                        
                        # Add some noise for realism
                        noise = np.random.normal(0, 5, img.shape)
                        img = np.clip(img.astype(float) + noise, 0, 255).astype(np.uint8)
                        
                        cv2.imwrite(str(output_emotion_dir / f"synthetic_{i:03d}.jpg"), img)
                    
                    print(f"  ✅ {emotion}: 0 → {target_count} synthetic images")
    
    print(f"\n✨ Synthetic dataset created in {output_dir}")
    
    # Print summary
    print("\n📋 Dataset summary:")
    for split in ["train", "val", "test"]:
        split_dir = output_dir / split
        if split_dir.exists():
            total = 0
            for e in EMOTIONS:
                emotion_dir = split_dir / e
                if emotion_dir.exists():
                    count = len(list(emotion_dir.glob("*.jpg")))
                    total += count
            print(f"\n  {split.upper()} split: {total} total images")
            for emotion in EMOTIONS:
                emotion_dir = split_dir / emotion
                if emotion_dir.exists():
                    count = len(list(emotion_dir.glob("*.jpg")))
                    if count > 0:
                        print(f"    {emotion:10s}: {count:3d} images")

if __name__ == "__main__":
    create_synthetic_dataset()
