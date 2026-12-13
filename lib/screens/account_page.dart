import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/account_service.dart';
import '../services/youtube_library.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';

void openAccount(BuildContext context) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const AccountPage()));
}

/// "Trazer do YouTube Music": entrar com Google e importar playlists e
/// curtidas para a biblioteca.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AccountService>().restore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final account = context.watch<AccountService>();
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                children: [
                  Row(
                    children: [
                      InkIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: context.tr('Voltar'),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  PageBanner(
                    title: context.tr('Trazer do YouTube Music'),
                    subtitle: context.tr('suas playlists e curtidas'),
                    critter: CritterKind.bunny,
                  ),
                  const SizedBox(height: 16),
                  if (account.error != null) ...[
                    _ErrorNote(
                      account.error!.of(context),
                      detail: account.errorDetail,
                    ),
                    const SizedBox(height: 12),
                  ],
                  switch (account.state) {
                    AccountState.unavailable => const _Unavailable(),
                    AccountState.signedOut => const _SignedOut(),
                    AccountState.signingIn => const _SigningIn(),
                    AccountState.signedIn => const _SignedIn(),
                  },
                  const SizedBox(height: 18),
                  Text(
                    context.tr(
                      'O KawaiiSongs só pede para ver suas playlists e curtidas '
                      '(não muda nada na sua conta) e guarda as músicas só neste '
                      'aparelho. Você pode tirar o acesso quando quiser em '
                      'myaccount.google.com, em "Segurança".',
                    ),
                    textAlign: TextAlign.center,
                    style: kStyle(12.5, weight: 700, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.text, {this.detail});
  final String text;

  /// O código do erro do Google, pequenininho (ajuda num print).
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Panel(
      fill: p.soft,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Critter(CritterKind.bear, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: kStyle(14, weight: 800, color: p.text)),
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    context.tr('Detalhe: {d}', {'d': detail}),
                    style: kStyle(11.5, weight: 700, color: p.muted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return WindowPanel(
      title: context.tr('login desligado'),
      icon: Doodle.spark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Critter(CritterKind.panda, size: 64),
            const SizedBox(height: 10),
            Text(
              context.tr(
                'Esta versão do app foi montada sem as chaves do Google, então '
                'ainda não dá para entrar.',
              ),
              textAlign: TextAlign.center,
              style: kStyle(15, weight: 800, color: p.text),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Quem monta o app liga o login seguindo o guia '
                'docs/LOGIN-GOOGLE.md do projeto. Enquanto isso, a busca do '
                'YouTube Music funciona normalmente.',
              ),
              textAlign: TextAlign.center,
              style: kStyle(13.5, weight: 700, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return WindowPanel(
      title: context.tr('entrar'),
      icon: Doodle.heart,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        child: Column(
          children: [
            const PeekingCritters([
              CritterKind.cat,
              CritterKind.bunny,
              CritterKind.bear,
            ], size: 52),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Entre com a sua conta Google para trazer as playlists e as '
                'músicas curtidas do YouTube Music.',
              ),
              textAlign: TextAlign.center,
              style: kStyle(15.5, weight: 800, color: p.text),
            ),
            const SizedBox(height: 16),
            PillButton(
              icon: Icons.login_rounded,
              label: context.tr('Entrar com Google'),
              onPressed: () => context.read<AccountService>().signIn(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SigningIn extends StatelessWidget {
  const _SigningIn();

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final desktop =
        Theme.of(context).platform == TargetPlatform.windows ||
        Theme.of(context).platform == TargetPlatform.linux ||
        Theme.of(context).platform == TargetPlatform.macOS;
    return WindowPanel(
      title: context.tr('entrando…'),
      icon: Doodle.spark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Critter(CritterKind.cat, size: 60, bounce: true),
            const SizedBox(height: 10),
            Text(
              desktop
                  ? context.tr(
                      'Abri a página do Google no navegador. Entre lá e depois '
                      'volte para cá.',
                    )
                  : context.tr('Escolha a sua conta na janelinha do Google.'),
              textAlign: TextAlign.center,
              style: kStyle(15, weight: 800, color: p.text),
            ),
            const SizedBox(height: 14),
            PillButton(
              icon: Icons.close_rounded,
              label: context.tr('Cancelar'),
              filled: false,
              onPressed: () => context.read<AccountService>().cancelSignIn(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn();

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final account = context.watch<AccountService>();
    final user = account.user;
    final photo = user?.photoUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.soft,
                ),
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: p.ink, width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: photo == null
                    ? const Critter(CritterKind.bunny, size: 38)
                    : Image.network(
                        photo,
                        fit: BoxFit.cover,
                        width: 46,
                        height: 46,
                        errorBuilder: (_, _, _) =>
                            const Critter(CritterKind.bunny, size: 38),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Conectada como'),
                      style: kStyle(12, weight: 800, color: p.muted),
                    ),
                    Text(
                      user?.name ?? context.tr('Conta Google'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(
                        17,
                        weight: 600,
                        display: true,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              ),
              PillButton(
                icon: Icons.logout_rounded,
                label: context.tr('Sair'),
                filled: false,
                onPressed: account.importing ? null : account.signOut,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (account.loadingPlaylists)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Critter(CritterKind.cat, size: 56, bounce: true),
                const SizedBox(height: 8),
                Text(
                  context.tr('Procurando suas playlists…'),
                  style: kStyle(14.5, weight: 800, color: p.muted),
                ),
              ],
            ),
          )
        else if (account.playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  context.tr('Não achei nenhuma playlist nesta conta.'),
                  textAlign: TextAlign.center,
                  style: kStyle(14.5, weight: 800, color: p.muted),
                ),
                const SizedBox(height: 10),
                PillButton(
                  icon: Icons.refresh_rounded,
                  label: context.tr('Procurar de novo'),
                  filled: false,
                  onPressed: account.loadPlaylists,
                ),
              ],
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  account.playlists.length == 1
                      ? context.tr('1 coisinha para trazer')
                      : context.tr('{n} coisinhas para trazer', {
                          'n': account.playlists.length,
                        }),
                ),
              ),
              PillButton(
                icon: Icons.download_rounded,
                label: context.tr('Trazer tudo'),
                onPressed: account.importing
                    ? null
                    : () async {
                        final n = await account.importAll();
                        if (context.mounted && account.error == null) {
                          showCuteSnack(
                            context,
                            n == 1
                                ? context.tr('Uma música nova chegou!')
                                : context.tr('{n} músicas chegaram!', {'n': n}),
                          );
                        }
                      },
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final pl in account.playlists)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _PlaylistRow(pl),
            ),
        ],
      ],
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow(this.playlist);
  final RemotePlaylist playlist;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final account = context.watch<AccountService>();
    final pr = account.progressFor(playlist);
    final thumb = playlist.thumbnail;
    final detail = pr.running
        ? (pr.found == 0
              ? context.tr('Lendo…')
              : context.tr('Lendo… {n} músicas', {'n': pr.found}))
        : pr.added != null
        ? (pr.added == 0
              ? context.tr('Já estava tudo aqui ♡')
              : pr.added == 1
              ? context.tr('1 música nova')
              : context.tr('{n} músicas novas', {'n': pr.added}))
        : playlist.isLikes
        ? context.tr('vira as suas curtidas')
        : context.songs(playlist.count);
    final title = playlist.isLikes
        ? context.tr(playlist.title)
        : playlist.title;
    return Panel(
      radius: 16,
      fill: pr.added != null ? p.soft : null,
      padding: const EdgeInsets.fromLTRB(7, 7, 10, 7),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: p.cover(playlist.title.length),
              borderRadius: BorderRadius.circular(12),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.ink, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: playlist.isLikes
                ? Icon(Icons.favorite_rounded, color: p.accent, size: 26)
                : thumb == null
                ? Critter(
                    CritterKind.values[playlist.title.length %
                        CritterKind.values.length],
                    size: 36,
                  )
                : Image.network(
                    thumb,
                    fit: BoxFit.cover,
                    width: 46,
                    height: 46,
                    errorBuilder: (_, _, _) =>
                        const Critter(CritterKind.cat, size: 36),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kStyle(14.5, weight: 900, color: p.text),
                ),
                Text(detail, style: kStyle(12.5, weight: 700, color: p.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (pr.running)
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 3, color: p.ink),
            )
          else
            InkButton(
              label: pr.added != null
                  ? context.tr('Trazer "{title}" de novo', {'title': title})
                  : context.tr('Trazer "{title}"', {'title': title}),
              fill: pr.added != null ? p.paper : p.accent,
              borderWidth: 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onPressed: () => account.importPlaylist(playlist),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    pr.added != null
                        ? Icons.refresh_rounded
                        : Icons.download_rounded,
                    size: 17,
                    color: pr.added != null ? p.ink : p.onAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    pr.added != null
                        ? context.tr('De novo')
                        : context.tr('Trazer'),
                    style: kStyle(
                      13,
                      weight: 900,
                      color: pr.added != null ? p.ink : p.onAccent,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
