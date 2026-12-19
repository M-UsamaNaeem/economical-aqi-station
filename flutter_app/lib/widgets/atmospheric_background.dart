import 'package:flutter/material.dart';
import '../core/utils/aqi_helper.dart';

class AtmosphericBackground extends StatelessWidget {
  final int aqi;
  final Widget child;

  const AtmosphericBackground({
    super.key,
    required this.aqi,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AqiHelper.getSkyGradient(aqi);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          // Soft atmospheric mist/cloud glow orbs matching the hazy sky look
          Positioned(
            top: -60,
            right: -50,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.22),
                    Colors.white.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 150,
            left: -80,
            child: Container(
              width: 280,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.15),
                    Colors.white.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
