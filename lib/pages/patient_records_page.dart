import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_colors.dart';
import '../services/firebase_auth_service.dart';

/// Patient Records Page - For Psychiatrists to view patient emotion records
class PatientRecordsPage extends StatefulWidget {
  const PatientRecordsPage({super.key});

  @override
  State<PatientRecordsPage> createState() => _PatientRecordsPageState();
}

class _PatientRecordsPageState extends State<PatientRecordsPage> {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    try {
      print('📊 Loading patients from Firestore...');
      
      // Get all users from Firestore
      final usersSnapshot = await _firestore.collection('users').get();
      print('👥 Found ${usersSnapshot.docs.length} total users');
      
      final patientMap = <String, Map<String, dynamic>>{};
      
      // For each user, get their emotion records
      for (var userDoc in usersSnapshot.docs) {
        final userData = userDoc.data();
        final userId = userDoc.id;
        final role = userData['role'] as String? ?? '';
        
        // Only get patients (skip therapists)
        if (role != 'patient') continue;
        
        // Get emotion records for this patient
        final emotionSnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('emotion_records')
            .orderBy('timestamp', descending: true)
            .get();
        
        if (emotionSnapshot.docs.isNotEmpty) {
          patientMap[userId] = {
            'userId': userId,
            'username': userData['email'] ?? userId,
            'name': userData['fullName'] ?? 'Unknown',
            'records': emotionSnapshot.docs
                .map((doc) => {...doc.data(), 'id': doc.id})
                .toList(),
          };
          print('✅ Patient: ${userData['fullName']} - ${emotionSnapshot.docs.length} records');
        }
      }

      if (mounted) {
        setState(() {
          _patients = patientMap.values.toList();
          // Sort by latest activity
          _patients.sort((a, b) {
            final aRecords = (a['records'] as List?) ?? [];
            final bRecords = (b['records'] as List?) ?? [];
            if (aRecords.isEmpty || bRecords.isEmpty) return 0;
            
            final aTime = (aRecords.first['timestamp'] as Timestamp?)?.toDate();
            final bTime = (bRecords.first['timestamp'] as Timestamp?)?.toDate();
            return (bTime?.millisecondsSinceEpoch ?? 0)
                .compareTo(aTime?.millisecondsSinceEpoch ?? 0);
          });
          _loading = false;
          print('📦 Loaded ${_patients.length} patients with records');
        });
      }
    } catch (e) {
      print('❌ Error loading patients: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading patients: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Patients'),
        backgroundColor: AppColors.primary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _patients.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No patient records yet',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _patients.length,
                  itemBuilder: (context, index) {
                    final patient = _patients[index];
                    return _PatientCard(
                      patient: patient,
                      onTap: () => _viewPatientDetails(context, patient),
                    );
                  },
                ),
    );
  }

  void _viewPatientDetails(BuildContext context, Map<String, dynamic> patient) {
    final records = patient['records'] as List? ?? [];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PatientDetailPage(
          patientName: patient['name'] as String? ?? 'Unknown',
          patientUsername: patient['username'] as String? ?? '',
          records: records.cast<Map<String, dynamic>>(),
        ),
      ),
    );
  }
}

class _PatientCard extends StatelessWidget {
  const _PatientCard({
    required this.patient,
    required this.onTap,
  });

  final Map<String, dynamic> patient;
  final VoidCallback onTap;

  String _getDominantEmotion(List<Map<String, dynamic>> records) {
    if (records.isEmpty) return 'No data';
    
    final emotionCount = <String, int>{};
    for (var record in records) {
      final emotion = (record['emotion'] as String?)?.toLowerCase() ?? 'unknown';
      emotionCount[emotion] = (emotionCount[emotion] ?? 0) + 1;
    }
    
    String dominant = 'neutral';
    int maxCount = 0;
    emotionCount.forEach((emotion, count) {
      if (count > maxCount) {
        maxCount = count;
        dominant = emotion;
      }
    });
    return dominant;
  }

