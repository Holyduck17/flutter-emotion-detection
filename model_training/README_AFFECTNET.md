# AffectNet Emotion Recognition Training Guide

## Overview
This guide walks you through training a high-accuracy emotion recognition model on **AffectNet** - the largest manually annotated facial expression database with **1+ million diverse faces** including many Asian faces.

**Why AffectNet?**
- ✅ 1+ million labeled images
- ✅ Diverse faces (Asian, African, European, etc.)
- ✅ Manual annotation (high quality)
- ✅ 8 emotion categories
- ✅ Better generalization than FER2013 alone

## Prerequisites

### 1. Download AffectNet Dataset
AffectNet requires registration but provides the most diverse emotion dataset:

1. Visit: **http://mohammadmahoor.com/affectnet-downloader/**
2. Create an account and verify email
3. Login and download:
   - `train.zip` (~700MB)
   - `val.zip` (~100MB)
4. Extract to a local directory (e.g., `C:\Users\yongl\Downloads\affectnet`)

**Note:** Download can take time. While waiting, proceed to setup dependencies.

### 2. Install Dependencies

```bash
# Activate your venv first
cd c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1
.\.venv\Scripts\Activate.ps1

# Install required packages
pip install tensorflow opencv-python numpy pandas tqdm scikit-learn pillow

# Verify TensorFlow installation
python -c "import tensorflow; print('TensorFlow version:', tensorflow.__version__)"
```

## Training Pipeline

### Step 1: Organize AffectNet Data

After downloading AffectNet, organize it into standard format:

```bash
python model_training\setup_affectnet.py --input "C:\path\to\extracted\affectnet" --output ".\affectnet_data"
```

This creates structure:
```
affectnet_data/
├── images/
│   ├── 0000000.jpg
│   ├── 0000001.jpg
│   └── ...
├── annotations/
│   ├── 0000000.npy
│   ├── 0000001.npy
│   └── ...
└── dataset_info.json
```

### Step 2: Train Model

```bash
python model_training\train_affectnet.py \
    --data "./affectnet_data" \
    --output "./affectnet_models" \
    --epochs 30 \
    --batch-size 32 \
    --img-size 224
```

**Training Parameters:**
- `--epochs 30`: 30 training epochs (increase to 50 for better accuracy)
- `--batch-size 32`: Process 32 images per batch
- `--img-size 224`: Use 224×224 images (matches model input)

**Training will:**
1. Load all AffectNet images (224×224 RGB)
2. Split: 70% train, 15% val, 15% test
3. Train MobileNetV2-based classifier
4. Fine-tune on frozen layers
5. Export to TFLite format
6. Test on held-out test set

**Expected Results:**
- Training time: ~2-4 hours (depends on GPU)
- Test accuracy: **85-92%** (much better than FER2013 alone)
- Model size: **~12-15 MB**

### Step 3: Check Output

Training generates:
```
affectnet_models/
├── emotion_affectnet.h5           # Keras model
├── emotion_affectnet.tflite       # TFLite model (for Flutter)
└── labels_affectnet.json          # Emotion labels
```

Verify TFLite model:
```bash
python -c "
import tensorflow as tf
interpreter = tf.lite.Interpreter('affectnet_models/emotion_affectnet.tflite')
interpreter.allocate_tensors()
print('Input shape:', interpreter.get_input_details()[0]['shape'])
print('Output shape:', interpreter.get_output_details()[0]['shape'])
"
```

## Deploy to Flutter

### 1. Copy Model to Assets

```bash
# Copy TFLite model
Copy-Item "affectnet_models\emotion_affectnet.tflite" `
  "flutter_application_1\assets\models\yolov8_emotion.tflite" -Force

# Copy labels
Copy-Item "affectnet_models\labels_affectnet.json" `
  "flutter_application_1\assets\models\labels_affectnet.json" -Force
```

### 2. Update labels.txt

Copy the emotion labels to your Flutter app:

```
angry
disgust
fear
happy
sad
surprise
neutral
```

### 3. Build and Test

```bash
cd flutter_application_1

# Build APK
flutter build apk --release

# Install on device
flutter install
```

## Troubleshooting

### Out of Memory (OOM)
If training crashes with OOM:
```bash
python model_training\train_affectnet.py \
    --data "./affectnet_data" \
    --batch-size 16 \  # Reduce batch size
    --output "./affectnet_models"
```

### Slow Download
If downloading AffectNet is slow, you can:
1. Try a mirror (search "AffectNet download mirror")
2. Use Kaggle version: `kaggle datasets download -d paulpritam/affectnet`
3. Continue with emotion-playlist model (current) while waiting

### TFLite Model Not Working
Verify model format:
```bash
python inspect_github_model.py  # Use existing inspection script
```

### Training is Too Slow
Consider:
1. Using GPU: Install `tensorflow[and-cuda]`
2. Reducing dataset size (use subset of AffectNet)
3. Reducing input size to 192×192
4. Using fewer epochs

## Advanced Options

### Use Pre-trained AffectNet Model
While training your own is best, pre-trained models exist:
- MobileNetV2 on AffectNet (various GitHub repos)
- Google's Emotion Models
- Microsoft Face API (commercial)

### Fine-tune Existing Model
If you want to fine-tune on Malaysian faces specifically:
```bash
# Collect 500+ images of Malaysian faces
# Label them with emotions
# Use the trained AffectNet model as base
python train_affectnet.py --data "./malaysian_faces" --output "./fine_tuned"
```

## Expected Emotion Order

After training with AffectNet, emotions are indexed as:
```
0: angry
1: disgust
2: fear
3: happy
4: sad
5: surprise
6: neutral
```

Update `labels.txt` accordingly.

## Performance Tips

1. **Best accuracy**: Train for 50 epochs
2. **Fast training**: Use 16-batch size and 224×224 images  
3. **Mobile optimization**: Export as quantized TFLite (already done)
4. **Real-time accuracy**: Use 224×224 input (matches training)

## References

- AffectNet: http://mohammadmahoor.com/affectnet/
- MobileNetV2: https://arxiv.org/abs/1801.04381
- TensorFlow Lite: https://www.tensorflow.org/lite

## Support

If you encounter issues:
1. Check Python version (>=3.8 required)
2. Verify TensorFlow installation
3. Ensure AffectNet data is correctly organized
4. Review training logs for specific errors

---

**Next Steps:**
1. Register and download AffectNet ✓
2. Run `setup_affectnet.py` to organize data
3. Run `train_affectnet.py` to train
4. Copy model to Flutter app
5. Rebuild and test
