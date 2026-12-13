import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../screens/log_page.dart';
import '../services/remote_player.dart';
import '../services/settings_service.dart';
import '../services/spotify_remote.dart';
import '../services/ytmusic_app_remote.dart';
import '../theme/kawaii_theme.dart';
import 'common.dart';

/// Ajustes › "Tocar músicas online por": direto, Spotify ou YouTube Music.
/// Só aparece onde há apps oficiais para usar (Android).
class PlayViaPanel extends StatefulWidget {
  const PlayViaPanel({super.key});

  @override
  State<PlayViaPanel> createState() => _PlayViaPanelState();
}

class _PlayViaPanelState extends State<PlayViaPanel>
    with WidgetsBindingObserver {
  late final TextEditingController _clientId;

  /// A permissão do YouTube Music (null: ainda vendo).
  bool? _access;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clientId = TextEditingController(
      text: context.read<SettingsService>().spotifyClientId,
    );
    _checkAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clientId.dispose();
    super.dispose();
  }

  // Voltou da tela de permissão do Android: confere de novo.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkAccess();
  }

  YtMusicAppRemote? get _yt {
    final r = context.read<Map<PlayVia, RemotePlayer>>()[PlayVia.youtubeMusic];
    return r is YtMusicAppRemote ? r : null;
  }

  Future<void> _checkAccess() async {
    final yt = _yt;
    if (yt == null) return;
    bool ok;
    try {
      ok = await yt.hasAccess();
    } catch (_) {
      ok = false;
    }
    if (mounted) setState(() => _access = ok);
  }

  @override
  Widget build(BuildContext context) {
    final remotes = context.watch<Map<PlayVia, RemotePlayer>>();
    if (remotes.isEmpty) return const SizedBox.shrink();
    final p = context.kp;
    final settings = context.watch<SettingsService>();
    final via = settings.playVia;
    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(text, style: kStyle(13.5, weight: 700, color: p.muted)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.tr('Tocar músicas online por')),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KawaiiChip(
              label: context.tr('Direto do YouTube'),
              icon: Icons.public_rounded,
              selected: via == PlayVia.direct,
              onTap: () => settings.setPlayVia(PlayVia.direct),
            ),
            if (remotes.containsKey(PlayVia.spotify))
              KawaiiChip(
                label: 'Spotify',
                icon: Icons.graphic_eq_rounded,
                selected: via == PlayVia.spotify,
                onTap: () => settings.setPlayVia(PlayVia.spotify),
              ),
            if (remotes.containsKey(PlayVia.youtubeMusic))
              KawaiiChip(
                label: 'YouTube Music',
                icon: Icons.play_circle_rounded,
                selected: via == PlayVia.youtubeMusic,
                onTap: () => settings.setPlayVia(PlayVia.youtubeMusic),
              ),
          ],
        ),
        switch (via) {
          PlayVia.direct => note(
            context.tr(
              'O YouTube costuma barrar o áudio tocado fora dos apps dele. '
              'Se não tocar, escolha o Spotify ou o YouTube Music.',
            ),
          ),
          PlayVia.spotify => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              note(
                context.tr(
                  'Toca pelo app do Spotify, com a conta dele. Com Premium: '
                  'sem anúncios e qualquer música. No Spotify Grátis valem '
                  'as regras dele (anúncios e modo aleatório).',
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: p.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.ink, width: 2),
                ),
                child: TextField(
                  controller: _clientId,
                  onChanged: settings.setSpotifyClientId,
                  style: kStyle(14, weight: 700, color: p.text),
                  decoration: InputDecoration(
                    labelText: context.tr('Client ID do Spotify'),
                    hintText: context.tr('do painel do Spotify (veja o guia)'),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              note(
                context.tr(
                  'Cadastro uma vez só, de graça: docs/SPOTIFY.md no GitHub '
                  'do app.',
                ),
              ),
              const SizedBox(height: 12),
              const SpotifyLoginButton(),
            ],
          ),
          PlayVia.youtubeMusic => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              note(
                context.tr(
                  'Toca pelo app do YouTube Music, com a conta dele. Com '
                  'Premium: sem anúncios e com a tela apagada. Ao escolher '
                  'uma música, o YouTube Music abre por um instante; depois é '
                  'só voltar para cá.',
                ),
              ),
              const SizedBox(height: 10),
              if (_access == true)
                Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('Permissão dada'),
                        style: kStyle(14, weight: 800, color: p.text),
                      ),
                    ),
                  ],
                )
              else ...[
                note(
                  context.tr(
                    'Para o KawaiiSongs ver o que está tocando e pausar/pular, '
                    'o Android pede a permissão "Acesso às notificações". '
                    'Nenhuma notificação é lida.',
                  ),
                ),
                const SizedBox(height: 10),
                PillButton(
                  icon: Icons.verified_user_rounded,
                  label: context.tr('Dar permissão'),
                  onPressed: () => _yt?.openAccessSettings(),
                ),
              ],
            ],
          ),
        },
        if (via != PlayVia.direct) ...[
          const SizedBox(height: 12),
          PillButton(
            icon: Icons.receipt_long_rounded,
            label: context.tr('Ver registro (log)'),
            onPressed: () => openLog(context),
          ),
        ],
      ],
    );
  }
}

