import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../screens/log_page.dart';
import '../services/remote_player.dart';
import '../services/settings_service.dart';
import '../services/spotify_remote.dart';
import '../theme/kawaii_theme.dart';
import 'common.dart';

/// Ajustes › Spotify: Client ID, entrar com a conta e o registro (log).
/// Aparece no Android e no Windows (onde dá para tocar pelo Spotify).
class SpotifyPanel extends StatefulWidget {
  const SpotifyPanel({super.key});

  @override
  State<SpotifyPanel> createState() => _SpotifyPanelState();
}

class _SpotifyPanelState extends State<SpotifyPanel> {
  late final TextEditingController _clientId;

  @override
  void initState() {
    super.initState();
    _clientId = TextEditingController(
      text: context.read<SettingsService>().spotifyClientId,
    );
  }

  @override
  void dispose() {
    _clientId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<RemotePlayer?>() == null) return const SizedBox.shrink();
    final p = context.kp;
    final settings = context.watch<SettingsService>();
    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(text, style: kStyle(13.5, weight: 700, color: p.muted)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Spotify'),
        note(
          context.tr(
            'As músicas tocam pelo app do Spotify, com a conta dele. Com '
            'Premium: sem anúncios e qualquer música. No Spotify Grátis valem '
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
        const SizedBox(height: 12),
        if (defaultTargetPlatform != TargetPlatform.android)
          note(
            context.tr(
              'No computador, as músicas tocam pelo app do Spotify do '
              'computador (ele abre sozinho, minimizado). O login abre no '
              'navegador.',
            ),
          )
        else ...[
          note(
            context.tr(
              'O Spotify sempre mostra a notificação dele. Para ficar só a do '
              'KawaiiSongs, desligue as notificações do Spotify nos ajustes do '
              'celular (a música continua tocando).',
            ),
          ),
          const SizedBox(height: 10),
          PillButton(
            icon: Icons.notifications_off_rounded,
            label: context.tr('Esconder a notificação do Spotify'),
            onPressed: () async {
              var ok = false;
              try {
                ok =
                    await const MethodChannel('kawaii/app')
                        .invokeMethod<bool>('spotifyNotifications') ??
                    false;
              } catch (_) {}
              if (!ok && context.mounted) {
                showCuteSnack(
                  context,
                  context.tr('Não deu para abrir os ajustes do Spotify.'),
                );
              }
            },
          ),
        ],
        const SizedBox(height: 12),
        PillButton(
          icon: Icons.receipt_long_rounded,
          label: context.tr('Ver registro (log)'),
          onPressed: () => openLog(context),
        ),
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
    final r = context.read<RemotePlayer?>();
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
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PillButton(
              icon: _busy ? Icons.hourglass_top_rounded : Icons.login_rounded,
              label: account == null
                  ? context.tr('Entrar com Spotify')
                  : context.tr('Entrar de novo'),
              filled: account == null,
              onPressed: _busy ? null : _login,
            ),
            if (account != null)
              PillButton(
                icon: Icons.logout_rounded,
                label: context.tr('Sair'),
                filled: false,
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        spotify?.logout();
                        _error = null;
                      }),
              ),
          ],
        ),
        if (account != null && _error == null) ...[
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Você continua conectado mesmo fechando o app; a entrada se '
              'renova sozinha.',
            ),
            style: kStyle(12.5, weight: 700, color: p.muted),
          ),
        ],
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
