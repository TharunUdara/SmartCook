import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/smartcook_brand_mark.dart';

/// Branded SmartCook splash screen displayed while Firebase initializes.
/// Uses the updated dark culinary theme, official logo, and wordmark with a
/// subtle entrance animation and zero artificial delay.
class SmartCookSplashScreen extends StatefulWidget {
  const SmartCookSplashScreen({super.key});

  @override
  State<SmartCookSplashScreen> createState() => _SmartCookSplashScreenState();
}

class _SmartCookSplashScreenState extends State<SmartCookSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle ambient radial glow inspired by the coral-orange theme.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.75,
                colors: [
                  AppColors.primary.withValues(alpha: 0.12),
                  AppColors.background,
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SmartCookLogoMark(
                        size: 108,
                        showBadge: true,
                        badgeRadius: 28,
                      ),
                      SizedBox(height: 20),
                      SmartCookWordmark(
                        fontSize: 30,
                        letterSpacing: -0.6,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
