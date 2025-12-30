import 'package:flutter/material.dart';
import 'login_form_page.dart';
import 'role_selection_page.dart';
import '../constants/app_colors.dart';
import '../widgets/ui_components.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.appGradient,
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Animated decorative circles
              Positioned(
                top: -60,
                right: -30,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1500),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: _DecorCircle(size: 170, color: Colors.white.withOpacity(0.12)),
                    );
                  },
                ),
              ),
              Positioned(
                bottom: -60,
                left: -40,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1800),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: _DecorCircle(size: 260, color: Colors.white.withOpacity(0.08)),
                    );
                  },
                ),
              ),
              // Additional floating elements for depth
              Positioned(
                top: 150,
                left: 30,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 2000),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value * 0.15,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                bottom: 200,
                right: 40,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 2200),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value * 0.1,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    );
                  },
                ),
              ),
              FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(height: 70),
                        // Enhanced Logo with pulse animation
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.8, end: 1.0),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.elasticOut,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withOpacity(0.3),
                                      blurRadius: 30,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: const BrandLogo(
                                  size: 110,
                                  showWordmark: false,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 35),
                        // Welcome Text with enhanced styling
                        Text(
                          'Welcome Back',
                          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                        ),
                        const SizedBox(height: 8),
                        // Subtitle with gradient text effect
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [
                              Colors.white,
                              Colors.white.withOpacity(0.8),
                            ],
                          ).createShader(bounds),
                          child: Text(
                            'to Heartfelt',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.5,
                                ),
                          ),
                        ),
                        const SizedBox(height: 50),
                        // Enhanced Login Button with shadow
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: _EnhancedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => LoginFormPage(),
                              ),
                            ),
                            text: 'Login',
                            isPrimary: true,
                          ),
                        ),
                        const SizedBox(height: 18),
                        // Enhanced Create Account Button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: _EnhancedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => RoleSelectionPage(),
                              ),
                            ),
                            text: 'Create Account',
                            isPrimary: false,
                          ),
                        ),
                        const SizedBox(height: 60),
                        // Enhanced Features Section
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 32),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Why Heartfelt?',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 22,
                                    ),
                              ),
                              const SizedBox(height: 24),
                              _FeatureItem(
                                icon: Icons.psychology_outlined,
                                title: 'AI-Powered Detection',
                                description: 'Real-time emotion recognition',
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4FC3F7), Color(0xFF29B6F6)],
                                ),
                              ),
                              const SizedBox(height: 16),
                              _FeatureItem(
                                icon: Icons.insights,
                                title: 'Smart Analytics',
                                description: 'Track emotional patterns',
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF66BB6A), Color(0xFF43A047)],
                                ),
                              ),
                              const SizedBox(height: 16),
                              _FeatureItem(
                                icon: Icons.shield_outlined,
                                title: 'Secure & Private',
                                description: 'Your data is protected',
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFEF5350), Color(0xFFE53935)],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Enhanced Button Widget
class _EnhancedButton extends StatefulWidget {
  const _EnhancedButton({
    required this.onPressed,
    required this.text,
    required this.isPrimary,
  });

  final VoidCallback onPressed;
  final String text;
  final bool isPrimary;

  @override
  State<_EnhancedButton> createState() => _EnhancedButtonState();
}

class _EnhancedButtonState extends State<_EnhancedButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        transform: Matrix4.identity()..scale(_isPressed ? 0.95 : 1.0),
        child: Container(
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            color: widget.isPrimary ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: widget.isPrimary 
                ? null 
                : Border.all(color: Colors.white, width: 2.5),
            boxShadow: widget.isPrimary ? [
              BoxShadow(
                color: Colors.white.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ] : null,
          ),
          child: Center(
            child: Text(
              widget.text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: widget.isPrimary ? const Color(0xFF6C63FF) : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

// Feature Item Widget
class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
  });

  final IconData icon;
  final String title;
  final String description;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: gradient.colors.first.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
