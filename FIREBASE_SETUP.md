# Firebase Setup Guide for Heartfelt App

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name: `heartfelt-emotion-detection` (or similar)
4. Enable Google Analytics (optional but recommended)
5. Click "Create project"

## Step 2: Enable Authentication

1. In Firebase Console, go to **Authentication** section
2. Click **"Get started"**
3. Enable **Email/Password** sign-in method
4. Save changes

## Step 3: Create Firestore Database

1. In Firebase Console, go to **Firestore Database** section
2. Click **"Create database"**
3. Choose **"Start in production mode"** (then configure security rules)
4. Select region closest to you
5. Click **"Create"**

### Set Firestore Security Rules:

In Firestore Database → Rules tab, replace default rules with:

```firestore
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
      
      // User subcollections
      match /{document=**} {
        allow read, write: if request.auth.uid == userId;
      }
    }
    
    // Allow therapist to access patient data
    match /users/{userId}/patient_records/{patientId} {
      allow read, write: if request.auth.uid == userId;
    }
  }
}
```

Click "Publish" to save.

## Step 4: Get Firebase Credentials for Android

### For Android:

1. In Firebase Console, go to **Project Settings** (gear icon)
2. Click **"Your apps"** tab
3. Click Android icon to add Android app
4. Fill in:
   - Package name: `com.example.flutter_application_1` (or your actual package name)
   - App nickname: `Heartfelt Android`
5. Download `google-services.json`
6. Place it in: `android/app/google-services.json`

### For iOS:

1. Add iOS app in Firebase Console
2. Bundle ID: Check in Xcode or `ios/Runner.xcodeproj`
3. Download `GoogleService-Info.plist`
4. Open `ios/Runner.xcworkspace` in Xcode
5. Drag & drop `GoogleService-Info.plist` into Xcode
6. Make sure it's added to Runner target

## Step 5: Update firebase_options.dart

1. In Firebase Console → Project Settings → Apps
2. Copy credentials for Android app:
   - API Key (look for "Android API key")
   - App ID
   - Messaging Sender ID
   - Project ID

3. Open `lib/firebase_options.dart`
4. Replace placeholders with your actual credentials:

```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIzaSyD1234567890abcdefghij_YOUR_KEY',
  appId: '1:123456789:android:abc123def456ghi789',
  messagingSenderId: '123456789012',
  projectId: 'heartfelt-emotion-detection',
  databaseURL: 'https://heartfelt-emotion-detection.firebaseio.com',
  storageBucket: 'heartfelt-emotion-detection.appspot.com',
);
```

## Step 6: Install Dependencies

```bash
cd c:\Users\yongl\Desktop\flutter_application_1\emotionaldetection\flutter_application_1
flutter pub get
```

## Step 7: Connect Services to Pages

### Example: Update login_page.dart

```dart
import 'services/firebase_auth_service.dart';

// In your login handler:
final authService = FirebaseAuthService();
try {
  UserCredential user = await authService.login(
    email: emailController.text,
    password: passwordController.text,
  );
  // Navigate to home page
  Navigator.of(context).pushReplacementNamed('/home');
} catch (e) {
  // Show error
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e.toString())),
  );
}
```

### Example: Add Emotion Record

```dart
import 'services/firestore_service.dart';

final firestoreService = FirestoreService();
await firestoreService.addEmotionRecord(
  userId: user.uid,
  emotion: 'happy',
  confidence: 0.95,
  timestamp: DateTime.now().toString(),
);
```

## Firestore Collections Structure

```
users/
├── {userId}/
│   ├── uid: string
│   ├── email: string
│   ├── fullName: string
│   ├── role: string (patient/therapist)
│   ├── createdAt: timestamp
│   ├── updatedAt: timestamp
│   ├── emotion_records/
│   │   └── {recordId}/
│   │       ├── emotion: string
│   │       ├── confidence: number
│   │       ├── timestamp: timestamp
│   │       └── dateTime: string
│   ├── session_notes/
│   │   └── {noteId}/
│   │       ├── title: string
│   │       ├── content: string
│   │       ├── mood: string
│   │       ├── createdAt: timestamp
│   │       └── updatedAt: timestamp
│   ├── patient_records/ (for therapists)
│   │   └── {patientId}/
│   │       ├── patientId: string
│   │       ├── patientName: string
│   │       ├── notes: string
│   │       ├── addedAt: timestamp
│   │       └── updatedAt: timestamp
│   └── suggestions/
│       └── {suggestionId}/
│           ├── title: string
│           ├── description: string
│           ├── category: string
│           ├── createdAt: timestamp
│           └── completed: boolean
```

## Testing

1. Build and run the app:
```bash
flutter run
```

2. Create an account in the app
3. Check Firebase Console → Firestore Database to see user data
4. Check Firebase Console → Authentication to see registered users

## Troubleshooting

### Firebase connection error?
- Verify `firebase_options.dart` has correct credentials
- Check `android/app/google-services.json` exists
- Run `flutter clean` then `flutter pub get`

### Firestore permission error?
- Check security rules are published
- Verify `request.auth.uid == userId` rule is correct

### App won't build?
- Run `flutter clean`
- Delete `pubspec.lock`
- Run `flutter pub get`
- Run `flutter run`

## Important Notes

⚠️ **DO NOT share your Firebase credentials or google-services.json file in version control!**

Add to `.gitignore`:
```
lib/firebase_options.dart
android/app/google-services.json
ios/Runner/GoogleService-Info.plist
```

## Next Steps

1. Complete Firebase setup with credentials
2. Update login/signup pages to use `FirebaseAuthService`
3. Update emotion detection page to use `FirestoreService.addEmotionRecord()`
4. Create user profile page using `FirebaseAuthService.getUserProfile()`
5. Create records display page using `FirestoreService.getEmotionRecords()`
