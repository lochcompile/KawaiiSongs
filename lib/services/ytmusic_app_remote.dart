import 'dart:async';

import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'discover_service.dart' show artistKey, titleKey;
import 'app_log.dart';
import 'remote_player.dart';

/// Toca pelo app oficial do YouTube Music (com a conta Premium da pessoa: sem
/// anúncios e com a tela apagada). O KawaiiSongs abre a música lá e acompanha
/// pelos controles de mídia do Android (precisa da permissão "Acesso às
/// notificações", dada uma vez em Ajustes).
class YtMusicAppRemote extends TrackingRemote {
  YtMusicAppRemote({
    MethodChannel? channel,
    this.pollEvery = const Duration(seconds: 1),
    super.clock,
  }) : _channel = channel ?? const MethodChannel('app.kawaiisongs/ytmusic_app');

  final MethodChannel _channel;
  final Duration pollEvery;
  Stream<RemoteState>? _states;

  @override
  String get name => 'YouTube Music';

  Future<bool> isInstalled() async =>
      await _channel.invokeMethod<bool>('isInstalled') ?? false;

  /// O Android já deixou o KawaiiSongs ver o que o YouTube Music toca.
  Future<bool> hasAccess() async =>
      await _channel.invokeMethod<bool>('hasAccess') ?? false;

  /// Abre a tela do Android onde se dá a permissão.
  Future<void> openAccessSettings() =>
      _channel.invokeMethod<bool>('openAccessSettings');

  @override
  Stream<RemoteState> get states =>
      _states ??= Stream.periodic(pollEvery)
          .asyncMap((_) => _read())
          .where((s) => s != null)
          .cast<RemoteState>();

  String? _lastSeen;

  Future<RemoteState?> _read() async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('state');
      if (m == null) return null;
      final title = m['title'] as String?;
      final seen = '$title|${m['artist']}|${m['playing']}';
      if (seen != _lastSeen) {
        _lastSeen = seen;
        appLog.add(
          'YT Music',
          title == null
              ? 'nada tocando'
              : '${m['playing'] == true ? 'tocando' : 'pausado'}: $title — ${m['artist']}',
        );
      }
      return RemoteState(
        key: title == null
            ? null
            : '${titleKey(title)}|${artistKey(m['artist'] as String? ?? '')}',
        playing: m['playing'] == true,
        position: Duration(
          milliseconds: (m['positionMs'] as num?)?.toInt() ?? 0,
        ),
        duration: Duration(
          milliseconds: (m['durationMs'] as num?)?.toInt() ?? 0,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> play(Song song) async {
    final id = song.videoId;
    if (id == null) {
      throw RemoteUnavailable(
        Msg('Não consegui tocar "{title}". O arquivo ainda existe?', {
          'title': song.title,
        }),
      );
    }
    if (!await isInstalled()) {
      throw RemoteUnavailable(
        const Msg('O app do YouTube Music não está instalado neste celular.'),
      );
    }
    if (!await hasAccess()) {
      throw RemoteUnavailable(
        const Msg(
          'Falta a permissão para o KawaiiSongs acompanhar o YouTube Music: '
          'em Ajustes, toque em "Dar permissão".',
        ),
      );
    }
    startTracking();
    appLog.add('YT Music', 'mandei tocar ${song.title} — ${song.artist} ($id)');
    final ok = await _channel.invokeMethod<bool>('play', {'videoId': id});
    if (ok != true) {
      stopTracking();
      throw RemoteUnavailable(
        const Msg('O app do YouTube Music não está instalado neste celular.'),
      );
    }
  }

  @override
  Future<void> pause() => _channel.invokeMethod<bool>('pause');
  @override
  Future<void> resume() => _channel.invokeMethod<bool>('resume');
  @override
  Future<void> seek(Duration to) =>
      _channel.invokeMethod<bool>('seek', {'ms': to.inMilliseconds});
}
