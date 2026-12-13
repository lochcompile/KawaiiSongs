import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Chaves do app no Google Cloud, passadas na hora de montar o app:
///
///   flutter build apk --dart-define=GOOGLE_WEB_CLIENT_ID=...
///   flutter build windows --dart-define=GOOGLE_DESKTOP_CLIENT_ID=... \
///     --dart-define=GOOGLE_DESKTOP_CLIENT_SECRET=...
///
/// Veja o passo a passo em docs/LOGIN-GOOGLE.md. Sem elas, o botão
/// "Entrar com Google" explica que o app foi montado sem login.
class GoogleConfig {
  GoogleConfig._();

  // Os IDs dos clientes não são segredo (vão dentro de qualquer app), então
  // ficam aqui. Dá para trocar na hora de montar com --dart-define.
  static const webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '208241833265-5t14kaohpg6kbmlhicatl3mki6kn90js.apps.googleusercontent.com',
  );
  static const desktopClientId = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_ID',
    defaultValue: '208241833265-79k2uh3de4dor6pcp40iei5hhf27vp7s.apps.googleusercontent.com',
  );

  /// Em apps de computador o Google chama de "segredo", mas ele vai dentro
  /// do app de qualquer jeito (não protege nada sozinho).
  static const desktopClientSecret = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  /// Só leitura: ver playlists e curtidas. O app não muda nada na conta.
  static const scopes = ['https://www.googleapis.com/auth/youtube.readonly'];
}

/// Quem entrou (o nome pode ser trocado depois pelo nome do canal).
class GoogleUser {
  const GoogleUser({required this.name, this.email, this.photoUrl});
  final String name;
  final String? email;
  final String? photoUrl;
}

/// A pessoa fechou a tela de login.
class LoginCanceled implements Exception {
  @override
  String toString() => 'login cancelado';
}

/// A pessoa entrou, mas o Google não deu a permissão de ver o YouTube.
/// Acontece quando a conta não está em "Usuários de teste" (aparece
/// "Acesso bloqueado") ou quando a pessoa não aceita a permissão.
class PermissionDenied implements Exception {
  PermissionDenied(this.email, this.detail);
  final String? email;
  final String detail;
  @override
  String toString() => 'sem permissão ($email): $detail';
}

/// Outro erro do Google, com o detalhe técnico para mostrar.
class LoginFailed implements Exception {
  LoginFailed(this.detail);
  final String detail;
  @override
  String toString() => 'login falhou: $detail';
}

/// O login expirou e precisa ser feito de novo.
class LoginNeeded implements Exception {
  @override
  String toString() => 'precisa entrar de novo';
}

/// Login com Google, separado em interface para os testes não usarem a internet.
abstract class GoogleLogin {
  /// false quando o app foi montado sem as chaves do Google.
  bool get available;

  /// Entra sem perguntar nada, se a pessoa já tinha entrado antes.
  Future<GoogleUser?> restore();

  /// Abre o login do Google. Lança [LoginCanceled] se a pessoa desistir.
  Future<GoogleUser> signIn();

  /// Token de acesso para a API do YouTube.
  Future<String> accessToken({bool forceRefresh = false});

  Future<void> signOut();
}

/// Escolhe o login certo para o aparelho.
GoogleLogin platformGoogleLogin() {
  if (kIsWeb) return const NoGoogleLogin();
  if (Platform.isAndroid) {
    return AndroidGoogleLogin(GoogleConfig.webClientId);
  }
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    return DesktopGoogleLogin(
      GoogleConfig.desktopClientId,
      GoogleConfig.desktopClientSecret,
    );
  }
  return const NoGoogleLogin();
}

/// App montado sem login.
class NoGoogleLogin implements GoogleLogin {
  const NoGoogleLogin();
  @override
  bool get available => false;
  @override
  Future<GoogleUser?> restore() async => null;
  @override
  Future<GoogleUser> signIn() => throw StateError('sem login do Google');
  @override
  Future<String> accessToken({bool forceRefresh = false}) =>
      throw LoginNeeded();
  @override
  Future<void> signOut() async {}
}

/// Android: a janelinha de contas do próprio aparelho (Credential Manager).
class AndroidGoogleLogin implements GoogleLogin {
  AndroidGoogleLogin(this.serverClientId);

  /// O id do cliente "Aplicativo da Web" do Google Cloud.
  final String serverClientId;

  GoogleSignInAccount? _account;
  String? _token;
  Future<void>? _init;

