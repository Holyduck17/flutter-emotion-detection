import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_colors.dart';
import '../services/firebase_auth_service.dart';

/// Suggestion Page - Provides suggestions based on user's dominant emotion
class SuggestionPage extends StatefulWidget {
  const SuggestionPage({super.key, this.username});
  final String? username;

  @override
  State<SuggestionPage> createState() => _SuggestionPageState();
}

class _SuggestionPageState extends State<SuggestionPage> with SingleTickerProviderStateMixin {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String? _dominantEmotion;
  List<String>? _suggestions;
  bool _loading = true;
  Map<String, int> _emotionCounts = {};
  int _totalRecords = 0;
  String _moodTrend = 'Stable';
  double _averageMoodScore = 0.0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  // Enhanced pattern analysis data
  List<String> _recentEmotionSequence = [];
  Map<String, int> _emotionTransitions = {};
  int _consecutiveDaysTracked = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _analyzeMoodAndGenerateSuggestions();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _analyzeMoodAndGenerateSuggestions() async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() {
            _suggestions = ['Please login to see suggestions'];
            _loading = false;
          });
        }
        return;
      }

      print('📊 Analyzing mood for user: ${user.uid}');
      
      // Get total count of all emotion records
      final totalSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('emotion_records')
          .get();
      
      final totalCount = totalSnapshot.docs.length;
      print('📊 Total emotion records in database: $totalCount');
      
      // Get emotion records from Firestore (analyze last 50 for performance)
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('emotion_records')
          .orderBy('timestamp', descending: true)
          .limit(50) // Analyze last 50 records for mood calculation
          .get();

      final userRecords = snapshot.docs;
      print('📦 Analyzing ${userRecords.length} recent records out of $totalCount total');

      if (userRecords.isEmpty) {
        if (mounted) {
          setState(() {
            _dominantEmotion = null;
            _suggestions = ['Start emotion detection to get personalized suggestions'];
            _loading = false;
          });
        }
        return;
      }

      // Count emotions and calculate stats with pattern analysis
      final emotionCount = <String, int>{};
      double moodScoreSum = 0.0;
      List<String> emotionSequence = [];
      Map<String, int> transitions = {};
      
      for (var doc in userRecords) {
        final data = doc.data();
        final emotion = (data['emotion'] as String?)?.toLowerCase() ?? 'unknown';
        emotionCount[emotion] = (emotionCount[emotion] ?? 0) + 1;
        emotionSequence.add(emotion);
        
        // Calculate mood score (happy=5, surprise=4, neutral=3, fear/disgust=2, sad/angry=1)
        double score = _getEmotionScore(emotion);
        moodScoreSum += score;
      }
      
      // Analyze emotion transitions (what follows what)
      for (int i = 0; i < emotionSequence.length - 1; i++) {
        String transition = '${emotionSequence[i]}_to_${emotionSequence[i + 1]}';
        transitions[transition] = (transitions[transition] ?? 0) + 1;
      }
      
      // Track consecutive days (simplified: count unique timestamps)
      final uniqueDays = <String>{};
      for (var doc in userRecords) {
        final timestamp = (doc.data()['timestamp'] as Timestamp?)?.toDate();
        if (timestamp != null) {
          uniqueDays.add('${timestamp.year}-${timestamp.month}-${timestamp.day}');
        }
      }
      final daysTracked = uniqueDays.length;

      // Find dominant emotion
      String dominant = 'neutral';
      int maxCount = 0;
      emotionCount.forEach((emotion, count) {
        if (count > maxCount) {
          maxCount = count;
          dominant = emotion;
        }
      });

      // Calculate average mood score
      double avgScore = userRecords.isNotEmpty ? moodScoreSum / userRecords.length : 3.0;
      
      // Determine mood trend
      String trend = _analyzeMoodTrend(userRecords);

      print('✅ Dominant emotion: $dominant');
      print('📈 Average mood score: ${avgScore.toStringAsFixed(2)}');
      print('📊 Trend: $trend');
      print('🔢 Total records in database: $totalCount');

      if (mounted) {
        setState(() {
          _dominantEmotion = dominant;
          _emotionCounts = emotionCount;
          _totalRecords = totalCount; // Use actual total count
          _averageMoodScore = avgScore;
          _moodTrend = trend;
          _recentEmotionSequence = emotionSequence.take(10).toList();
          _emotionTransitions = transitions;
          _consecutiveDaysTracked = daysTracked;
          _suggestions = _getEnhancedSuggestions(dominant, avgScore, trend, emotionCount, emotionSequence, transitions, daysTracked);
          _loading = false;
        });
        print('✅ State updated - Records: $_totalRecords, Score: ${_averageMoodScore.toStringAsFixed(2)}');
      }
    } catch (e) {
      print('❌ Error analyzing mood: $e');
      if (mounted) {
        setState(() {
          _suggestions = ['Unable to generate suggestions: $e'];
          _loading = false;
        });
      }
    }
  }

  String _calculateImprovementRate() {
    // Calculate percentage improvement
    if (_recentEmotionSequence.length >= 10) {
      double recentAvg = 0;
      double olderAvg = 0;
      for (int i = 0; i < 5; i++) {
        recentAvg += _getEmotionScore(_recentEmotionSequence[i]);
        olderAvg += _getEmotionScore(_recentEmotionSequence[i + 5]);
      }
      recentAvg /= 5;
      olderAvg /= 5;
      if (olderAvg > 0) {
        double improvement = ((recentAvg - olderAvg) / olderAvg * 100).abs();
        return '${improvement.toStringAsFixed(0)}%';
      }
    }
    return 'significantly';
  }
  
  List<String> _detectEmotionPatterns(List<String> sequence, Map<String, int> transitions) {
    List<String> patterns = [];
    
    // Detect most common transition
    if (transitions.isNotEmpty) {
      String mostCommon = transitions.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      if (transitions[mostCommon]! >= 3) {
        final parts = mostCommon.split('_to_');
        if (parts.length == 2) {
          patterns.add('🔄 You often feel ${parts[1]} after feeling ${parts[0]}');
          
          // Provide insight based on transition
          if (parts[0] == 'sad' && parts[1] == 'happy') {
            patterns.add('✅ Good recovery! You bounce back well from sadness.');
          } else if (parts[0] == 'angry' && parts[1] == 'sad') {
            patterns.add('💡 Anger often leads to sadness for you. Try calming techniques before emotions escalate.');
          } else if (parts[1] == 'happy') {
            patterns.add('✅ You have good emotional resilience!');
          }
        }
      }
    }
    
    // Detect emotional volatility
    if (sequence.length >= 5) {
      int changes = 0;
      for (int i = 0; i < sequence.length - 1; i++) {
        if (sequence[i] != sequence[i + 1]) changes++;
      }
      double volatility = changes / (sequence.length - 1);
      
      if (volatility > 0.7) {
        patterns.add('⚡ Your emotions change frequently. This might indicate stress or unstable situations.');
        patterns.add('💡 Tip: Practice grounding techniques to find emotional stability.');
      } else if (volatility < 0.3) {
        patterns.add('🎯 Your emotions are quite stable - good emotional regulation!');
      }
    }
    
    // Detect stuck in negative emotions
    if (sequence.length >= 5) {
      int negativeStreak = 0;
      for (var emotion in sequence.take(5)) {
        if (_getEmotionScore(emotion) <= 2.0) negativeStreak++;
      }
      if (negativeStreak >= 4) {
        patterns.add('⚠️ You\'ve been experiencing mostly negative emotions recently.');
        patterns.add('🆘 Strongly recommend: Talk to a mental health professional.');
      }
    }
    
    return patterns;
  }
  
  double _getEmotionScore(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return 5.0;
      case 'surprise':
        return 4.0;
      case 'neutral':
        return 3.0;
      case 'fear':
      case 'disgust':
        return 2.0;
      case 'sad':
      case 'angry':
        return 1.0;
      default:
        return 3.0;
    }
  }

  String _analyzeMoodTrend(List<QueryDocumentSnapshot> records) {
    if (records.length < 5) return 'Need more data';
    
    // Compare first 5 and last 5 records
    double recentScore = 0.0;
    double olderScore = 0.0;
    
    for (int i = 0; i < 5; i++) {
      final recentEmotion = (records[i].data() as Map<String, dynamic>)['emotion'] as String?;
      recentScore += _getEmotionScore(recentEmotion ?? 'neutral');
    }
    
    for (int i = records.length - 5; i < records.length; i++) {
      final olderEmotion = (records[i].data() as Map<String, dynamic>)['emotion'] as String?;
      olderScore += _getEmotionScore(olderEmotion ?? 'neutral');
    }
    
    double recentAvg = recentScore / 5;
    double olderAvg = olderScore / 5;
    
    if (recentAvg > olderAvg + 0.5) return 'Improving 📈';
    if (recentAvg < olderAvg - 0.5) return 'Declining 📉';
    return 'Stable ➡️';
  }

  List<String> _getEnhancedSuggestions(
    String emotion, 
    double avgScore, 
    String trend,
    Map<String, int> emotionCounts,
    List<String> emotionSequence,
    Map<String, int> transitions,
    int daysTracked,
  ) {
    List<String> suggestions = [];
    
    // PERSONALIZED INSIGHTS SECTION
    suggestions.add('📊 YOUR EMOTIONAL INSIGHTS');
    suggestions.add('');
    
    // Most important insight: mood score and trend
    if (avgScore >= 4.0) {
      suggestions.add('✨ Your mood score is ${avgScore.toStringAsFixed(1)}/5.0 - excellent!');
    } else if (avgScore >= 3.0) {
      suggestions.add('😊 Your mood score is ${avgScore.toStringAsFixed(1)}/5.0 - fairly balanced.');
    } else {
      suggestions.add('⚠️ Your mood score is ${avgScore.toStringAsFixed(1)}/5.0 - needs attention.');
    }
    
    // Trend insight
    if (trend.contains('Improving')) {
      suggestions.add('📈 Your mood is improving! Keep doing what you\'re doing.');
    } else if (trend.contains('Declining')) {
      suggestions.add('📉 Your mood is declining. Consider reaching out for support.');
    }
    
    // Critical pattern detection only
    final patterns = _detectEmotionPatterns(emotionSequence, transitions);
    if (patterns.isNotEmpty) {
      // Only show the most critical pattern (first one)
      suggestions.add(patterns.first);
    }
    
    suggestions.add('');
    suggestions.add('💪 KEY ACTIONS');
    suggestions.add('');
    
    // Add only 3-4 most important emotion-specific suggestions
    switch (emotion.toLowerCase()) {
      case 'happy':
        suggestions.addAll([
          '✓ Share your happiness with others',
          '✓ Practice gratitude for the good things',
          '✓ Help someone else feel better',
        ]);
        break;
      case 'sad':
        suggestions.addAll([
          '✓ Talk to someone you trust',
          '✓ Try engaging in an activity you enjoy',
          '✓ Practice self-compassion',
          if (avgScore < 2.5) '✓ Consider professional support',
        ]);
        break;
      case 'angry':
        suggestions.addAll([
          '✓ Take slow, deep breaths to calm down',
          '✓ Step away from the situation temporarily',
          '✓ Try physical activity like exercise',
          '✓ Communicate your feelings calmly when ready',
        ]);
        break;
      case 'fear':
        suggestions.addAll([
          '✓ Take deep breaths and ground yourself',
          '✓ Identify what is causing the fear',
          '✓ Reach out to someone for support',
          '✓ Remember past situations you overcame',
        ]);
        break;
      case 'surprise':
        suggestions.addAll([
          '✓ Take a moment to process your feelings',
          '✓ Reflect on what surprised you',
          '✓ Share your experience with others',
        ]);
        break;
      case 'disgust':
        suggestions.addAll([
          '✓ Remove yourself from the unpleasant situation',
          '✓ Focus on something positive',
          '✓ Spend time in nature',
        ]);
        break;
      case 'neutral':
      default:
        suggestions.addAll([
          '✓ Keep maintaining a healthy routine',
          '✓ Engage in meaningful interactions',
          '✓ Stay aware of your emotional state',
        ]);
        break;
    }
    
    return suggestions;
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
    final theme = Theme.of(context);
    final emotion = _dominantEmotion ?? 'unknown';
    final color = _getEmotionColor(emotion);
    final emoji = _getEmotionEmoji(emotion);

    print('🎨 Building UI - Records: $_totalRecords, Score: ${_averageMoodScore.toStringAsFixed(2)}, Trend: $_moodTrend');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 140,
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
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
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
                      Positioned(
                        left: -20,
                        bottom: -20,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.06),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.psychology_rounded, color: Colors.white, size: 36),
                              SizedBox(height: 8),
                              Text(
                                'AI Suggestions',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Personalized insights',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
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
              actions: [
                Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    onPressed: () {
                      setState(() => _loading = true);
                      _analyzeMoodAndGenerateSuggestions();
                    },
                  ),
                ),
              ],
            ),
            _buildContent(theme, emotion, color, emoji),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(ThemeData theme, String emotion, Color color, String emoji) {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Mood Statistics Card with enhanced design
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 600),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.scale(
                  scale: 0.8 + (0.2 * value),
                  child: child,
                ),
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withOpacity(0.15),
                    color.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 64),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your Dominant Emotion',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    emotion.toUpperCase(),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Statistics Row with enhanced design
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _EnhancedStatItem(
                        label: 'Records',
                        value: '$_totalRecords',
                        icon: Icons.assessment_rounded,
                        color: AppColors.primary,
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: color.withOpacity(0.2),
                      ),
                      _EnhancedStatItem(
                        label: 'Mood Score',
                        value: _averageMoodScore.toStringAsFixed(1),
                        icon: Icons.trending_up_rounded,
                        color: Colors.green,
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: color.withOpacity(0.2),
                      ),
                      _EnhancedStatItem(
                        label: 'Trend',
                        value: _moodTrend.split(' ')[0],
                        icon: Icons.insights_rounded,
                        color: Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

                  // Emotion Distribution with enhanced design
                  if (_emotionCounts.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.1),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: AppColors.appGradient,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.pie_chart_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Emotion Distribution',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          ..._emotionCounts.entries.map((entry) {
                            final percentage = (_totalRecords > 0
                                ? (entry.value / _totalRecords * 100)
                                : 0.0);
                            final emotionColor = _getEmotionColor(entry.key);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 100,
                                    child: Row(
                                      children: [
                                        Text(
                                          _getEmotionEmoji(entry.key),
                                          style: const TextStyle(fontSize: 20),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            entry.key,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        Container(
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[100],
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        FractionallySizedBox(
                                          widthFactor: percentage / 100,
                                          child: Container(
                                            height: 24,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  emotionColor,
                                                  emotionColor.withOpacity(0.7),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(12),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: emotionColor.withOpacity(0.3),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 50,
                                    child: Text(
                                      '${percentage.toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: emotionColor,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Suggestions header with enhanced design
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color,
                              color.withOpacity(0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lightbulb_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Personalized Suggestions',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Suggestions list
                  if (_suggestions != null)
                    ...() {
                      int actionItemCount = 0; // Counter for actual action items only
                      return _suggestions!.map((suggestion) {
                        // Skip empty strings (separators)
                        if (suggestion.trim().isEmpty) {
                          return const SizedBox(height: 8);
                        }
                        
                        // Only number actual action items (those starting with ✓)
                        int? displayNumber;
                        if (suggestion.startsWith('✓')) {
                          actionItemCount++;
                          displayNumber = actionItemCount;
                        }
                        
                        return _SuggestionTile(
                          suggestion: suggestion,
                          index: displayNumber,
                          emotionColor: color,
                        );
                      }).toList();
                    }(),

                  const SizedBox(height: 24),

                  // Footer message
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.blue[700],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'These suggestions are personalized based on your emotion patterns.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.blue[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'If you\'re experiencing persistent negative emotions, please consider reaching out to a mental health professional.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _EnhancedStatItem extends StatelessWidget {
  const _EnhancedStatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.2),
                color.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 24, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 24, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.index,
    required this.emotionColor,
  });

  final String suggestion;
  final int? index; // Nullable for headers and insights
  final Color emotionColor;

  @override
  Widget build(BuildContext context) {
    // Action items have numbers (start with ✓)
    final isActionItem = index != null;
    
    // Section headers - all caps text with emojis at start
    final isHeader = suggestion.contains('YOUR EMOTIONAL INSIGHTS') ||
                     suggestion.contains('PATTERNS DETECTED') ||
                     suggestion.contains('PERSONALIZED ACTION PLAN');
    
    if (isHeader) {
      // Section header styling
      return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 12),
        child: Text(
          suggestion,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
                fontSize: 17,
                letterSpacing: 0.5,
              ),
        ),
      );
    }
    
    // Insights/info items (emoji bullets, no number)
    if (!isActionItem) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          suggestion,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[700],
                height: 1.6,
                fontSize: 14,
              ),
        ),
      );
    }
    
    // Action items with numbers
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: emotionColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: emotionColor.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: emotionColor.withOpacity(0.2),
            ),
            child: Center(
              child: Text(
                index.toString(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: emotionColor,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              suggestion,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[800],
                    height: 1.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
