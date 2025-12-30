import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();

  factory FirestoreService() {
    return _instance;
  }

  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== EMOTION RECORDS ====================

  // Add emotion detection record
  Future<void> addEmotionRecord({
    required String userId,
    required String emotion,
    required double confidence,
    required String timestamp,
    String? imageUrl,
    String? imageBase64,
    String? patientName,
  }) async {
    try {
      print('📝 Firestore: Adding emotion record for user $userId');
      final data = {
        'emotion': emotion,
        'confidence': confidence,
        'timestamp': FieldValue.serverTimestamp(),
        'dateTime': timestamp,
        'imageUrl': imageUrl ?? '',
        'imageBase64': imageBase64 ?? '', // Store base64 image data
      };
      
      // If patient name provided, save under patient_records
      if (patientName != null && patientName.isNotEmpty) {
        print('👨‍⚕️ Saving to patient record: $patientName');
        
        // Create/update patient record first
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('patient_records')
            .doc(patientName)
            .set({
          'patientName': patientName,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        // Save emotion record under patient
        final docRef = await _firestore
            .collection('users')
            .doc(userId)
            .collection('patient_records')
            .doc(patientName)
            .collection('emotion_records')
            .add(data);
        print('✅ Firestore: Patient emotion record saved! Doc ID: ${docRef.id}');
      } else {
        // Regular user emotion record
        final docRef = await _firestore
            .collection('users')
            .doc(userId)
            .collection('emotion_records')
            .add(data);
        print('✅ Firestore: Emotion record saved! Doc ID: ${docRef.id}');
      }
    } catch (e) {
      print('❌ Firestore Error: $e');
      throw Exception('Failed to add emotion record: $e');
    }
  }

  // Get emotion records for user
  Future<List<Map<String, dynamic>>> getEmotionRecords({
    required String userId,
    int limit = 50,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('emotion_records')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch emotion records: $e');
    }
  }

  // Stream of emotion records (real-time)
  Stream<List<Map<String, dynamic>>> emotionRecordsStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('emotion_records')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => doc.data()).toList());
  }

  // ==================== PATIENT RECORDS ====================

  // Add patient record (therapist to patient)
  Future<void> addPatientRecord({
    required String therapistId,
    required String patientId,
    required String patientName,
    required String notes,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(therapistId)
          .collection('patient_records')
          .doc(patientId)
          .set({
        'patientId': patientId,
        'patientName': patientName,
        'notes': notes,
        'addedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to add patient record: $e');
    }
  }

  // Get patient records for therapist
  Future<List<Map<String, dynamic>>> getPatientRecords(String therapistId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(therapistId)
          .collection('patient_records')
          .get();

      return snapshot.docs
          .map((doc) => {...doc.data() as Map<String, dynamic>, 'id': doc.id})
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch patient records: $e');
    }
  }

  // Stream of patient records
  Stream<List<Map<String, dynamic>>> patientRecordsStream(String therapistId) {
    return _firestore
        .collection('users')
        .doc(therapistId)
        .collection('patient_records')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {...doc.data(), 'id': doc.id})
            .toList());
  }

  // Update patient record
  Future<void> updatePatientRecord({
    required String therapistId,
    required String patientId,
    required Map<String, dynamic> data,
  }) async {
    try {
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore
          .collection('users')
          .doc(therapistId)
          .collection('patient_records')
          .doc(patientId)
          .update(data);
    } catch (e) {
      throw Exception('Failed to update patient record: $e');
    }
  }

  // ==================== SESSION NOTES ====================

  // Add session note
  Future<void> addSessionNote({
    required String userId,
    required String title,
    required String content,
    required String mood,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('session_notes')
          .add({
        'title': title,
        'content': content,
        'mood': mood,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add session note: $e');
    }
  }

  // Get session notes
  Future<List<Map<String, dynamic>>> getSessionNotes({
    required String userId,
    int limit = 30,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('session_notes')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {...doc.data() as Map<String, dynamic>, 'id': doc.id})
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch session notes: $e');
    }
  }

  // ==================== SUGGESTIONS/INSIGHTS ====================

  // Add suggestion
  Future<void> addSuggestion({
    required String userId,
    required String title,
    required String description,
    required String category, // 'wellness', 'therapy', 'lifestyle', etc.
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('suggestions')
          .add({
        'title': title,
        'description': description,
        'category': category,
        'createdAt': FieldValue.serverTimestamp(),
        'completed': false,
      });
    } catch (e) {
      throw Exception('Failed to add suggestion: $e');
    }
  }

  // Get suggestions
  Future<List<Map<String, dynamic>>> getSuggestions({
    required String userId,
    int limit = 20,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('suggestions')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {...doc.data() as Map<String, dynamic>, 'id': doc.id})
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch suggestions: $e');
    }
  }

  // Mark suggestion as completed
  Future<void> markSuggestionCompleted({
    required String userId,
    required String suggestionId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('suggestions')
          .doc(suggestionId)
          .update({'completed': true});
    } catch (e) {
      throw Exception('Failed to mark suggestion as completed: $e');
    }
  }

  // Stream of suggestions
  Stream<List<Map<String, dynamic>>> suggestionsStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('suggestions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {...doc.data(), 'id': doc.id})
            .toList());
  }

  // ==================== UTILITY ====================

  // Delete a collection
  Future<void> deleteCollection(String userId, String collectionName) async {
    try {
      WriteBatch batch = _firestore.batch();
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection(collectionName)
          .get();

      for (DocumentSnapshot doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete collection: $e');
    }
  }

  // Search emotion records by date range
  Future<List<Map<String, dynamic>>> searchEmotionRecordsByDateRange({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('emotion_records')
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to search emotion records: $e');
    }
  }
}
