import 'package:material_ui/material_ui.dart';

import '../../core/dimensions/dimensions.dart';
import '../../core/theme/seele_colors.dart';
import '../../core/widgets/seele_companion.dart';
import '../../core/widgets/seele_ui.dart';
import 'token_guide.dart';

/// Opens the intro on top of the current screen, e.g. to replay it.
Future<void> showOnboarding(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      fullscreenDialog: true,
      transitionDuration: motionOf(context, const Duration(milliseconds: 450)),
      reverseTransitionDuration: motionOf(
        context,
        const Duration(milliseconds: 300),
      ),
      pageBuilder: (context, animation, secondary) =>
          OnboardingPage(onDone: () => Navigator.of(context).pop()),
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

class _Slide {
  final String title;
  final String body;
  final SeeleMood mood;

  const _Slide(this.title, this.body, this.mood);
}

const _slides = [
  _Slide(
    'Meet Seele',
    'She keeps an eye on your Discord quests and finishes them for you while '
        'you do something else.',
    SeeleMood.idle,
  ),
  _Slide(
    'How it works',
    'Three steps, and Seele handles the rest.',
    SeeleMood.work,
  ),
  _Slide(
    'Connect your account',
    'Seele needs your Discord token to see and run your quests.',
    SeeleMood.idle,
  ),
  _Slide(
    'Before you start',
    'Automating quests goes against Discord\'s terms and can get an account '
        'banned. Use an account you can afford to risk.',
    SeeleMood.done,
  ),
];

/// First-run introduction: four swipeable pages with a parallax mascot.
class OnboardingPage extends StatefulWidget {
  final VoidCallback onDone;

  const OnboardingPage({super.key, required this.onDone});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      widget.onDone();
      return;
    }
    _controller.nextPage(
      duration: motionOf(context, const Duration(milliseconds: 550)),
      curve: seeleEase,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.seele;

    return Scaffold(
      backgroundColor: c.background,
      body: SeeleBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: motionOf(context, AppMotion.fast),
                      child: TextButton(
                        onPressed: _isLast ? null : widget.onDone,
                        child: const Text('Skip'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _slides.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) => _buildSlide(context, i),
                    ),
                  ),
                  _buildDots(c),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: SeeleButton(
                        label: _isLast ? 'Get started' : 'Continue',
                        icon: _isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        onPressed: _next,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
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
        for (var i = 0; i < _slides.length; i++)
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

  Widget _buildSlide(BuildContext context, int i) {
    final text = Theme.of(context).textTheme;
    final slide = _slides[i];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final page = _controller.hasClients &&
                _controller.position.haveDimensions
            ? (_controller.page ?? _index.toDouble())
            : _index.toDouble();
        final delta = (i - page).clamp(-1.0, 1.0).toDouble();
        final visible = 1 - delta.abs();

        return Opacity(
          opacity: visible.clamp(0.0, 1.0).toDouble(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The mascot lags behind the page for a parallax feel.
                Transform.translate(
                  offset: Offset(delta * 90, 0),
                  child: SeeleCompanion(
                    size: 200,
                    mood: slide.mood,
                    loop: i == _index,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.compact),
                Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(fontSize: 16),
                ),
                const SizedBox(height: AppSpacing.lg),
                Transform.translate(
                  offset: Offset(delta * 40, 0),
                  child: _extra(context, i),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _extra(BuildContext context, int i) {
    if (i == 1) {
      return const _StepList(
        items: [
          (
            Icons.sync_rounded,
            'Sync',
            'Pull your latest quests from Discord.',
          ),
          (
            Icons.play_arrow_rounded,
            'Start',
            'Seele works through them in the background.',
          ),
          (
            Icons.card_giftcard_rounded,
            'Collect',
            'Orbs and rewards land in your account.',
          ),
        ],
      );
    }
    if (i == 2) {
      return _StepList(
        items: [
          for (var n = 0; n < kTokenGuideSteps.length; n++)
            (
              null,
              kTokenGuideSteps[n].title,
              kTokenGuideSteps[n].body,
            ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

/// Grouped list of steps. A null icon shows the step number instead.
class _StepList extends StatelessWidget {
  final List<(IconData?, String, String)> items;

  const _StepList({required this.items});

  @override
  Widget build(BuildContext context) {
    final c = context.seele;
    final text = Theme.of(context).textTheme;

    return SeelePanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 64),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.compact,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: ShapeDecoration(
                      color: c.accentSoft,
                      shape: squircle(10),
                    ),
                    child: items[i].$1 != null
                        ? Icon(items[i].$1, size: 20, color: c.accent)
                        : Center(
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: c.accent,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: AppSpacing.compact),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(items[i].$2, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(items[i].$3, style: text.bodySmall),
                      ],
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
