import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: Center(
        child: Text(
          'Your movie memory is being prepared.',
          style: context.texts.bodyLarge?.copyWith(color: context.tokens.muted),
        ),
      ),
    );
  }
}
