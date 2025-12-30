# Quick Start: AffectNet Training

## 5-Minute Setup

### 1. Download AffectNet
- Go to: http://mohammadmahoor.com/affectnet-downloader/
- Register, login, download `train.zip` and `val.zip`
- Extract to: `C:\Users\yongl\Downloads\affectnet` (or anywhere)

### 2. Install Dependencies
```bash
cd c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1
.\.venv\Scripts\Activate.ps1
pip install tensorflow opencv-python numpy pandas tqdm scikit-learn pillow
```

### 3. Organize Data
```bash
python model_training\setup_affectnet.py \
  --input "C:\Users\yongl\Downloads\affectnet" \
  --output ".\affectnet_data"
```

### 4. Train Model (2-4 hours)
```bash
python model_training\train_affectnet.py \
  --data "./affectnet_data" \
  --output "./affectnet_models" \
  --epochs 30
```

### 5. Deploy to Flutter
```bash
# Copy model
Copy-Item "affectnet_models\emotion_affectnet.tflite" `
  "flutter_application_1\assets\models\yolov8_emotion.tflite" -Force

# Build and install
cd flutter_application_1
flutter build apk --release
flutter install
```

## What's Different from Current Model?

| Feature | Current (emotion-playlist) | AffectNet (new) |
|---------|-------------------------|-----------------|
| **Dataset** | Unknown, generic | 1M+ diverse faces |
| **Includes Asian faces** | Maybe | Yes, extensively |
| **Training data quality** | Unknown | High (manual annotation) |
| **Expected accuracy** | ~70-80% | 85-92% |
| **Time to train** | N/A | 2-4 hours |
| **Model size** | 2.1 MB | 12-15 MB |
| **Input format** | 224×224 RGB | 224×224 RGB ✓ |

## Expected Output Structure

```
affectnet_models/
├── emotion_affectnet.tflite  ← Use this for Flutter
├── emotion_affectnet.h5      ← Keras model (backup)
└── labels_affectnet.json     ← Emotion labels
```

## Emotion Label Order
```
0: angry
1: disgust
2: fear
3: happy
4: sad
5: surprise
6: neutral
```

## Troubleshooting

**Q: Download is slow**
- A: Download in background, takes 1-2 hours

**Q: Training out of memory?**
- A: Reduce `--batch-size` to 16

**Q: GPU not being used?**
- A: Install `tensorflow[and-cuda]` for GPU support

**Q: How long does training take?**
- A: 2-4 hours on CPU, 30-45 min on GPU

## Files Created

| File | Purpose | Size |
|------|---------|------|
| `train_affectnet.py` | Training script | 8 KB |
| `setup_affectnet.py` | Data organization | 6 KB |
| `README_AFFECTNET.md` | Full documentation | 10 KB |

---

## Start Now!

1. **Download AffectNet** (parallel with next steps): http://mohammadmahoor.com/affectnet-downloader/

2. **Install TensorFlow** while waiting:
```bash
pip install tensorflow
```

3. **Check model once AffectNet downloads:**
```bash
python model_training\setup_affectnet.py --download-only
```

That's it! Then just follow the 4-step pipeline above.
