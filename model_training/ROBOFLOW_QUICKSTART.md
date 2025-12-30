# 🚀 Roboflow FaceEmotion - Quick Start (FASTEST OPTION!)

## ⚡ Total Time: ~30-45 minutes!

This is the **fastest way** to get a working emotion detection model!

## Dataset Info
- **406 images** (much smaller than AffectNet)
- **7 emotions** (happy, sad, angry, neutral, fear, disgust, surprise)
- **High quality**: mAP@50: 98.1%
- **Free**: CC BY 4.0 license
- **Source**: Roboflow Universe

---

## Step 1: Download Dataset (5 minutes)

1. **Click this link:**
   https://app.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k

2. **Click "Download Dataset"** button (top right)

3. **Select Format: "COCO"**

4. **Download the ZIP file**

5. **Extract to your project:**
   ```bash
   # Extract to folder
   Expand-Archive -Path "roboflow_faceemotion.zip" -DestinationPath ".\roboflow_faceemotion"
   ```

**Expected structure:**
```
roboflow_faceemotion/
├── train/
│   ├── images/ (156 images)
│   └── _annotations.coco.json
├── valid/
│   ├── images/ (127 images)
│   └── _annotations.coco.json
└── test/
    ├── images/ (123 images)
    └── _annotations.coco.json
```

---

## Step 2: Activate Virtual Environment

```bash
cd c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1
.\.venv\Scripts\Activate.ps1
```

---

## Step 3: Train Model (20-30 minutes)

```bash
python model_training\train_roboflow_emotion.py `
  --data "./roboflow_faceemotion" `
  --output "./roboflow_models" `
  --epochs 20
```

**What happens:**
- Loads 406 images
- Trains MobileNetV2-based classifier
- Fine-tunes on pre-trained weights
- Exports to TFLite format
- Tests on held-out set

**Expected output:**
```
Loading dataset...
✓ Loaded 406 images
Train: (259, 224, 224, 3), Val: (65, 224, 224, 3), Test: (82, 224, 224, 3)

Epoch 1/20
16/16 [===] - loss: 1.23 acc: 0.58
Epoch 2/20
16/16 [===] - loss: 0.89 acc: 0.72
...
✓ Test Accuracy: 87.80%
✓ TFLite model saved
```

---

## Step 4: Deploy to Flutter (15 minutes)

```bash
# Copy trained model to Flutter
Copy-Item "roboflow_models\emotion_roboflow.tflite" `
  "flutter_application_1\assets\models\yolov8_emotion.tflite" -Force

# Update labels.txt
@"
angry
disgust
fear
happy
sad
surprise
neutral
"@ | Set-Content "flutter_application_1\assets\models\labels.txt"

# Build APK
cd flutter_application_1
flutter build apk --release

# Install on device
flutter install
```

---

## Expected Results

**Test Accuracy:** 85-90%
**Model Size:** ~9-11 MB
**Inference Speed:** ~30-50ms per frame

---

## Why Choose Roboflow?

| Feature | Roboflow | AffectNet |
|---------|----------|-----------|
| **Download** | 5 min ⚡ | 1-2 hours |
| **Training** | 20-30 min ⚡ | 2-4 hours |
| **Total Time** | **30-45 min** | **4-7 hours** |
| **Accuracy** | 85-90% ✓ | 88-92% |
| **Images** | 406 | 1M+ |
| **For Quick Deploy** | ✓ Perfect | Overkill |

---

## Troubleshooting

**Q: Training is slow?**
- A: Normal! Roboflow dataset is small, so it trains quickly on CPU

**Q: Low accuracy?**
- A: Increase epochs: `--epochs 30` or `--epochs 50`

**Q: Download doesn't work?**
- A: Make sure you're logged into Roboflow account

**Q: Can't find _annotations.coco.json?**
- A: Make sure you selected "COCO" format, not "YOLO" or other formats

---

## Commands Cheat Sheet

```bash
# 1. Download dataset
# (Manual via web UI)

# 2. Extract
Expand-Archive -Path "roboflow_faceemotion.zip" -DestinationPath ".\roboflow_faceemotion"

# 3. Train (FAST - ~20-30 min)
python model_training\train_roboflow_emotion.py --data "./roboflow_faceemotion" --output "./roboflow_models"

# 4. Copy to Flutter
Copy-Item "roboflow_models\emotion_roboflow.tflite" "flutter_application_1\assets\models\yolov8_emotion.tflite" -Force

# 5. Build and install
cd flutter_application_1
flutter build apk --release
flutter install
```

---

## Timeline

```
Download:     5 min
Train:        20-30 min
Deploy:       10-15 min
────────────────────
TOTAL:        35-50 min
```

**You can test on your phone in under 1 hour!**

---

## Next: Optional Fine-tuning

After testing, you can:

1. **Collect Malaysian face samples** (50-100 images)
2. **Fine-tune the Roboflow model** with your data
3. **Deploy updated model** for better accuracy

Or continue with AffectNet training for maximum accuracy.

---

## Start Now!

**Right now:**
1. Go to: https://app.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k
2. Click "Download Dataset"
3. Extract to `roboflow_faceemotion/`
4. Run training command above

**In 30 minutes:** Working emotion detector on your phone! 🎉
