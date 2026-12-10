import 'dart:async';

import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'core/audio/seele_sound.dart';
import 'core/theme/app_theme.dart';
import 'core/session/account_session.dart';
import 'core/widgets/seele_ui.dart';
import 'core/widgets/slash_reveal.dart';
import 'core/widgets/splash_screen.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/onboarding/onboarding_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pre-loads the glass shaders so the first frame is never blank.
  await LiquidGlassWidgets.initialize();

  // Builds the sound effects in the background so the first tap is instant.
  SeeleSound.warmUp();

  runApp(
    LiquidGlassWidgets.wrap(
      // Glass follows the app's own light/dark choice, not the OS one.
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const DiscordQuestApp(),
    ),
  );
}

/// splash: the opening screen is up.
/// slash: the scythe cut is playing, the screen underneath is showing.
/// done: the splash is gone.
enum _Phase { splash, slash, done }

class DiscordQuestApp extends StatefulWidget {
  const DiscordQuestApp({super.key});

  @override
  State<DiscordQuestApp> createState() => _DiscordQuestAppState();
}

class _DiscordQuestAppState extends State<DiscordQuestApp>
    with SingleTickerProviderStateMixin {
  /// Startup is capped here, so a dead network can never trap the splash.
  static const _failSafe = Duration(seconds: 8);

  /// How long the screen underneath gets to build and warm its glass shaders
  /// while the splash still covers it, before the cut.
  static const _settle = Duration(milliseconds: 220);

  late final AccountSession _accountSession;
  late final AnimationController _slash = AnimationController(
    vsync: this,
    duration: SlashReveal.duration,
  );

  _Phase _phase = _Phase.splash;
  bool _blockInputDuringSplashTransition = true;

  /// The dashboard (or the intro, for a first launch) is built underneath the
  /// splash from the moment startup is ready, so it is complete when revealed.
  bool _underMounted = false;
  bool _leaving = false;

  /// Assume seen until storage says otherwise, so a failed or slow read
  /// never traps a returning user in the intro.
  bool _introDone = true;

  /// Real startup progress shown on the splash, 0 to 1.
  final ValueNotifier<double> _bootProgress = ValueNotifier<double>(0);
  final Completer<void> _imagesWarmed = Completer<void>();
  Timer? _failSafeTimer;
  bool _warmStarted = false;
  bool _animationDone = false;
  bool _bootDone = false;

  @override
  void initState() {
    super.initState();

    _accountSession = AccountSession();

    _failSafeTimer = Timer(_failSafe, () => unawaited(_leaveSplash()));
    _boot();
  }

  /// The three things the app waits for before showing itself. Each one
  /// counts toward the splash bar when it finishes, whether it worked or
  /// not, since none of them should be able to block the app for good.
  Future<void> _boot() async {
    var finished = 0;
    const total = 3;

    Future<void> step(Future<void> Function() work) async {
      try {
        await work();
      } catch (_) {
        // A failed step still lets the app open with its safe defaults.
      } finally {
        finished++;
        if (mounted) _bootProgress.value = finished / total;
      }
    }

    await Future.wait([
      step(() async {
        _introDone = await OnboardingStore.introDone().timeout(
          const Duration(seconds: 2),
        );
      }),
      step(
        () => _accountSession.restoreSession().timeout(
          const Duration(seconds: 5),
        ),
      ),
      step(() => _imagesWarmed.future.timeout(const Duration(seconds: 3))),
    ]);

    _bootDone = true;
    _tryLeave();
  }

  /// Decodes Seele's artwork ahead of time so the dashboard and intro do
  /// not hitch the first time they draw her. Needs a context, so it starts
  /// from the first frame.
  void _warmImages(BuildContext context) {
    if (_warmStarted) return;
    _warmStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await Future.wait([
          for (final mood in const ['idle', 'work', 'done'])
            precacheImage(
              AssetImage('assets/images/seele_$mood.webp'),
              context,
            ),
        ]);
      } catch (_) {
        // Missing art is not worth holding the app back.
      } finally {
        if (!_imagesWarmed.isCompleted) _imagesWarmed.complete();
      }
    });
  }

  void _onSplashAnimationDone() {
    _animationDone = true;
    _tryLeave();
  }

  /// Leaves only when both the animation has played and startup has really
  /// finished, so the splash never shows "done" while still working.
  void _tryLeave() {
    if (_animationDone && _bootDone) unawaited(_leaveSplash());
  }

  Future<void> _leaveSplash() async {
    if (!mounted || _leaving || _phase != _Phase.splash) return;
    _leaving = true;
    _failSafeTimer?.cancel();

    // Build what lies underneath first, hidden behind the still-opaque splash.
    setState(() => _underMounted = true);

    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _phase = _Phase.done;
        _blockInputDuringSplashTransition = false;
      });
      return;
    }

    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(_settle);
    if (!mounted) return;

    setState(() => _phase = _Phase.slash);

    // The whoosh is built to land its hit exactly at SlashReveal.impactAt.
    SeeleSound.play(SeeleSfx.slash);

    // The thud lands with the blade, not when the animation starts.
    var struck = false;
    void onTick() {
      if (!struck && _slash.value >= SlashReveal.impactAt) {
        struck = true;
        HapticFeedback.heavyImpact();
      }
    }

    _slash.addListener(onTick);
    await _slash.forward(from: 0);
    _slash.removeListener(onTick);
    if (!mounted) return;

    setState(() {
      _phase = _Phase.done;
      _blockInputDuringSplashTransition = false;
    });
  }

  void _finishIntro() {
    OnboardingStore.setIntroDone();
    setState(() => _introDone = true);
  }

  @override
  void dispose() {
    _failSafeTimer?.cancel();
    _slash.dispose();
    _bootProgress.dispose();
    _accountSession.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'SEELE',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: mode,
        // Glass widgets bring no Material of their own; this keeps Text clean.
        builder: (context, child) =>
            Material(type: MaterialType.transparency, child: child!),
        home: Builder(
          builder: (context) {
            _warmImages(context);
            return Stack(
              fit: StackFit.expand,
              children: [
                if (_underMounted)
                  AnimatedSwitcher(
                    key: const ValueKey('under'),
                    duration: motionOf(
                      context,
                      const Duration(milliseconds: 650),
                    ),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: _introDone
                        ? DashboardPage(
                            key: const ValueKey('app'),
                            accountSession: _accountSession,
                          )
                        : OnboardingPage(
                            key: const ValueKey('intro'),
                            onDone: _finishIntro,
                          ),
                  ),
                if (_phase == _Phase.splash)
                  SplashScreen(
                    key: const ValueKey('splash'),
                    progress: _bootProgress,
                    onAnimationDone: _onSplashAnimationDone,
                  )
                else if (_phase == _Phase.slash)
                  SlashReveal(
                    key: const ValueKey('slash'),
                    animation: _slash,
                    builder: (_) =>
                        SplashScreen(frozen: true, progress: _bootProgress),
                  ),
                // Keep what is underneath completely inert until the splash
                // has actually gone. While the splash itself is up it takes
                // the taps, so no barrier is needed.
                if (_blockInputDuringSplashTransition &&
                    _phase != _Phase.splash)
                  const ModalBarrier(color: Colors.transparent),
              ],
            );
          },
        ),
      ),
    );
  }
}