  Color _getEmotionColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return Colors.amber;
      case 'sad':
        return Colors.blue;
      case 'angry':
        return Colors.red;
      case 'fear':
        return Colors.purple;
      case 'surprise':
        return Colors.orange;
      case 'disgust':
        return Colors.green;
      case 'neutral':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _getEmotionEmoji(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return '😊';
      case 'sad':
        return '😢';
      case 'angry':
        return '😠';
      case 'fear':
        return '😨';
      case 'surprise':
        return '😲';
      case 'disgust':
        return '🤢';
      case 'neutral':
        return '😐';
      default:
        return '😶';
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = patient['records'] as List? ?? [];
    final dominantEmotion = _getDominantEmotion(records.cast<Map<String, dynamic>>());
    final color = _getEmotionColor(dominantEmotion);
    final emoji = _getEmotionEmoji(dominantEmotion);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.2),
            border: Border.all(
              color: color,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
        title: Text(
          patient['name'] as String? ?? 'Unknown',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          'Records: ${records.length} | Dominant: ${dominantEmotion.toUpperCase()}',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

class _PatientDetailPage extends StatelessWidget {
  const _PatientDetailPage({
    required this.patientName,
    required this.patientUsername,
    required this.records,
  });

  final String patientName;
  final String patientUsername;
  final List<Map<String, dynamic>> records;

  String _getDominantEmotion() {
    if (records.isEmpty) return 'No data';
    
    final emotionCount = <String, int>{};
    for (var record in records) {
      final emotion = (record['emotion'] as String?)?.toLowerCase() ?? 'unknown';
      emotionCount[emotion] = (emotionCount[emotion] ?? 0) + 1;
    }
    
    String dominant = 'neutral';
    int maxCount = 0;
    emotionCount.forEach((emotion, count) {
      if (count > maxCount) {
        maxCount = count;
        dominant = emotion;
      }
    });
    return dominant;
  }

  double _getAverageEmotion() {
    // Simplified: Return count of records
    return records.length.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dominant = _getDominantEmotion();
    
    return Scaffold(
      appBar: AppBar(
        title: Text(patientName),
        backgroundColor: AppColors.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.1),
                    AppColors.primary.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.2),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Patient Profile',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatCard(
                        label: 'Total Records',
                        value: records.length.toString(),
                      ),
                      _StatCard(
                        label: 'Dominant Emotion',
                        value: dominant.toUpperCase(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Emotion history
            Text(
              'Emotion History',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),

            if (records.isEmpty)
              Center(
                child: Text(
                  'No emotion records yet',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              )
            else
              ...records.asMap().entries.map((entry) {
                final record = entry.value;
                final emotion = record['emotion'] as String? ?? 'Unknown';
                final timestamp = (record['timestamp'] as Timestamp?)?.toDate();

                return _EmotionHistoryTile(
                  emotion: emotion,
                  timestamp: timestamp,
                  index: entry.key + 1,
                  totalRecords: records.length,
                );
              }).toList(),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }
}

class _EmotionHistoryTile extends StatelessWidget {
  const _EmotionHistoryTile({
    required this.emotion,
    required this.timestamp,
    required this.index,
    required this.totalRecords,
  });

  final String emotion;
  final DateTime? timestamp;
  final int index;
  final int totalRecords;

  Color _getEmotionColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return Colors.amber;
      case 'sad':
        return Colors.blue;
      case 'angry':
        return Colors.red;
      case 'fear':
        return Colors.purple;
      case 'surprise':
        return Colors.orange;
      case 'disgust':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getEmotionEmoji(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return '😊';
      case 'sad':
        return '😢';
      case 'angry':
        return '😠';
      case 'fear':
        return '😨';
      case 'surprise':
        return '😲';
      case 'disgust':
        return '🤢';
      default:
        return '😐';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getEmotionColor(emotion);
    final emoji = _getEmotionEmoji(emotion);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  emotion.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (timestamp != null)
                  Text(
                    '${timestamp!.day}/${timestamp!.month}/${timestamp!.year} ${timestamp!.hour}:${timestamp!.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
              ],
            ),
          ),
          Text(
            '$index/$totalRecords',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
