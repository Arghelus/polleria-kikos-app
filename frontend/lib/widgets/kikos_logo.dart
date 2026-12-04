import 'package:flutter/material.dart';

class KikosLogo extends StatelessWidget {
  const KikosLogo({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/kikos_logo.png',
      width: compact ? 70 : 155,
      height: compact ? 42 : 88,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
