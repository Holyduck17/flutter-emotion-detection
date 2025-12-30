import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'picture_capture_page.dart';
import 'emotion_record_page.dart';
import 'suggestion_page.dart';
import 'my_patients_page.dart';
import 'analysis_page.dart';
import 'settings_page.dart';
import 'login_page.dart';
import '../constants/app_colors.dart';
import '../constants/roles.dart';
import '../widgets/ui_components.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  String? _displayName;
  String? _email;
  String? _username;
  UserRole? _userRole;
  final _authService = FirebaseAuthService();
  final _firestoreService = FirestoreService();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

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
    _loadUserData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final currentUser = _authService.currentUser;
    
    if (currentUser != null) {
      try {
        final userProfile = await _authService.getUserProfile(currentUser.uid);
        
        if (mounted) {
          if (userProfile != null && userProfile.isNotEmpty) {
            final name = userProfile['fullName'] as String?;
            final roleStr = userProfile['role'] as String?;
            
            UserRole? role;
            if (roleStr != null) {
              role = UserRole.values.firstWhere(
                (r) => r.toString().split('.').last == roleStr,
                orElse: () => UserRole.patient,
              );
            }

            setState(() {
              _displayName = (name?.isNotEmpty == true) ? name : currentUser.email;
              _email = currentUser.email;
              _username = currentUser.email ?? '';
              _userRole = role ?? UserRole.patient;
            });
            _animationController.forward();
          } else {
            // Fallback if profile is empty or null
            setState(() {
              _displayName = currentUser.email;
              _email = currentUser.email;
              _username = currentUser.email ?? '';
              _userRole = UserRole.patient;
            });
          }
        }
      } catch (e) {
        print('Error loading user data: $e');
        if (mounted) {
          setState(() {
            _displayName = currentUser.email;
            _email = currentUser.email;
            _username = currentUser.email ?? '';
            _userRole = UserRole.patient;
          });
        }
      }
    }
  }

  bool _isPatient() => _userRole == UserRole.patient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 180,
              floating: false,
              pinned: true,
              elevation: 0,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  children: [
                    // Gradient background
                    Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.appGradient,
                      ),
                    ),
                    // Decorative circles
                    Positioned(
                      top: -40,
                      right: -30,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -20,
                      left: -20,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.08),
                        ),
                      ),
                    ),
                    // Content
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 20, right: 16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: const BrandLogo(size: 44, wordmarkSize: 15),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome Back! 👋',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _displayName ?? 'User',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 28,
                                  ),
                                ),
                                if (_userRole != null)
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.4),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _userRole == UserRole.patient
                                              ? Icons.favorite_rounded
                                              : Icons.medical_services_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _userRole!.label,
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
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
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 24,
                            decoration: BoxDecoration(
                              gradient: AppColors.appGradient,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Quick Access',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: _isPatient()
                            ? _buildPatientFeatures(context, theme)
                            : _buildPsychiatristFeatures(context, theme),
                      ),
                      const SizedBox(height: 32),
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 24,
                          decoration: BoxDecoration(
                            gradient: AppColors.appGradient,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Account Info',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.1),
                            AppColors.primaryLight.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.2),
                          width: 1.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _EnhancedStatRow(
                            icon: Icons.person_rounded,
                            label: 'Role',
                            value: _userRole?.label ?? 'Unknown',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF9D8DFF)],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _EnhancedStatRow(
                            icon: Icons.email_rounded,
                            label: 'Email',
                            value: _email ?? 'Not set',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF42A5F5), Color(0xFF1E88E5)],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _EnhancedStatRow(
                            icon: Icons.check_circle_rounded,
                            label: 'Status',
                            value: 'Active',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF66BB6A), Color(0xFF43A047)],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientFeatures(BuildContext context, ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        // 1. Emotion Detection
        FeatureTile(
          icon: Icons.videocam,
          label: 'Emotion\nDetection',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PictureCapturePage(username: _username),
            ),
          ),
        ),
        // 2. Check My Record
        FeatureTile(
          icon: Icons.history,
          label: 'My\nRecords',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EmotionRecordPage(username: _username),
            ),
          ),
        ),
        // 3. Suggestion
        FeatureTile(
          icon: Icons.lightbulb,
          label: 'Suggestions',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SuggestionPage(username: _username),
            ),
          ),
        ),
        // 4. Preference
        FeatureTile(
          icon: Icons.tune,
          label: 'Preferences',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ),
        ),
      ],
    );
  }

  Widget _buildPsychiatristFeatures(BuildContext context, ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        // 1. Emotion Detection (for self-testing)
        FeatureTile(
          icon: Icons.videocam,
          label: 'Emotion\nDetection',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PictureCapturePage(username: _username),
            ),
          ),
        ),
        // 2. My Patients
        FeatureTile(
          icon: Icons.people,
          label: 'My\nPatients',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MyPatientsPage()),
          ),
        ),
        // 3. Analysis
        FeatureTile(
          icon: Icons.analytics,
          label: 'Analysis',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AnalysisPage()),
          ),
        ),
        // 4. Preference
        FeatureTile(
          icon: Icons.tune,
          label: 'Preferences',
          size: 145,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
      ],
    );
  }
}

class _EnhancedStatRow extends StatelessWidget {
  const _EnhancedStatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
  });
  
  final IconData icon;
  final String label;
  final String value;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: gradient.colors.first.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

