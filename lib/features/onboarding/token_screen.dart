import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../state/auth.dart';

/// First-launch gate: paste and validate the TMDB Read Access Token.
class TokenScreen extends ConsumerStatefulWidget {
  const TokenScreen({super.key, this.isSettingsReplace = false});

  /// When true, the screen was opened from Settings to replace an existing token.
  final bool isSettingsReplace;

  @override
  ConsumerState<TokenScreen> createState() => _TokenScreenState();
}

class _TokenScreenState extends ConsumerState<TokenScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _obscure = true;
  bool _validating = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      setState(() => _error = 'Your clipboard is empty.');
      return;
    }
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_validating) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _validating = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .validateAndSave(_controller.text);
      if (!mounted) return;
      if (widget.isSettingsReplace) {
        Navigator.of(context).pop();
      }
    } on TmdbException catch (error) {
      if (!mounted) return;
      setState(() {
        _validating = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validating = false;
        _error = 'Something went wrong while validating the token.';
      });
    }
  }

  Future<void> _openTmdbSettings() async {
    final uri = Uri.parse('https://www.themoviedb.org/settings/api');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open themoviedb.org/settings/api in your browser.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = context.texts;

    return Scaffold(
      body: ReelbackAmbient(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (widget.isSettingsReplace)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    const Center(child: ReelbackMark(size: 68)),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Reelback',
                      textAlign: TextAlign.center,
                      style: text.displaySmall?.copyWith(letterSpacing: -0.8),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Every movie and show you’ve ever watched,\nin one place.',
                      textAlign: TextAlign.center,
                      style: text.bodyLarge?.copyWith(color: tokens.muted),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: tokens.surfaceRaised.withValues(alpha: 0.86),
                        borderRadius: AppRadius.rLg,
                        border: Border.all(color: tokens.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text('Connect TMDB', style: text.titleLarge),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Reelback uses TMDB’s free movie database to find '
                            'films and shows. Your token stays only on this phone.',
                            style: text.bodyMedium?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _StepRow(
                            number: 1,
                            text: 'Open themoviedb.org → Settings → API',
                          ),
                          const _StepRow(
                            number: 2,
                            text:
                                'Copy the “API Read Access Token” (not the API Key)',
                          ),
                          const _StepRow(
                            number: 3,
                            text:
                                'Paste it below — it is validated before saving',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            key: const Key('token-field'),
                            controller: _controller,
                            focusNode: _focusNode,
                            obscureText: _obscure,
                            autocorrect: false,
                            enableSuggestions: false,
                            keyboardType: TextInputType.visiblePassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            onChanged: (_) {
                              if (_error != null) setState(() => _error = null);
                            },
                            style: text.bodyMedium?.copyWith(
                              fontFamily: 'monospace',
                              letterSpacing: 0.2,
                            ),
                            decoration: InputDecoration(
                              labelText: 'TMDB Read Access Token',
                              hintText: 'eyJhbGciOiJIUzI1NiJ9…',
                              prefixIcon: const Icon(Icons.key_rounded),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  IconButton(
                                    tooltip: 'Paste from clipboard',
                                    onPressed: _paste,
                                    icon: const Icon(
                                      Icons.content_paste_rounded,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: _obscure
                                        ? 'Show token'
                                        : 'Hide token',
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_error != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              key: const Key('token-error'),
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: tokens.danger.withValues(alpha: 0.12),
                                borderRadius: AppRadius.rSm,
                                border: Border.all(
                                  color: tokens.danger.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: tokens.danger,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: text.bodySmall?.copyWith(
                                        color: tokens.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          FilledButton(
                            key: const Key('token-submit'),
                            onPressed: _validating ? null : _submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: _validating
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  )
                                : const Text('Validate & continue'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton.icon(
                            onPressed: _openTmdbSettings,
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Get a Read Access Token on TMDB',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: tokens.muted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            'Stored in this device’s secure storage only.',
                            style: text.bodySmall?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = context.texts.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.surfaceRaised,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.outline),
            ),
            child: Text(
              '$number',
              style: context.texts.labelSmall?.copyWith(
                color: tokens.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
