# How to Download Roboflow FaceEmotion Dataset

## Quick Option 1: Download from Roboflow Web UI (Easiest)

1. Go to: https://app.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k

2. Click **"Download Dataset"** button

3. Select format: **"COCO"** (object detection with JSON)

4. Extract downloaded zip to: `./roboflow_faceemotion/`

Expected structure:
```
roboflow_faceemotion/
├── train/
│   ├── images/ (156 images)
│   ├── annotations/
│   └── _annotations.coco.json
├── valid/
│   ├── images/ (127 images)
│   └── _annotations.coco.json
└── test/
    ├── images/ (123 images)
    └── _annotations.coco.json
```

## Quick Option 2: Use curl (If you have API key)

Get your API key from Roboflow, then:

```bash
# Download command (replace API_KEY)
curl -L "https://app.roboflow.com/api/dataset/faceemotion-h1tu0-62q6k/download?api_key=API_KEY&nocache=True" -o roboflow_faceemotion.zip

# Extract
unzip roboflow_faceemotion.zip -d roboflow_faceemotion
```

## Dataset Info

**FaceEmotion Roboflow Dataset:**
- Source: https://universe.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k
- Images: 406 total
  - Train: 156 images
  - Valid: 127 images
  - Test: 123 images
- Emotions: 7 classes
- Format: COCO (object detection with bounding boxes)
- Metrics: 
  - mAP@50: 98.1% ✓
  - Precision: 90.4%
  - Recall: 96.7%
- License: CC BY 4.0 (free to use!)

## After Download

Once you have the dataset, you can:

### Use for Classification Training
```bash
python model_training\train_roboflow_emotion.py \
  --data "./roboflow_faceemotion" \
  --output "./roboflow_models"
```

### Convert to Classification Format (Optional)
If you want pure classification (no bounding boxes):
```bash
python model_training\convert_roboflow_coco_to_classification.py \
  --input "./roboflow_faceemotion" \
  --output "./roboflow_classified"
```

## Advantages vs AffectNet

| Aspect | Roboflow | AffectNet |
|--------|----------|-----------|
| **Images** | 406 | 1M+ |
| **Download Time** | 5 minutes | 1-2 hours |
| **Setup Time** | Instant | 10 minutes |
| **Training Time** | 30 minutes - 1 hour | 2-4 hours |
| **Quality** | High (98.1% mAP) | Very high |
| **Diversity** | Good | Excellent |
| **For Quick Test** | Perfect | Overkill |

## Best Strategy

**Option A: Quick Test (Recommended for now)**
1. Download Roboflow (5 min)
2. Train on Roboflow (30 min - 1 hour)
3. Deploy to Flutter
4. Test and iterate fast
5. Later: Fine-tune with AffectNet if needed

**Option B: Maximum Accuracy**
1. Download AffectNet (takes time)
2. Train on AffectNet (2-4 hours)
3. Deploy to Flutter
4. Best long-term results

**Option C: Hybrid (Best of both)**
1. Train on Roboflow first (quick)
2. Fine-tune with AffectNet later (advanced)

## Start Now!

1. Click: https://app.roboflow.com/suc-ywfhr/faceemotion-h1tu0-62q6k
2. Click "Download Dataset"
3. Choose "COCO" format
4. Extract to `roboflow_faceemotion/`
5. Run training script

**Total time: ~30 min from download to deployed model!**
