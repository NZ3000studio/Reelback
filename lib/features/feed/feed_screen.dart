import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('For You')),
      body: Center(
        child: Text(
          'Your feed is being prepared.',
          style: context.texts.bodyLarge?.copyWith(color: context.tokens.muted),
        ),
      ),
    );
  }
}
