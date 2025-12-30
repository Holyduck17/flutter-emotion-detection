import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import '../constants/app_colors.dart';

/// Analysis page with emotion graphs for psychiatrists
class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  String _selectedPatientId = '';
  String _selectedPatientName = 'All Patients';
  bool _isSelectedPatientRecord = false;
  String? _selectedPsychiatristId;
  List<Map<String, dynamic>> _patients = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _loadPatients();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadPatients() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final List<Map<String, dynamic>> combined = [];

      // Get registered patients
      final patientUsersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .get();

      for (var doc in patientUsersSnapshot.docs) {
        final data = doc.data();
        combined.add({
          'id': doc.id,
          'name': data['fullName'] ?? data['name'] ?? data['email'] ?? 'Unknown',
          'email': data['email'] ?? '',
          'isRecord': false,
        });
      }

      // Get patient records from detections
      final patientRecordsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('patient_records')
          .get();

      for (var doc in patientRecordsSnapshot.docs) {
        final data = doc.data();
        combined.add({
          'id': doc.id,
          'name': data['patientName'] ?? doc.id,
          'email': 'Patient Record',
          'isRecord': true,
          'psychiatristId': userId,
        });
      }

      setState(() {
        _patients = combined;
        // Automatically select first patient if none selected
        if (_selectedPatientId.isEmpty && combined.isNotEmpty) {
          final firstPatient = combined[0];
          _selectedPatientId = firstPatient['id'] as String;
          _selectedPatientName = firstPatient['name'] as String;
          _isSelectedPatientRecord = firstPatient['isRecord'] as bool? ?? false;
          _selectedPsychiatristId = firstPatient['psychiatristId'] as String?;
        }
      });
    } catch (e) {
      print('Error loading patients: $e');
    }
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
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: true,
              elevation: 0,
              backgroundColor: AppColors.primary,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -30,
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.analytics_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Emotion Analysis',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Patient Selector
                    _buildPatientSelector(theme),
                    const SizedBox(height: 20),
                    // Graphs - show single patient view or no data message
                    if (_selectedPatientId.isNotEmpty)
                      _buildSinglePatientView()
                    else
                      Center(
                        child: Column(
                          children: [
                            Icon(Icons.people_outline, size: 80, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No patients found',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientSelector(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, AppColors.primaryLight.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Patient',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: _patients.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Text(
                          'No patients found',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    : DropdownButton<String>(
                        value: _selectedPatientId.isEmpty ? _patients[0]['id'] as String : _selectedPatientId,
                        isExpanded: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        borderRadius: BorderRadius.circular(12),
                        items: _patients.map((patient) {
                          return DropdownMenuItem<String>(
                            value: patient['id'] as String,
                            child: Text(patient['name'] as String),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedPatientId = value ?? '';
                            if (value != null && value.isNotEmpty) {
                              final patient = _patients.firstWhere((p) => p['id'] == value);
                              _selectedPatientName = patient['name'];
                              _isSelectedPatientRecord = patient['isRecord'] ?? false;
                              _selectedPsychiatristId = patient['psychiatristId'];
                            }
                          });
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllPatientsView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .snapshots(),
      builder: (context, patientSnapshot) {
        if (patientSnapshot.hasError) {
          return Center(child: Text('Error: ${patientSnapshot.error}'));
        }

        if (patientSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final patients = patientSnapshot.data?.docs ?? [];

        if (patients.isEmpty) {
          return _buildEmptyState('No patients found');
        }

        // Fetch all emotion records from all patients
        return FutureBuilder<List<QueryDocumentSnapshot>>(
          future: _fetchAllPatientRecords(patients),
          builder: (context, recordSnapshot) {
            if (recordSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final allRecords = recordSnapshot.data ?? [];

            if (allRecords.isEmpty) {
              return _buildEmptyState('No emotion data available');
            }

            // Aggregate emotion counts across all patients
            final emotionCounts = <String, int>{};
            for (final doc in allRecords) {
              final data = doc.data() as Map<String, dynamic>;
              final emotion = (data['emotion'] as String?)?.toLowerCase() ?? 'unknown';
              emotionCounts[emotion] = (emotionCounts[emotion] ?? 0) + 1;
            }

            return Column(
              children: [
                _buildEmotionDistributionChart(emotionCounts, 'All Patients'),
                const SizedBox(height: 20),
                _buildEmotionTimeline(allRecords, 'All Patients'),
              ],
            );
          },
        );
      },
    );
  }

  Future<List<QueryDocumentSnapshot>> _fetchAllPatientRecords(List<QueryDocumentSnapshot> patients) async {
    final allRecords = <QueryDocumentSnapshot>[];
    final userId = FirebaseAuth.instance.currentUser?.uid;
    
    // Fetch records from registered patients
    for (final patient in patients) {
      final records = await FirebaseFirestore.instance
          .collection('users')
          .doc(patient.id)
          .collection('emotion_records')
          .get();
      allRecords.addAll(records.docs);
    }
    
    // Fetch records from patient_records
    if (userId != null) {
      final patientRecordsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('patient_records')
          .get();
      
      for (final patientRecord in patientRecordsSnapshot.docs) {
        final records = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('patient_records')
            .doc(patientRecord.id)
            .collection('emotion_records')
            .get();
        allRecords.addAll(records.docs);
      }
    }
    
    return allRecords;
  }

  Widget _buildSinglePatientView() {
    return StreamBuilder<QuerySnapshot>(
      stream: _isSelectedPatientRecord
          ? FirebaseFirestore.instance
              .collection('users')
              .doc(_selectedPsychiatristId)
              .collection('patient_records')
              .doc(_selectedPatientId)
              .collection('emotion_records')
              .orderBy('timestamp', descending: false)
              .snapshots()
          : FirebaseFirestore.instance
              .collection('users')
              .doc(_selectedPatientId)
              .collection('emotion_records')
              .orderBy('timestamp', descending: false)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final records = snapshot.data?.docs ?? [];

        if (records.isEmpty) {
          return _buildEmptyState('No emotion data for $_selectedPatientName');
        }

        // Aggregate emotion counts
        final emotionCounts = <String, int>{};
        for (final doc in records) {
          final data = doc.data() as Map<String, dynamic>;
          final emotion = (data['emotion'] as String?)?.toLowerCase() ?? 'unknown';
          emotionCounts[emotion] = (emotionCounts[emotion] ?? 0) + 1;
        }

        // Convert QueryDocumentSnapshot to Map for widget methods
        final recordsData = records.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            'emotion': data['emotion'],
            'confidence': data['confidence'],
            'timestamp': data['timestamp'],
          };
        }).toList();

        return Column(
          children: [
            // Statistics Summary Cards
            _buildStatisticsSummary(emotionCounts, recordsData),
            const SizedBox(height: 20),
            // Emotion Distribution Pie Chart
            _buildEmotionDistributionChart(emotionCounts, _selectedPatientName),
            const SizedBox(height: 20),
            // Detailed Emotion Breakdown
            _buildDetailedEmotionBreakdown(emotionCounts, records.length),
            const SizedBox(height: 20),
            // Emotion Timeline
            _buildEmotionTimeline(records, _selectedPatientName),
            const SizedBox(height: 20),
            // Clinical Notes Section
            _buildClinicalNotes(recordsData),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmotionDistributionChart(
      Map<String, int> emotionCounts, String title) {
    final theme = Theme.of(context);

    final sections = emotionCounts.entries.map((entry) {
      final emotion = entry.key;
      final count = entry.value;
      final total = emotionCounts.values.reduce((a, b) => a + b);
      final percentage = (count / total * 100).toStringAsFixed(1);

      return PieChartSectionData(
        value: count.toDouble(),
        title: '$percentage%',
        color: _getEmotionColor(emotion),
        radius: 100,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 800),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(
            scale: value,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, AppColors.primaryLight.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emotion Distribution',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 0,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildLegend(emotionCounts),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Map<String, int> emotionCounts) {
    final total = emotionCounts.values.reduce((a, b) => a + b);

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: emotionCounts.entries.map((entry) {
        final emotion = entry.key;
        final count = entry.value;
        final percentage = (count / total * 100).toStringAsFixed(1);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getEmotionColor(emotion).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _getEmotionColor(emotion).withOpacity(0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _getEmotionColor(emotion),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${emotion[0].toUpperCase()}${emotion.substring(1)}: $count ($percentage%)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmotionTimeline(List<QueryDocumentSnapshot> records, String title) {
    final theme = Theme.of(context);

    // Group records by day and emotion
    final Map<DateTime, Map<String, int>> dailyEmotions = {};

    for (final doc in records) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
      final emotion = (data['emotion'] as String?)?.toLowerCase() ?? 'unknown';

      final day = DateTime(timestamp.year, timestamp.month, timestamp.day);

      if (!dailyEmotions.containsKey(day)) {
        dailyEmotions[day] = {};
      }

      dailyEmotions[day]![emotion] = (dailyEmotions[day]![emotion] ?? 0) + 1;
    }

    // Get the last 7 days of data
    final sortedDays = dailyEmotions.keys.toList()..sort();
    final last7Days = sortedDays.length > 7
        ? sortedDays.sublist(sortedDays.length - 7)
        : sortedDays;

    if (last7Days.isEmpty) {
      return Container();
    }

    // Get all unique emotions
    final allEmotions = <String>{};
    for (final day in last7Days) {
      allEmotions.addAll(dailyEmotions[day]!.keys);
    }

    // Create line data for each emotion
    final lineDataList = allEmotions.map((emotion) {
      final spots = <FlSpot>[];
      for (int i = 0; i < last7Days.length; i++) {
        final day = last7Days[i];
        final count = (dailyEmotions[day]![emotion] ?? 0).toDouble();
        spots.add(FlSpot(i.toDouble(), count));
      }

      return LineChartBarData(
        spots: spots,
        isCurved: true,
        color: _getEmotionColor(emotion),
        barWidth: 3,
        dotData: FlDotData(
          show: true,
          getDotPainter: (spot, percent, barData, index) {
            return FlDotCirclePainter(
              radius: 4,
              color: _getEmotionColor(emotion),
              strokeWidth: 2,
              strokeColor: Colors.white,
            );
          },
        ),
        belowBarData: BarAreaData(
          show: true,
          color: _getEmotionColor(emotion).withOpacity(0.1),
        ),
      );
    }).toList();

    // Find max value for Y axis
    double maxY = 1;
    for (final day in last7Days) {
      final total = dailyEmotions[day]!.values.reduce((a, b) => a + b);
      if (total > maxY) maxY = total.toDouble();
    }

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 1000),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, AppColors.primaryLight.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emotion Trends (Last 7 Days)',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[300],
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 && value.toInt() < last7Days.length) {
                            final day = last7Days[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${day.month}/${day.day}',
                                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  minY: 0,
                  maxY: maxY + 1,
                  lineBarsData: lineDataList,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsSummary(Map<String, int> emotionCounts, List<Map<String, dynamic>> records) {
    final theme = Theme.of(context);
    
    // Calculate statistics
    final totalRecords = records.length;
    final avgConfidence = records.isEmpty 
        ? 0.0 
        : records.fold<double>(0, (sum, r) => sum + (r['confidence'] ?? 0.0)) / totalRecords;
    
    String dominantEmotion = 'None';
    int maxCount = 0;
    emotionCounts.forEach((emotion, count) {
      if (count > maxCount) {
        maxCount = count;
        dominantEmotion = emotion;
      }
    });

    final dateRange = records.isEmpty 
        ? 'No records' 
        : '${DateFormat('MMM d').format(records.last['timestamp'].toDate())} - ${DateFormat('MMM d').format(records.first['timestamp'].toDate())}';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withOpacity(0.1), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Clinical Summary',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Records',
                  totalRecords.toString(),
                  Icons.assessment,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Avg Confidence',
                  '${(avgConfidence * 100).toStringAsFixed(1)}%',
                  Icons.trending_up,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Dominant Emotion',
                  dominantEmotion,
                  Icons.psychology,
                  AppColors.emotionColors[dominantEmotion.toLowerCase()] ?? Colors.grey,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Date Range',
                  dateRange,
                  Icons.calendar_today,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedEmotionBreakdown(Map<String, int> emotionCounts, int totalRecords) {
    final theme = Theme.of(context);
    final sortedEmotions = emotionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detailed Emotion Breakdown',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          ...sortedEmotions.map((entry) {
            final emotion = entry.key;
            final count = entry.value;
            final percentage = totalRecords > 0 ? (count / totalRecords * 100) : 0.0;
            final color = AppColors.emotionColors[emotion.toLowerCase()] ?? Colors.grey;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            emotion,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '$count records (${percentage.toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildClinicalNotes(List<Map<String, dynamic>> records) {
    final theme = Theme.of(context);
    
    // Generate clinical insights
    final emotionCounts = <String, int>{};
    for (var record in records) {
      final emotion = record['emotion'] as String;
      emotionCounts[emotion] = (emotionCounts[emotion] ?? 0) + 1;
    }

    final dominantEmotion = emotionCounts.entries.isEmpty 
        ? 'None' 
        : emotionCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    
    final avgConfidence = records.isEmpty 
        ? 0.0 
        : records.fold<double>(0, (sum, r) => sum + (r['confidence'] ?? 0.0)) / records.length;

    final recentTrend = records.length >= 5 
        ? _analyzeTrend(records.take(5).toList()) 
        : 'Insufficient data for trend analysis';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notes, color: AppColors.primary, size: 24),
              const SizedBox(width: 8),
              Text(
                'Clinical Observations',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildNoteItem(
            'Dominant Emotional State',
            'Patient primarily exhibits "$dominantEmotion" emotion with ${((emotionCounts[dominantEmotion] ?? 0) / records.length * 100).toStringAsFixed(1)}% frequency.',
            Icons.psychology,
          ),
          _buildNoteItem(
            'Detection Reliability',
            'Average confidence level: ${(avgConfidence * 100).toStringAsFixed(1)}% - ${_getConfidenceAssessment(avgConfidence)}',
            Icons.verified,
          ),
          _buildNoteItem(
            'Recent Trend',
            recentTrend,
            Icons.trending_up,
          ),
          _buildNoteItem(
            'Session Activity',
            'Total of ${records.length} emotional states recorded across ${_getUniqueDaysCount(records)} unique day(s).',
            Icons.event_note,
          ),
        ],
      ),
    );
  }

  Widget _buildNoteItem(String title, String content, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _analyzeTrend(List<Map<String, dynamic>> recentRecords) {
    final emotions = recentRecords.map((r) => r['emotion'] as String).toList();
    final positiveEmotions = ['happy', 'surprise'];
    final negativeEmotions = ['sad', 'angry', 'fear', 'disgust'];
    
    int positiveCount = emotions.where((e) => positiveEmotions.contains(e.toLowerCase())).length;
    int negativeCount = emotions.where((e) => negativeEmotions.contains(e.toLowerCase())).length;
    
    if (positiveCount > negativeCount) {
      return 'Trending towards positive emotional states in recent sessions';
    } else if (negativeCount > positiveCount) {
      return 'Showing more negative emotional patterns recently - may require attention';
    } else {
      return 'Neutral emotional balance in recent sessions';
    }
  }

  String _getConfidenceAssessment(double confidence) {
    if (confidence >= 0.8) return 'High reliability';
    if (confidence >= 0.6) return 'Moderate reliability';
    return 'Lower confidence, may need additional assessment';
  }

  int _getUniqueDaysCount(List<Map<String, dynamic>> records) {
    final uniqueDays = <String>{};
    for (var record in records) {
      final timestamp = record['timestamp'] as Timestamp;
      final date = timestamp.toDate();
      uniqueDays.add('${date.year}-${date.month}-${date.day}');
    }
    return uniqueDays.length;
  }
}