/// "Entrar com Spotify": faz o login pelo app do Spotify e mostra a conta.
/// Se não der, mostra o motivo (para achar o problema no cadastro).
class SpotifyLoginButton extends StatefulWidget {
  const SpotifyLoginButton({super.key});

  @override
  State<SpotifyLoginButton> createState() => _SpotifyLoginButtonState();
}

class _SpotifyLoginButtonState extends State<SpotifyLoginButton> {
  bool _busy = false;
  Msg? _error;
  String? _detail;

  SpotifyRemote? get _spotify {
    final r = context.read<Map<PlayVia, RemotePlayer>>()[PlayVia.spotify];
    return r is SpotifyRemote ? r : null;
  }

  Future<void> _login() async {
    final s = _spotify;
    if (s == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _detail = null;
    });
    try {
      await s.login();
    } on RemoteUnavailable catch (e) {
      _error = e.message;
      _detail = e.detail;
    } catch (e) {
      _error = const Msg('O Spotify não respondeu. Tente de novo.');
      _detail = e.toString().split('\n').first;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final spotify = _spotify;
    final account = spotify?.accountName;
    final product = spotify?.accountProduct;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (account != null && _error == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: p.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    product == null
                        ? context.tr('Conectado ao Spotify: {name}', {
                            'name': account,
                          })
                        : context.tr('Conectado ao Spotify: {name} ({plan})', {
                            'name': account,
                            'plan': product == 'premium'
                                ? 'Premium'
                                : context.tr('Grátis'),
                          }),
                    style: kStyle(14, weight: 800, color: p.text),
                  ),
                ),
              ],
            ),
          ),
        if (spotify != null && spotify.isFree && _error == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              context.tr(
                'Esta conta do Spotify é Grátis: o Spotify escolhe as músicas '
                '(modo aleatório). Para tocar a música certa, entre no app do '
                'Spotify com a conta Premium e toque em Entrar de novo.',
              ),
              style: kStyle(14, weight: 800, color: p.ink),
            ),
          ),
        PillButton(
          icon: _busy ? Icons.hourglass_top_rounded : Icons.login_rounded,
          label: account == null
              ? context.tr('Entrar com Spotify')
              : context.tr('Entrar de novo'),
          onPressed: _busy ? null : _login,
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!.of(context),
            style: kStyle(14, weight: 800, color: p.ink),
          ),
          if (_detail != null)
            SelectableText(
              context.tr('Detalhe: {d}', {'d': _detail}),
              style: kStyle(11, weight: 600, color: p.muted),
            ),
        ],
      ],
    );
  }
}
