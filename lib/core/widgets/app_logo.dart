import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 40,
    this.borderRadius = 12,
    this.assetPath = 'assets/images/app_icon.png',
  });

  const AppLogo.white({
    super.key,
    this.size = 40,
    this.borderRadius = 12,
  })  : assetPath = 'assets/images/app_icon_white.png';

  final double size;
  final double borderRadius;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => SizedBox(
          width: size,
          height: size,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}