"""Train YOLOv8 classification model.
Usage:
  python train_emotion_cls.py --data cifar10 --epochs 10 --imgsz 32
"""
from __future__ import annotations
import argparse
from ultralytics import YOLO

def parse_args():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", required=True, help="Dataset name (e.g., 'cifar10') or path to dataset directory.")
    ap.add_argument("--epochs", type=int, default=10)
    ap.add_argument("--imgsz", type=int, default=32)
    ap.add_argument("--batch", type=int, default=128)
    ap.add_argument("--model", default="yolov8n-cls.pt", help="Base classification model")
    ap.add_argument("--patience", type=int, default=10, help="Patience for early stopping.")
    ap.add_argument("--project", type=str, default="runs_cifar10", help="Project name for saving runs.")
    ap.add_argument("--name", type=str, default="cls_run", help="Experiment name for saving runs.")
    ap.add_argument("--exist-ok", action="store_true", help="overwrite existing experiment folder")
    return ap.parse_args()

def main():
    args = parse_args()

    print(f"Starting training on '{args.data}'...")

    model = YOLO(args.model)
    
    # When `data` is a string like 'cifar10', YOLO handles download and setup.
    # When `data` is a path, YOLO expects train/val subdirectories.
    results = model.train(
        data=args.data,
        epochs=args.epochs,
        imgsz=args.imgsz,
        batch=args.batch,
        patience=args.patience,
        project=args.project,
        name=args.name,
        exist_ok=args.exist_ok
    )
    print("Training complete. Best weights at:")
    # The results object is a list of result objects, the final one has the save dir.
    # Accessing the attribute directly might be better if the API is stable.
    print(model.trainer.save_dir)

if __name__ == "__main__":
    main()
