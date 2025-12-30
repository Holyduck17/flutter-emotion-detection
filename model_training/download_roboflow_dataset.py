"""
Download FaceEmotion dataset from Roboflow.
This dataset has 406 emotion-labeled images with object detection annotations.

Setup:
1. Install roboflow: pip install roboflow
2. Run: python download_roboflow_dataset.py
3. Or specify custom API key: python download_roboflow_dataset.py --api-key YOUR_KEY
"""

import os
import sys
import argparse
import json

def download_roboflow_dataset(api_key=None, output_dir="./roboflow_faceemotion"):
    """
    Download FaceEmotion dataset from Roboflow.
    
    Dataset: https://universe.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k
    - 406 images
    - 7 emotion classes
    - Object detection format (with bounding boxes)
    - mAP@50: 98.1%
    """
    
    try:
        from roboflow import Roboflow
    except ImportError:
        print("Roboflow not installed!")
        print("Install with: pip install roboflow")
        return False
    
    print("""
    ╔════════════════════════════════════════════════════════════════╗
    ║     Downloading FaceEmotion Dataset from Roboflow              ║
    ╚════════════════════════════════════════════════════════════════╝
    
    Dataset Details:
    - Name: FaceEmotion (suc-ywfhr)
    - Images: 406
    - Emotions: 7 classes (happy, sad, angry, neutral, etc.)
    - Format: Object Detection (COCO JSON + images)
    - License: CC BY 4.0 (free)
    - URL: https://universe.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k
    
    """)
    
    try:
        # Initialize Roboflow
        # Note: API key is optional for public datasets
        if api_key:
            rf = Roboflow(api_key=api_key)
        else:
            # Public datasets don't require API key
            print("Downloading public dataset (no API key needed)...")
            rf = Roboflow()
        
        # Get the project
        print("Accessing FaceEmotion project...")
        project = rf.workspace("suc-ywfhr").project("faceemotion-h1tu0-62q6k")
        
        # Download dataset
        print(f"Downloading to: {output_dir}")
        dataset = project.download("coco", location=output_dir)
        
        print(f"\n✓ Download complete!")
        print(f"  Location: {output_dir}")
        print(f"  Format: COCO (object detection)")
        
        # List downloaded files
        if os.path.exists(output_dir):
            print(f"\n  Files:")
            for root, dirs, files in os.walk(output_dir):
                level = root.replace(output_dir, '').count(os.sep)
                indent = ' ' * 2 * (level + 1)
                print(f"{indent}{os.path.basename(root)}/")
                subindent = ' ' * 2 * (level + 2)
                for file in files[:5]:  # Show first 5 files
                    print(f"{subindent}{file}")
                if len(files) > 5:
                    print(f"{subindent}... and {len(files) - 5} more")
        
        return True
        
    except Exception as e:
        print(f"✗ Download failed: {e}")
        print("\nAlternative options:")
        print("1. Download manually from:")
        print("   https://app.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k")
        print("2. Use wget/curl if you have API key")
        print("3. Create Roboflow account for authenticated access")
        return False

def create_conversion_script(roboflow_dir):
    """
    Create script to convert Roboflow COCO format to classification format.
    """
    
    script_content = '''"""
Convert Roboflow COCO format to classification dataset format.
Roboflow provides object detection format, we convert to classification.
"""

import os
import json
import cv2
import numpy as np
from pathlib import Path
from tqdm import tqdm

def convert_coco_to_classification(coco_json, images_dir, output_dir):
    """Convert COCO detection format to classification format."""
    
    with open(coco_json, 'r') as f:
        coco_data = json.load(f)
    
    # Create output structure
    os.makedirs(output_dir, exist_ok=True)
    
    # Extract emotion labels from COCO categories
    emotion_map = {}
    for cat in coco_data['categories']:
        emotion_map[cat['id']] = cat['name']
    
    print(f"Emotions found: {emotion_map}")
    
    # Create emotion directories
    for emotion in emotion_map.values():
        os.makedirs(os.path.join(output_dir, emotion), exist_ok=True)
    
    # Process images
    img_map = {img['id']: img for img in coco_data['images']}
    
    for annotation in tqdm(coco_data['annotations'], desc="Processing"):
        img_id = annotation['image_id']
        emotion_id = annotation['category_id']
        emotion = emotion_map[emotion_id]
        
        img_info = img_map[img_id]
        img_path = os.path.join(images_dir, img_info['file_name'])
        
        # Read and save image
        if os.path.exists(img_path):
            img = cv2.imread(img_path)
            if img is not None:
                output_path = os.path.join(output_dir, emotion, img_info['file_name'])
                cv2.imwrite(output_path, img)

if __name__ == "__main__":
    coco_json = "path/to/instances_default.json"  # Update path
    images_dir = "path/to/images"  # Update path
    output_dir = "./roboflow_classified"
    
    convert_coco_to_classification(coco_json, images_dir, output_dir)
    print(f"Conversion complete! Output in {output_dir}")
'''
    
    script_path = os.path.join(roboflow_dir, "convert_coco_to_classification.py")
    with open(script_path, 'w') as f:
        f.write(script_content)
    
    return script_path

def main():
    parser = argparse.ArgumentParser(description="Download FaceEmotion dataset from Roboflow")
    parser.add_argument("--api-key", type=str, default=None,
                       help="Roboflow API key (optional for public datasets)")
    parser.add_argument("--output", type=str, default="./roboflow_faceemotion",
                       help="Output directory for dataset")
    
    args = parser.parse_args()
    
    # Install roboflow if needed
    try:
        import roboflow
    except ImportError:
        print("Installing roboflow...")
        os.system("pip install roboflow")
    
    # Download dataset
    success = download_roboflow_dataset(api_key=args.api_key, output_dir=args.output)
    
    if success:
        print("\n" + "="*60)
        print("Dataset downloaded successfully!")
        print("="*60)
        print("\nNext steps:")
        print("1. The dataset is in COCO object detection format")
        print("2. For classification, use it as-is in training")
        print("3. Or convert to classification format (optional)")
        print("\nDataset structure:")
        print("  roboflow_faceemotion/")
        print("  ├── coco.yaml")
        print("  ├── train/")
        print("  │   ├── images/")
        print("  │   └── annotations.json")
        print("  ├── valid/")
        print("  │   ├── images/")
        print("  │   └── annotations.json")
        print("  └── test/")
        print("      ├── images/")
        print("      └── annotations.json")
        print("="*60)

if __name__ == "__main__":
    main()
