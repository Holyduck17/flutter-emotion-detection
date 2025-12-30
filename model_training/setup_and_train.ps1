# Stop on error
$ErrorActionPreference = "Stop"

Write-Host "=== Face Emotion Detection + YOLOv8 Pipeline ==="

# 1. Set up Python virtual environment
if (-not (Test-Path "venv")) {
    Write-Host "Creating Python virtual environment..."
    python -m venv venv
}

# Activate venv and install dependencies
Write-Host "Activating virtual environment and installing dependencies..."
.\venv\Scripts\Activate.ps1
pip install --upgrade pip setuptools wheel
pip install -r requirements.txt

# 2. Train the detection model
Write-Host "Starting model training on FaceEmotion dataset..."
# IMPORTANT: The path to data.yaml must be correct.
$datasetPath = "c:\Users\yongl\Downloads\FaceEmotion.v1i.yolov8\data.yaml"

if (-not (Test-Path $datasetPath)) {
    Write-Error "Dataset YAML not found at $datasetPath. Please ensure the dataset is in the correct location."
    exit 1
}

python train_emotion_det.py --data $datasetPath --epochs 50 --imgsz 640 --batch 8 --project runs_emotion_det --name det_$(Get-Date -Format "yyyyMMdd_HHmmss") --exist-ok

# 3. Export the model to TFLite
Write-Host "Exporting the best model to TFLite..."
# Find the latest run directory
$latestRun = Get-ChildItem -Path "runs_emotion_det" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($latestRun) {
    $modelPath = Join-Path $latestRun.FullName "weights\best.pt"
    if (Test-Path $modelPath) {
        Write-Host "Found best model at $modelPath"
        python export_tflite.py --weights $modelPath --imgsz 640
    } else {
        Write-Error "Could not locate best.pt in $($latestRun.FullName)"
    }
} else {
    Write-Error "Could not find any training runs in 'runs_emotion_det' directory."
}

Write-Host "=== Pipeline Finished ==="