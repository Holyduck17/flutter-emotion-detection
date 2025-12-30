from ultralytics import YOLO

# Load a pre-trained YOLOv8 model
model = YOLO('yolov8n.pt')  # You can choose other models like yolov8s.pt, yolov8m.pt, etc.

# Train the model on the FaceEmotion dataset
if __name__ == '__main__':
    results = model.train(
        data='c:/Users/yongl/Desktop/flutter_application_1/emotionaldetection/flutter_application_1/model_training/FaceEmotion_yolov8/data.yaml',
        epochs=50,
        imgsz=640,
        batch=8,
        name='yolov8n_face_emotion'
    )
