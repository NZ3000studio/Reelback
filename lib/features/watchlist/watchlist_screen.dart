import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Watchlist')),
      body: Center(
        child: Text(
          'Your watchlist is being prepared.',
          style: context.texts.bodyLarge?.copyWith(color: context.tokens.muted),
        ),
      ),
    );
  }
}
