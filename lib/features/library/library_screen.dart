import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: Center(
        child: Text(
          'Your library is being prepared.',
          style: context.texts.bodyLarge?.copyWith(color: context.tokens.muted),
        ),
      ),
    );
  }
}
