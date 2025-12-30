"""
Simple test script to verify the emotion detection API server is working
"""
import requests
import base64
import cv2
import numpy as np

def test_server():
    print("🧪 Testing Emotion Detection API Server")
    print("=" * 50)
    
    # Test 1: Health check
    print("\n1️⃣ Testing health endpoint...")
    try:
        response = requests.get('http://localhost:5000/health')
        if response.status_code == 200:
            print("   ✅ Server is running!")
            print(f"   Response: {response.json()}")
        else:
            print(f"   ❌ Health check failed: {response.status_code}")
            return
    except Exception as e:
        print(f"   ❌ Cannot connect to server: {e}")
        print("\n💡 Make sure to start the server first:")
        print("   python api_server.py")
        return
    
    # Test 2: Generate a test image
    print("\n2️⃣ Creating test image...")
    # Create a simple test image (300x300 white image with a circle for "face")
    test_image = np.ones((300, 300, 3), dtype=np.uint8) * 255
    cv2.circle(test_image, (150, 150), 50, (0, 0, 0), -1)  # Black circle
    cv2.circle(test_image, (130, 130), 10, (255, 255, 255), -1)  # Left eye
    cv2.circle(test_image, (170, 130), 10, (255, 255, 255), -1)  # Right eye
    cv2.ellipse(test_image, (150, 170), (30, 15), 0, 0, 180, (255, 255, 255), 2)  # Smile
    
    # Encode to JPEG
    _, buffer = cv2.imencode('.jpg', test_image)
    image_base64 = base64.b64encode(buffer).decode('utf-8')
    print("   ✅ Test image created")
    
    # Test 3: Send to API
    print("\n3️⃣ Sending to emotion detection API...")
    try:
        response = requests.post(
            'http://localhost:5000/analyze_emotion',
            json={'image_base64': image_base64},
            timeout=30
        )
        
        print(f"   Status Code: {response.status_code}")
        
        if response.status_code == 200:
            result = response.json()
            print("   ✅ Emotion Detection Success!")
            print(f"   📊 Result: {result}")
            
            if result.get('success'):
                print(f"\n   🎭 Detected Emotion: {result['emotion']}")
                print(f"   📈 Confidence: {result['confidence']:.2%}")
                print(f"   📋 All Emotions: {result.get('all_emotions', {})}")
            else:
                print(f"   ⚠️  Detection failed: {result.get('error')}")
        else:
            print(f"   ❌ Request failed: {response.text}")
            
    except Exception as e:
        print(f"   ❌ Error: {e}")
    
    print("\n" + "=" * 50)
    print("🎉 Test Complete!")
    print("\n💡 Next Steps:")
    print("   1. If tests passed, your server is ready!")
    print("   2. Update Flutter app's IP address if using real device")
    print("   3. For real device: Change 10.0.2.2 to your PC's IP address")
    print("\n📱 To find your PC's IP:")
    print("   Run: ipconfig")
    print("   Look for 'IPv4 Address' in your WiFi adapter")

if __name__ == '__main__':
    test_server()
