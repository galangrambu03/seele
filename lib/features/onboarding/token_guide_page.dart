import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/seele_sound.dart';
import '../../core/dimensions/dimensions.dart';
import '../../core/theme/seele_colors.dart';
import '../../core/widgets/seele_ui.dart';
import 'token_guide.dart';

/// Opens the step-by-step "how to get your token" guide on top of the
/// current screen.
Future<void> showTokenGuide(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      fullscreenDialog: true,
      transitionDuration: motionOf(context, const Duration(milliseconds: 450)),
      reverseTransitionDuration: motionOf(
        context,
        const Duration(milliseconds: 300),
      ),
      pageBuilder: (context, animation, secondary) => const TokenGuidePage(),
      transitionsBuilder: (context, animation, secondary, child) {
        final eased = CurvedAnimation(parent: animation, curve: seeleEase);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(eased),
            child: child,
          ),
        );
      },
    ),
  );
}

/// One step per screen. Swipe, use the buttons, or the arrow keys.
class TokenGuidePage extends StatefulWidget {
  const TokenGuidePage({super.key});

  @override
  State<TokenGuidePage> createState() => _TokenGuidePageState();
}

class _TokenGuidePageState extends State<TokenGuidePage> {
  final _controller = PageController();
  int _index = 0;

  static const _steps = kTokenGuideSteps;

  bool get _isLast => _index == _steps.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int page) {
    _controller.animateToPage(
      page,
      duration: motionOf(context, const Duration(milliseconds: 450)),
      curve: seeleEase,
    );
  }

  void _next() {
    if (_isLast) {
      Navigator.of(context).maybePop();
    } else {
      _go(_index + 1);
    }
  }

  void _back() {
    if (_index > 0) _go(_index - 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          if (!_isLast) _next();
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _back,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: c.background,
          body: SeeleBackdrop(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.sm,
                          0,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Cara ambil token', style: text.titleLarge),
                                  Text(
                                    'Langkah ${_index + 1} dari ${_steps.length}',
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup',
                              icon: Icon(Icons.close_rounded, color: c.muted),
                              onPressed: () {
                                SeeleSound.play(SeeleSfx.click);
                                Navigator.of(context).maybePop();
                              },
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _controller,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _steps.length,
                          onPageChanged: (i) {
                            SeeleSound.play(SeeleSfx.tab);
                            setState(() => _index = i);
                          },
                          itemBuilder: (context, i) => _StepPage(
                            step: _steps[i],
                            number: i + 1,
                          ),
                        ),
                      ),
                      _buildDots(c),
                      const SizedBox(height: AppSpacing.md),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: SeeleButton(
                                label: 'Kembali',
                                icon: Icons.arrow_back_rounded,
                                kind: SeeleButtonKind.quiet,
                                // The page change plays its own sound.
                                sound: null,
                                onPressed: _index == 0 ? null : _back,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.compact),
                            Expanded(
                              flex: 2,
                              child: SeeleButton(
                                label: _isLast ? 'Selesai' : 'Lanjut',
                                icon: _isLast
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                sound: _isLast ? SeeleSfx.success : null,
                                onPressed: _next,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDots(SeeleColors c) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _steps.length; i++)
          AnimatedContainer(
            duration: motionOf(context, AppMotion.base),
            curve: seeleEase,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _index ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == _index ? c.accent : c.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

class _StepPage extends StatelessWidget {
  final GuideStep step;
  final int number;

  const _StepPage({required this.step, required this.number});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GuideImage(path: step.image, number: number),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: c.accentSoft,
                  shape: squircle(10),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(child: Text(step.title, style: text.headlineSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          Text(
            step.body,
            style: text.bodyMedium?.copyWith(fontSize: 16, height: 1.5),
          ),
          if (step.warning != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.compact),
              decoration: ShapeDecoration(
                color: c.danger.withValues(alpha: 0.1),
                shape: squircle(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 22, color: c.danger),
                  const SizedBox(width: AppSpacing.compact),
                  Expanded(
                    child: Text(
                      step.warning!,
                      style: text.bodyMedium?.copyWith(
                        color: c.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The step's screenshot. Tap to zoom. A missing file shows a placeholder
/// that names the file to add.
class _GuideImage extends StatelessWidget {
  final String? path;
  final int number;

  const _GuideImage({required this.path, required this.number});

  void _zoom(BuildContext context, String path) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(),
        child: SizedBox.expand(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 6,
                  child: Center(
                    child: Image.asset(path, fit: BoxFit.contain),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: SafeArea(
                  child: IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;
    final file = path ?? 'assets/guide/step_$number.png';

    final placeholder = Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, size: 36, color: c.muted),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Gambar langkah $number belum ada',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: 2),
            Text(file, textAlign: TextAlign.center, style: seeleMono),
          ],
        ),
      ),
    );

    return ClipPath(
      clipper: ShapeBorderClipper(shape: squircle(20)),
      child: ColoredBox(
        color: c.sunken,
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: path == null
              ? placeholder
              : Image.asset(
                  path!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => placeholder,
                  frameBuilder: (context, child, frame, wasSync) {
                    if (frame == null && !wasSync) {
                      return const SizedBox.shrink();
                    }
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _zoom(context, path!),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          child,
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.45),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.zoom_in_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
