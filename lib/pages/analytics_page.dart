import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../services/local_storage_service.dart';

/// Analytics Page - For Psychiatrists to view patient emotion analytics
class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  Map<String, int> _emotionCounts = {};
  List<Map<String, dynamic>> _patientStats = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    try {
      final emotionRecords = await LocalStorageService.getEmotionHistoryRecords();

      // Count emotions
      final emotionMap = <String, int>{};
      final patientEmotionMap = <String, Map<String, int>>{};

      for (var record in emotionRecords) {
        final emotion = (record['emotion'] as String?)?.toLowerCase() ?? 'unknown';
        final username = record['username'] as String? ?? 'unknown';

        emotionMap[emotion] = (emotionMap[emotion] ?? 0) + 1;

        if (!patientEmotionMap.containsKey(username)) {
          patientEmotionMap[username] = {};
        }
        patientEmotionMap[username]![emotion] =
            (patientEmotionMap[username]![emotion] ?? 0) + 1;
      }

      // Build patient stats
      final patientStats = patientEmotionMap.entries.map((e) {
        final username = e.key;
        final emotions = e.value;
        final total = emotions.values.fold<int>(0, (sum, count) => sum + count);

        String dominant = 'neutral';
        int maxCount = 0;
        emotions.forEach((emotion, count) {
          if (count > maxCount) {
            maxCount = count;
            dominant = emotion;
          }
        });

        return {
          'username': username,
          'total': total,
          'dominant': dominant,
          'emotions': emotions,
        };
      }).toList();

      patientStats.sort((a, b) => (b['total'] as int).compareTo(a['total'] as int));

      if (mounted) {
        setState(() {
          _emotionCounts = emotionMap;
          _patientStats = patientStats.cast<Map<String, dynamic>>();
          _loading = false;
        });
      }
    } catch (e) {
      print('Error loading analytics: $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        backgroundColor: AppColors.primary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overall stats
                  _buildOverallStats(theme),
                  const SizedBox(height: 28),

                  // Emotion distribution
                  Text(
                    'Emotion Distribution',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildEmotionChart(),
                  const SizedBox(height: 28),

                  // Patient breakdown
                  Text(
                    'Patient Breakdown',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _patientStats.isEmpty
                      ? Center(
                          child: Text(
                            'No patient data yet',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        )
                      : Column(
                          children: _patientStats.map((stat) {
                            return _PatientStatCard(stat: stat);
                          }).toList(),
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildOverallStats(ThemeData theme) {
    final totalRecords = _emotionCounts.values.fold<int>(0, (sum, v) => sum + v);
    final totalPatients = _patientStats.length;

    return Container(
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
            'Overall Statistics',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatBox(
                icon: Icons.people,
                label: 'Total Patients',
                value: totalPatients.toString(),
                color: Colors.blue,
              ),
              _StatBox(
                icon: Icons.assessment,
                label: 'Total Records',
                value: totalRecords.toString(),
                color: Colors.green,
              ),
              _StatBox(
                icon: Icons.emoji_emotions,
                label: 'Unique Emotions',
                value: _emotionCounts.length.toString(),
                color: Colors.orange,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmotionChart() {
    if (_emotionCounts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text('No emotion data available'),
        ),
      );
    }

    final maxCount = _emotionCounts.values.reduce((a, b) => a > b ? a : b);

    return Column(
      children: _emotionCounts.entries.map((e) {
        final emotion = e.key;
        final count = e.value;
        final percentage = (count / (_emotionCounts.values.fold<int>(0, (sum, v) => sum + v))) * 100;
        final barWidth = (count / maxCount) * 250;

        return _EmotionBarChart(
          emotion: emotion,
          count: count,
          percentage: percentage,
          barWidth: barWidth,
        );
      }).toList(),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.2),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _EmotionBarChart extends StatelessWidget {
  const _EmotionBarChart({
    required this.emotion,
    required this.count,
    required this.percentage,
    required this.barWidth,
  });

  final String emotion;
  final int count;
  final double percentage;
  final double barWidth;

  Color _getColor() {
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

  String _getEmoji() {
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
    final color = _getColor();
    final emoji = _getEmoji();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      emotion.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          width: barWidth,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 50,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      count.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientStatCard extends StatelessWidget {
  const _PatientStatCard({required this.stat});

  final Map<String, dynamic> stat;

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

  String _getEmoji(String emotion) {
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
    final username = stat['username'] as String? ?? 'Unknown';
    final total = stat['total'] as int? ?? 0;
    final dominant = stat['dominant'] as String? ?? 'neutral';
    final color = _getEmotionColor(dominant);
    final emoji = _getEmoji(dominant);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
              border: Border.all(color: color, width: 2),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Dominant: ${dominant.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$total records',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
