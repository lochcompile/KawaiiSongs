<div align="center">

<img src="docs/assets/icon.png" width="120" alt="Ícone do KawaiiSongs: uma coelhinha com uma nota musical" />

# KawaiiSongs

**Um player de música fofinho, moderno e sem anúncios, para Android e Windows,
com músicas do YouTube Music e das suas pastas.**

*Músicas com cafuné. :3*

</div>

---

<div align="center">

<img src="docs/screenshots/android-morango-home.png" width="200" alt="Início no tema Morango com Leite" />
<img src="docs/screenshots/android-lavanda-player.png" width="200" alt="Player no tema Lavanda Sonhadora" />
<img src="docs/screenshots/android-meianoite-home.png" width="200" alt="Início no tema Coelhinho da Meia-Noite" />

<img src="docs/screenshots/windows-menta.png" width="620" alt="Versão Windows no tema Menta e Pêssego" />

</div>

## O que ele faz

- **Busca e toca do YouTube Music**: só o áudio, sem anúncios, direto no app (veja o aviso abaixo)
- **Descobrir**: cartões de clima (Lo-fi fofinho, J-pop, K-pop, Anime, City pop, Pop BR) que abrem uma busca
- **Toca suas músicas**: MP3, M4A, AAC, FLAC, OGG, OPUS e WAV (e WMA no Windows)
- **Letras sincronizadas**: a linha que está tocando aparece num balãozinho de conversa, falada pelo bichinho da música, e a letra inteira rola sozinha (toque numa linha para pular até ela). Vêm do [LRCLIB](https://lrclib.net), um banco aberto e gratuito, ou de um arquivo `.lrc` com o mesmo nome ao lado da música
- **Fila de verdade**: tocar a partir de qualquer música, próxima/anterior, aleatório, repetir tudo ou uma
- **Curtidas, recentes e novidades** na tela inicial
- **Playlists**: criar, apagar, pôr e tirar músicas
- **Entrar com Google e trazer do YouTube Music**: pelo login oficial do Google (só leitura), traz as músicas curtidas e as playlists da conta para o app, com um toque. No Android usa a conta do celular; no Windows abre o navegador. Precisa configurar uma vez: veja [docs/LOGIN-GOOGLE.md](docs/LOGIN-GOOGLE.md)
- **Busca** na sua biblioteca e no YouTube Music ao mesmo tempo
- **Timer de soneca**: 5 a 60 minutos e a música pausa sozinha
- **5 temas fofos** com um **botão de tema** no topo: tocar troca para o próximo (com animação suave das cores), segurar abre a lista. Fica salvo
- **Visual kawaii com traço (*lineart*)**: caixas contornadas com sombra carimbada, fundo de bolinhas que desliza, rabisquinhos flutuando, polaroides com fita adesiva e janelinhas com barra de título; no player, o fundo puxa para a cor da capinha
- **Capinhas**: a do YouTube quando a música é online; nas locais, uma cor pastel e um desenho (coração, estrela, nuvem, lua ou cereja)
- **Bichinhos em traço** (coelhinha, gatinho, ursinho, pandinha e pintinho, desenhos originais) que piscam, mexem as orelhas e pulam enquanto a música toca; cada música ganha o seu, e o botão de tocar tem orelhinhas de coelho
- **Dois layouts**: navegação embaixo no celular; barra lateral, painel *Tocando agora* e barra de player no computador
- Sem anúncios e sem rastreio: biblioteca, curtidas e playlists ficam no aparelho. Entrar com Google é opcional e só lê a lista de músicas; o app não guarda a senha nem muda nada na conta

## Sobre o YouTube Music

Como o Blazify, o KawaiiSongs lê os dados públicos do YouTube (com a biblioteca
[youtube_explode_dart](https://pub.dev/packages/youtube_explode_dart)) e toca só o áudio. Não baixa nem
redistribui nada: a música vem do YouTube na hora, como num navegador. Mesmo assim, os
[Termos de Serviço do YouTube](https://www.youtube.com/t/terms) não permitem tocar o conteúdo fora dos
apps deles, então use por sua conta, para uso pessoal. Se o YouTube mudar algo por dentro, a busca pode
parar até a biblioteca ser atualizada (`flutter pub upgrade youtube_explode_dart`).

## Os 5 temas

| # | Tema | Clima |
|---|------|-------|
| 1 | **Morango com Leite** | Rosa pastel, creme e bochechas coradas (padrão) |
| 2 | **Lavanda Sonhadora** | Lilás, azul-bebê e nuvens |
| 3 | **Menta & Pêssego** | Verde-menta fresquinho com toques de pêssego |
| 4 | **Bolinho de Mel** | Amarelo-manteiga, mel e pêssego |
| 5 | **Coelhinho da Meia-Noite** | Modo escuro: céu roxo, estrelinhas e rosa neon |

Há um protótipo interativo (abra no navegador, troque de tema e toque nas músicas) em
[`docs/prototipo/index.html`](docs/prototipo/index.html), mockups em [`docs/mockups`](docs/mockups) e
capturas do app de verdade em [`docs/screenshots`](docs/screenshots). As cores ficam em
[`lib/theme/kawaii_theme.dart`](lib/theme/kawaii_theme.dart): para criar um sexto tema, copie um
`KawaiiPalette`, mude as cores e coloque-o em `KawaiiThemes.all`.

## Baixar

Cada push na `main` gera os instaláveis em **Actions › Build KawaiiSongs › Artifacts**.
Para uma versão oficial, crie uma tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

e o GitHub publica em **Releases**:

- `KawaiiSongs-android.apk`: instale no celular (permita "instalar apps desconhecidos")
- `KawaiiSongs-windows.zip`: descompacte e abra `kawaii_songs.exe`

> O APK sai assinado com a chave de debug, o que basta para instalar por fora da loja.
> Para publicar na Play Store, configure uma chave própria
> ([guia do Flutter](https://docs.flutter.dev/deployment/android#sign-the-app)).

## Rodar no seu computador

Precisa do [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou mais novo.

```bash
flutter pub get
flutter run -d windows        # no Windows (precisa do Visual Studio com "Desktop C++")
flutter run -d <seu-celular>  # Android com depuração USB ligada
flutter test                  # 61 testes
```

Para atualizar as capturas do README:

```bash
KAWAII_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

## Como usar

1. Na aba **Buscar**, procure uma música ou artista: os resultados do YouTube Music têm uma nuvenzinha.
   Toque para ouvir; curtir ou pôr numa playlist guarda a música na sua biblioteca.
2. Para as suas músicas, toque em **Adicionar músicas** (no Windows também dá para **Adicionar pasta**).
3. Nomes no formato `Artista - Título.mp3` viram artista e título automaticamente.
4. Toque no coração para curtir e no **…** para tocar depois, pôr numa playlist ou tirar da biblioteca.
5. Toque no botão de paleta para trocar de tema, segure para escolher na lista, ou abra a aba **Temas**.

No Android, o seletor do sistema não dá um caminho fixo para os arquivos, então as músicas escolhidas
são **copiadas** para a pasta do app. No Windows elas são tocadas de onde estão.

## Como o código está organizado

```
lib/
  main.dart                    # liga tudo (Provider)
  theme/kawaii_theme.dart      # os 5 temas e as fontes
  models/song.dart             # música, leitura do nome do arquivo, capinha
  services/
    library_service.dart       # biblioteca, curtidas, playlists, importar (salvo no aparelho)
    player_service.dart        # fila, aleatório, repetir, timer de soneca
    online_music.dart          # busca e áudio do YouTube Music
    audio_backend.dart         # tocador (audioplayers); trocável nos testes
    settings_service.dart      # tema escolhido
    google_account.dart        # login oficial do Google (Android e Windows)
    youtube_library.dart       # YouTube Data API: curtidas e playlists da conta
    account_service.dart       # entrar, listar e trazer para a biblioteca
  screens/                     # início, buscar, biblioteca, temas, playlist, player, conta
  widgets/                     # bichinhos (art.dart), caixas com traço (doodle.dart), mini player, barra do Windows
```

## Inspiração e próximos passos

A ideia vem do [Blazify](https://github.com/rajendra7169/blazify), um player aberto com várias
"roupas" de player. O KawaiiSongs **não usa código dele**: é um projeto novo, em Flutter, com um
único código para Android e Windows.

Ideias para as próximas versões:

- [ ] Controles na notificação e tocar com a tela apagada no Android (`audio_service`)
- [ ] Ler título, artista e capa de dentro do arquivo (tags ID3/Vorbis)
- [ ] Achar sozinho as músicas do celular (MediaStore) em vez de copiar
- [ ] Equalizador
- [ ] Mais orelhinhas: um player em formato de rádio, de fita cassete...

## Licença

[MIT](LICENSE). As fontes Fredoka e Nunito usam a SIL Open Font License.
