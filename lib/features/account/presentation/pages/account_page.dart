import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/seele_sound.dart';
import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/session/account_session.dart';
import '../../../../core/theme/seele_colors.dart';
import '../../../../core/widgets/animated_content.dart';
import '../../../../core/widgets/seele_extras.dart';
import '../../../../core/widgets/seele_ui.dart';
import '../../../onboarding/token_guide_page.dart';
import '../../domain/entities/account_info.dart';

class AccountPage extends StatefulWidget {
  final AccountSession accountSession;

  /// Opens the intro again. The Help row is hidden without it.
  final VoidCallback? onReplayIntro;

  const AccountPage({
    super.key,
    required this.accountSession,
    this.onReplayIntro,
  });

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _tokenController = TextEditingController();

  bool _obscure = true;

  AccountSession get _session => widget.accountSession;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final token = _tokenController.text.trim();

    await _session.connect(token);

    if (!mounted) return;

    if (_session.isConnected) {
      _tokenController.clear();
    }
  }

  Future<void> _disconnect() async {
    await _session.disconnect();

    if (!mounted) return;

    _tokenController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = _session.isConnected;
    final isConnecting = _session.isConnecting;
    final info = _session.accountInfo;
    final error = _session.errorMessage;
    final text = Theme.of(context).textTheme;
    final c = context.seele;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CollapsingPage(
        title: 'Account',
        maxWidth: 560,
        trailing: const ThemeToggleButton(),
        children: [
          if (isConnected && info != null) ...[
            Entrance(index: 1, child: _buildProfile(info)),
            const SizedBox(height: AppSpacing.md),
            SeeleButton(
              label: 'Disconnect',
              icon: Icons.link_off_rounded,
              kind: SeeleButtonKind.danger,
              onPressed: _disconnect,
            ),
          ] else
            Entrance(
              index: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: SectionLabel('Discord token'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cara ambil token',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.info_outline_rounded,
                          size: 22,
                          color: c.accent,
                        ),
                        onPressed: () {
                          SeeleSound.play(SeeleSfx.click);
                          showTokenGuide(context);
                        },
                      ),
                    ],
                  ),
                  SeelePanel(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: TextField(
                      controller: _tokenController,
                      obscureText: _obscure,
                      enabled: !isConnecting,
                      decoration: InputDecoration(
                        hintText: 'Paste your token here',
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Show token' : 'Hide token',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: c.muted,
                          ),
                          onPressed: isConnecting
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      AppSpacing.sm,
                      16,
                      0,
                    ),
                    child: Text(
                      'Your token is checked with Discord and stored on this '
                      'device. Never share it. Automating quests breaks '
                      "Discord's terms and can get your account banned.",
                      style: text.bodySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SeeleButton(
                    label: isConnecting ? 'Verifying...' : 'Connect',
                    icon: Icons.link_rounded,
                    onPressed: isConnecting ? null : _connect,
                  ),
                  if (error != null && !isConnecting) ...[
                    const SizedBox(height: AppSpacing.compact),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: c.danger),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel('Preferences'),
          SeelePanel(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: ShapeDecoration(
                    color: c.accent,
                    shape: squircle(8),
                  ),
                  child: const Icon(
                    Icons.volume_up_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: AppSpacing.compact),
                Expanded(child: Text('Sound effects', style: text.bodyLarge)),
                ValueListenableBuilder<bool>(
                  valueListenable: SeeleSound.enabled,
                  builder: (context, on, _) => Switch(
                    value: on,
                    onChanged: (value) async {
                      await SeeleSound.setEnabled(value);
                      if (value) SeeleSound.play(SeeleSfx.click);
                    },
                  ),
                ),
              ],
            ),
          ),
          if (widget.onReplayIntro != null) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel('Help'),
            SeelePanel(
              padding: EdgeInsets.zero,
              child: InkWell(
                onTap: widget.onReplayIntro,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.compact,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: ShapeDecoration(
                          color: c.accent,
                          shape: squircle(8),
                        ),
                        child: const Icon(
                          Icons.play_circle_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Text('Replay intro', style: text.bodyLarge),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: c.muted.withValues(alpha: 0.6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfile(AccountInfo info) {
    final text = Theme.of(context).textTheme;
    final c = context.seele;
    final avatar = info.avatarUrl;
    final name = info.effectiveDisplayName;

    return SeelePanel(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: c.accentSoft,
            backgroundImage: avatar != null ? NetworkImage(avatar) : null,
            child: avatar != null
                ? null
                : Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: text.titleLarge,
                  ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: text.titleLarge),
                if (info.displayName != null)
                  Text('@${info.username}', style: text.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  'ID ${info.userId}',
                  style: seeleMono.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, color: c.success, size: 24),
        ],
      ),
    );
  }
}
