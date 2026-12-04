import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/components.dart';
import '../ui/oxro_localization.dart';
import '../ui/theme.dart';

class OxroSplashScreen extends StatefulWidget {
  const OxroSplashScreen({super.key});

  @override
  State<OxroSplashScreen> createState() => _OxroSplashScreenState();
}

class _OxroSplashScreenState extends State<OxroSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  late final Animation<double> _entrance;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward();
    _entrance = CurvedAnimation(parent: _animation, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final logoSize = (screen.shortestSide * .50).clamp(124.0, 184.0).toDouble();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff012cf4), Color(0xff087ffd), Color(0xff29c5f8)],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entrance,
              builder: (context, _) {
                final t = _entrance.value;
                return Opacity(
                  opacity: (0.8 + t * 0.2).clamp(0.0, 1.0).toDouble(),
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 22),
                    child: Transform.scale(
                      scale: 0.85 + 0.15 * t,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          BrandLogo(size: logoSize),
                          const SizedBox(height: 20),
                          const OxroText(Oxro.appName,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 48),
                          const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
