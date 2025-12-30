import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_auth_service.dart';
import 'firestore_service.dart';

/// Example file showing how to use Firebase Auth and Firestore services
/// Copy and adapt these patterns to your pages

class FirebaseExamples {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = FirestoreService();

  /// EXAMPLE 1: User Sign Up
  Future<void> exampleSignUp() async {
    try {
      UserCredential userCredential = await _authService.signUp(
        email: 'user@example.com',
        password: 'SecurePassword123',
        fullName: 'John Doe',
        role: 'patient', // 'patient' or 'therapist'
      );

      print('User signed up: ${userCredential.user?.uid}');
      // Navigate to home page after signup
    } catch (e) {
      print('Signup error: $e');
      // Show error to user
    }
  }

  /// EXAMPLE 2: User Login
  Future<void> exampleLogin() async {
    try {
      UserCredential userCredential = await _authService.login(
        email: 'user@example.com',
        password: 'SecurePassword123',
      );

      print('User logged in: ${userCredential.user?.uid}');
      // Navigate to home page after login
    } catch (e) {
      print('Login error: $e');
      // Show error to user
    }
  }

  /// EXAMPLE 3: Get User Profile
  Future<void> exampleGetUserProfile() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      Map<String, dynamic>? userProfile =
          await _authService.getUserProfile(currentUser.uid);

      if (userProfile != null) {
        String fullName = userProfile['fullName'];
        String role = userProfile['role'];
        print('User: $fullName ($role)');
      }
    }
  }

  /// EXAMPLE 4: Update User Profile
  Future<void> exampleUpdateUserProfile() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      await _authService.updateUserProfile(
        uid: currentUser.uid,
        data: {
          'fullName': 'Jane Doe',
          'phoneNumber': '555-1234',
          'profileImageUrl':
              'https://example.com/image.jpg', // If using cloud storage
        },
      );

      print('Profile updated');
    }
  }

  /// EXAMPLE 5: Add Emotion Detection Record
  /// Call this after detecting emotion from camera
  Future<void> exampleAddEmotionRecord() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      await _firestoreService.addEmotionRecord(
        userId: currentUser.uid,
        emotion: 'happy',
        confidence: 0.95,
        timestamp: DateTime.now().toString(),
      );

      print('Emotion record added');
    }
  }

  /// EXAMPLE 6: Get User's Emotion Records
  Future<void> exampleGetEmotionRecords() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      List<Map<String, dynamic>> records =
          await _firestoreService.getEmotionRecords(
        userId: currentUser.uid,
        limit: 50,
      );

      for (var record in records) {
        print(
            '${record['emotion']} - Confidence: ${record['confidence']} at ${record['dateTime']}');
      }
    }
  }

  /// EXAMPLE 7: Stream Emotion Records (Real-time Updates)
  /// Use in a StreamBuilder for real-time UI updates
  void exampleStreamEmotionRecords() {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      _firestoreService.emotionRecordsStream(currentUser.uid).listen((records) {
        print('Received ${records.length} emotion records');
        // Update UI with records
      });
    }
  }

  /// EXAMPLE 8: Add Session Note
  /// Call this to save therapy session notes
  Future<void> exampleAddSessionNote() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      await _firestoreService.addSessionNote(
        userId: currentUser.uid,
        title: 'Session - December 25',
        content: 'Discussed anxiety management techniques...',
        mood: 'calm',
      );

      print('Session note added');
    }
  }

  /// EXAMPLE 9: Therapist Adding Patient Record
  Future<void> exampleAddPatientRecord() async {
    User? currentTherapist = _authService.currentUser;
    if (currentTherapist != null) {
      await _firestoreService.addPatientRecord(
        therapistId: currentTherapist.uid,
        patientId: 'patient_uid_123', // Get this from patient lookup
        patientName: 'John Doe',
        notes: 'Initial assessment complete. Diagnosed with anxiety.',
      );

      print('Patient record added');
    }
  }

  /// EXAMPLE 10: Get Patient Records (for Therapist)
  Future<void> exampleGetPatientRecords() async {
    User? currentTherapist = _authService.currentUser;
    if (currentTherapist != null) {
      List<Map<String, dynamic>> patients =
          await _firestoreService.getPatientRecords(currentTherapist.uid);

      for (var patient in patients) {
        print('Patient: ${patient['patientName']}');
        print('Notes: ${patient['notes']}');
      }
    }
  }

  /// EXAMPLE 11: Add Wellness Suggestion
  /// System generates suggestions based on emotion patterns
  Future<void> exampleAddSuggestion() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      await _firestoreService.addSuggestion(
        userId: currentUser.uid,
        title: 'Try Deep Breathing',
        description:
            'You seem stressed. Try the 4-7-8 breathing technique for 5 minutes.',
        category: 'wellness',
      );

      print('Suggestion added');
    }
  }

  /// EXAMPLE 12: Get Active Suggestions
  Future<void> exampleGetSuggestions() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      List<Map<String, dynamic>> suggestions =
          await _firestoreService.getSuggestions(
        userId: currentUser.uid,
        limit: 10,
      );

      for (var suggestion in suggestions) {
        print('${suggestion['title']}: ${suggestion['description']}');
        print('Status: ${suggestion['completed'] ? 'Completed' : 'Pending'}');
      }
    }
  }

  /// EXAMPLE 13: Password Reset
  Future<void> examplePasswordReset() async {
    try {
      await _authService.resetPassword('user@example.com');
      print('Password reset email sent');
    } catch (e) {
      print('Password reset error: $e');
    }
  }

  /// EXAMPLE 14: Sign Out
  Future<void> exampleSignOut() async {
    await _authService.signOut();
    print('User signed out');
    // Navigate to login page
  }

  /// EXAMPLE 15: Check Authentication State
  void exampleCheckAuthState() {
    _authService.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out');
      } else {
        print('User logged in: ${user.email}');
      }
    });
  }

  /// EXAMPLE 16: Search Emotion Records by Date Range
  Future<void> exampleSearchEmotionRecords() async {
    User? currentUser = _authService.currentUser;
    if (currentUser != null) {
      final startDate = DateTime.now().subtract(Duration(days: 7));
      final endDate = DateTime.now();

      List<Map<String, dynamic>> records =
          await _firestoreService.searchEmotionRecordsByDateRange(
        userId: currentUser.uid,
        startDate: startDate,
        endDate: endDate,
      );

      print('Found ${records.length} records in past 7 days');
    }
  }
}