  GoogleSignIn get _g => GoogleSignIn.instance;

  Future<void> _ready() =>
      _init ??= _g.initialize(serverClientId: serverClientId);

  @override
  bool get available => serverClientId.isNotEmpty;

  GoogleUser _user(GoogleSignInAccount a) => GoogleUser(
    name: a.displayName ?? a.email,
    email: a.email,
    photoUrl: a.photoUrl,
  );

  @override
  Future<GoogleUser?> restore() async {
    if (!available) return null;
    await _ready();
    final a = await _g.attemptLightweightAuthentication();
    if (a == null) return null;
    final authz = await a.authorizationClient.authorizationForScopes(
      GoogleConfig.scopes,
    );
    if (authz == null) return null;
    _account = a;
    _token = authz.accessToken;
    return _user(a);
  }

  static String _detail(GoogleSignInException e) =>
      '${e.code.name}${e.description == null ? '' : ': ${e.description}'}';

  @override
  Future<GoogleUser> signIn() async {
    await _ready();
    // 1º a conta (a janelinha de contas do celular)...
    final GoogleSignInAccount a;
    try {
      a = await _g.authenticate(scopeHint: GoogleConfig.scopes);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw LoginCanceled();
      }
      throw LoginFailed(_detail(e));
    }
    // ...depois a permissão de ver o YouTube. Fechar a tela de "Acesso
    // bloqueado" também chega aqui como "cancelado", então não fica calado.
    try {
      final authz = await a.authorizationClient.authorizeScopes(
        GoogleConfig.scopes,
      );
      _account = a;
      _token = authz.accessToken;
      return _user(a);
    } on GoogleSignInException catch (e) {
      throw PermissionDenied(a.email, _detail(e));
    } catch (e) {
      throw PermissionDenied(a.email, '$e');
    }
  }

  @override
  Future<String> accessToken({bool forceRefresh = false}) async {
    final a = _account;
    if (a == null) throw LoginNeeded();
    if (forceRefresh && _token != null) {
      await a.authorizationClient.clearAuthorizationToken(accessToken: _token!);
      _token = null;
    }
    if (_token != null) return _token!;
    final authz = await a.authorizationClient.authorizationForScopes(
      GoogleConfig.scopes,
    );
    if (authz == null) throw LoginNeeded();
    return _token = authz.accessToken;
  }

  @override
  Future<void> signOut() async {
    _account = null;
    _token = null;
    if (_init != null) await _g.signOut();
  }
}

/// Windows: abre a página de login do Google no navegador e recebe a
/// resposta num endereço local (o jeito oficial para apps de computador).
/// O login fica só na memória: ao fechar o app, ele é esquecido.
class DesktopGoogleLogin implements GoogleLogin {
  DesktopGoogleLogin(this.clientId, this.clientSecret, {http.Client? client})
    : _client = client ?? http.Client();

  final String clientId;
  final String clientSecret;
  final http.Client _client;
  AccessCredentials? _creds;

  ClientId get _id => ClientId(clientId, clientSecret);

  @override
  bool get available => clientId.isNotEmpty;

  @override
  Future<GoogleUser?> restore() async => null;

  @override
  Future<GoogleUser> signIn() async {
    _creds = await obtainAccessCredentialsViaUserConsent(
      _id,
      GoogleConfig.scopes,
      _client,
      (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      customPostAuthPage: _donePage,
    );
    return const GoogleUser(name: 'Conta Google');
  }

  @override
  Future<String> accessToken({bool forceRefresh = false}) async {
    var c = _creds;
    if (c == null) throw LoginNeeded();
    if (forceRefresh || c.accessToken.hasExpired) {
      if (c.refreshToken == null) throw LoginNeeded();
      c = _creds = await refreshCredentials(_id, c, _client);
    }
    return c.accessToken.data;
  }

  @override
  Future<void> signOut() async => _creds = null;

  static const _donePage = '''<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>KawaiiSongs</title>
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;
font:700 20px/1.5 system-ui,sans-serif;color:#6E2C47;background:#FFE6EE
radial-gradient(#FFF7FA 20%,transparent 23%) 0 0/24px 24px}
div{background:#FFFDFE;border:3px solid #C2577C;border-radius:18px;
padding:24px 32px;box-shadow:4px 5px 0 rgba(194,87,124,.25);text-align:center}
</style></head><body><div>Pronto! &#9825;<br>
<small>Pode fechar esta aba e voltar para o KawaiiSongs.</small></div>
</body></html>''';
}
