# Emotion Model Pipeline (YOLOv8 Classification)

## Overview
You will train a YOLOv8 classification model (e.g. `yolov8n-cls`) on your emotion dataset. Export to TFLite and place the resulting `emotion.tflite` plus a `labels.txt` in `assets/models/` for Flutter inference via `EmotionClassifier`.

## Steps
1. Prepare your emotion dataset in a folder structure suitable for YOLOv8 classification.
2. Train model:
```bash
python train_emotion_cls.py --data dataset --epochs 60 --imgsz 64 --batch 128
```
3. Export to TFLite (FP32):
```bash
python export_tflite.py --weights runs_emotion/cls/weights/best.pt --imgsz 64
```
   For int8 (smaller, faster):
```bash
python export_tflite.py --weights runs_emotion/cls/weights/best.pt --imgsz 64 --int8
```
4. Copy exported file (e.g. `best_float32.tflite` or `best_int8.tflite`) to `assets/models/emotion.tflite`.
5. Create `assets/models/labels.txt` with one label per line in the same order used during training (e.g. angry, fear, happy, sad, surprise, neutral).
6. Run `flutter pub get` and use `EmotionClassifier.load()` in your camera pipeline.

## Notes

- For better accuracy: try `yolov8s-cls.pt` or raise `imgsz` to 96.
- INT8 quantization may slightly reduce accuracy but improves mobile performance.



## Integrating in Flutter
In a face detection frame callback:
1. Crop face region to RGBA bytes.
2. Call `classifier.classifyImageBytes(bytes, width, height)`.
3. Overlay `result.label` and confidence.

## Troubleshooting
- If interpreter fails to load: ensure asset path matches `pubspec.yaml` and run `flutter clean && flutter pub get`.
- If output scores all near equal: verify labels order and that correct model file (classification, not detection) is used.

## Future Improvements
- Add face alignment before classification.
- Add smoothing over last N predictions to stabilize UI.
- Consider using a more recent emotion dataset (RAF-DB, AffectNet) for better robustness.
