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
<img src="docs/screenshots/android-morango-descobrir.png" width="200" alt="Aba Descobrir com sugestões no tema Morango com Leite" />
<img src="docs/screenshots/android-lavanda-player.png" width="200" alt="Player no tema Lavanda Sonhadora" />
<img src="docs/screenshots/android-meianoite-home.png" width="200" alt="Início no tema Coelhinho da Meia-Noite" />

<img src="docs/screenshots/windows-menta.png" width="620" alt="Versão Windows no tema Menta e Pêssego" />

</div>

## O que ele faz

- **Busca e toca do YouTube Music**: só o áudio, sem anúncios, direto no app (veja o aviso abaixo). A busca é a do próprio YouTube Music, com abas **Tudo, Músicas, Álbuns, Artistas, Playlists e Clipes**: o "melhor resultado" em destaque, as faixas oficiais (não os clipes) e páginas de **álbum** e de **artista** (mais tocadas, álbuns, singles, parecidos). Um álbum ou playlist vira playlist sua com **Salvar como playlist**
- **Toca pelo Spotify ou pelo YouTube Music oficiais (Android)**: o YouTube barra o áudio tocado fora dos apps dele, então em **Ajustes › Tocar músicas online por** dá para escolher o **Spotify** ou o **YouTube Music**. O app oficial toca, com a conta Premium de quem usa (sem anúncios, com a tela apagada), e o KawaiiSongs continua com a busca (no modo Spotify, a busca, os álbuns, os artistas e as playlists vêm do próprio Spotify, com login pelo botão **Entrar com Spotify**), a fila, a letra, o Descobrir e os controles. Veja [docs/SPOTIFY.md](docs/SPOTIFY.md)
- **Áudio oficial por padrão, clipe se quiser**: tocou um clipe? O app troca sozinho pela gravação de estúdio da mesma música (sem falas nem barulhos do vídeo). No player, a chave **Áudio | Clipe** troca para o som do clipe e volta
- **Descobrir, com sugestões do seu gosto**: o app lembra o que você ouviu, até onde ouviu, o que pulou e o que pesquisou, e monta um mix "Feito pra você" com músicas novas parecidas, cada uma dizendo o porquê ("Porque você ouviu…"). Tem prateleiras por música, "Ouvidas recentemente", "Suas buscas" e um **✕ Não curti** que ensina o algoritmo. Tudo fica só no aparelho (veja [Como o Descobrir escolhe](#como-o-descobrir-escolhe))
- **Climas**: cartões (Lo-fi fofinho, J-pop, K-pop, Anime, City pop, Pop BR) que abrem uma busca
- **Busca pela letra ("Aparece na letra")**: lembra só de um pedaço? Escolha **Pela letra**, digite o trecho e o app procura, confere nas letras e mostra a linha onde ele aparece
- **Toca com a tela apagada no Android**: continua em segundo plano, com controles na notificação, na tela de bloqueio e no fone Bluetooth; pausa sozinho numa ligação ou se o fone desconectar
- **Equalizador** (Android): 6 jeitos prontos (Normal, Grave fofinho, Voz clarinha, Pop, Lo-fi quentinho, Brilhinho) ou "Do meu jeito", faixa por faixa. Fica em **Ajustes** e no player. No Windows, use o equalizador do sistema
- **Português, inglês e japonês**: em **Ajustes › Idioma** (ou segue o idioma do aparelho)
- **Toca suas músicas**: MP3, M4A, AAC, FLAC, OGG, OPUS e WAV (e WMA no Windows)
- **Letras sincronizadas**: a linha que está tocando aparece num balãozinho de conversa, falada pelo bichinho da música, e a letra inteira rola sozinha (toque numa linha para pular até ela). Vêm do [LRCLIB](https://lrclib.net), um banco aberto e gratuito, ou de um arquivo `.lrc` com o mesmo nome ao lado da música
- **Fila de verdade**: tocar a partir de qualquer música, próxima/anterior, aleatório, repetir tudo ou uma
- **Curtidas, recentes e novidades** na tela inicial
- **Playlists**: criar, apagar, pôr e tirar músicas
- **Entrar com Google e trazer do YouTube Music**: pelo login oficial do Google (só leitura), traz as músicas curtidas e as playlists da conta para o app, com um toque. No Android usa a conta do celular; no Windows abre o navegador. Precisa configurar uma vez: veja [docs/LOGIN-GOOGLE.md](docs/LOGIN-GOOGLE.md). Se o Google não deixar ("Acesso bloqueado"), o app explica o porquê e mostra o código do erro. Conta sem canal ou sem playlists entra normalmente
- **Busca** na sua biblioteca e no YouTube Music ao mesmo tempo, com as buscas recentes à mão. O Descobrir usa o "rádio" do YouTube Music de cada música para achar parecidas
- **Timer de soneca**: 5 a 60 minutos e a música pausa sozinha
- **5 temas fofos** com um **botão de tema** no topo: tocar troca para o próximo (com animação suave das cores), segurar abre a lista. Fica salvo
- **Visual kawaii com traço (*lineart*)**: caixas contornadas com sombra carimbada, fundo de bolinhas que desliza, rabisquinhos flutuando, polaroides com fita adesiva e janelinhas com barra de título; no player, o fundo puxa para a cor da capinha
- **Capinhas**: a do YouTube quando a música é online; nas locais, uma cor pastel e um desenho (coração, estrela, nuvem, lua ou cereja)
- **Bichinhos em traço** (coelhinha, gatinho, ursinho, pandinha e pintinho, desenhos originais) que piscam, mexem as orelhas e pulam enquanto a música toca; cada música ganha o seu, e o botão de tocar tem orelhinhas de coelho
- **Dois layouts**: navegação embaixo no celular; barra lateral, painel *Tocando agora* e barra de player no computador
- Sem anúncios e sem rastreio: biblioteca, curtidas, playlists e histórico ficam no aparelho (dá para apagar o histórico no Descobrir). Entrar com Google é opcional e só lê a lista de músicas; o app não guarda a senha nem muda nada na conta

## Como o Descobrir escolhe

Não tem servidor nem conta: o "algoritmo" roda no próprio aparelho, em
[`lib/services/discover_service.dart`](lib/services/discover_service.dart).

1. **Seu gosto.** Cada música ganha um peso: tocar várias vezes e ouvir até o fim somam, pular nos
   primeiros segundos tira, e o que você ouviu há muito tempo vale menos (meia-vida de umas semanas).
   Curtidas valem bastante, músicas em playlists um pouco. As buscas viram palavras do gosto (lofi,
   anime…). Os pesos das músicas somam nos artistas; cada "Não curti" desconta do artista.
2. **Sementes.** Sorteia, com mais chance para as de peso maior, até 5 músicas, 2 artistas e 2 buscas.
   O sorteio faz o mix variar a cada atualização.
3. **Candidatas.** Para cada música-semente pega as "relacionadas" do YouTube; para artistas e buscas,
   uma busca. Tira o que você já conhece (mesmo com outro nome, como "(Lyric Video)"), o que você
   dispensou e o que não é música (react, tutorial, podcast…).
4. **Nota.** Quanto mais no topo das relacionadas e quanto mais forte a semente, maior a nota. Quem
   aparece por várias sementes ganha bônus, artistas que você curte sobem, os dispensados descem, e
   uma sugestão que já apareceu muitas vezes sem você tocar vai cedendo o lugar.
5. **Variedade.** No máximo 2 músicas por artista e 6 por semente, num mix de até 30.

As sugestões se atualizam sozinhas depois de 6 horas ou de 8 músicas novas, ou no botão de atualizar.

## Sobre o YouTube Music

**Para tocar sem falhas, use o Spotify ou o YouTube Music oficiais** (Ajustes ›
Tocar músicas online por; guia em [docs/SPOTIFY.md](docs/SPOTIFY.md)). O Spotify
é ligado pelo kit oficial dele ([spotify_sdk](https://pub.dev/packages/spotify_sdk)):
a música é achada pela busca do Spotify com o mesmo nome e artista. O YouTube
Music oficial é aberto na música e acompanhado pelos controles de mídia do
Android. O jeito "Direto do YouTube" abaixo costuma ser barrado pelo YouTube.

Como o Blazify, o KawaiiSongs conversa com o YouTube Music do mesmo jeito que o site
music.youtube.com (a API interna dele, sem conta) para buscar músicas, álbuns e artistas, e usa a
biblioteca [youtube_explode_dart](https://pub.dev/packages/youtube_explode_dart) para pegar só o áudio. Não baixa nem
redistribui nada: a música vem do YouTube na hora, como num navegador. Mesmo assim, os
[Termos de Serviço do YouTube](https://www.youtube.com/t/terms) não permitem tocar o conteúdo fora dos
apps deles, então use por sua conta, para uso pessoal. Se o YouTube mudar algo por dentro, a busca pode
parar até o app ser atualizado: a leitura da busca fica em
[`lib/services/ytmusic.dart`](lib/services/ytmusic.dart), e o teste `KAWAII_LIVE=1 flutter test test/live`
confere com o YouTube Music de verdade (o GitHub roda esse teste a cada envio). Servidores na nuvem,
como o do GitHub, recebem um YouTube Music sem músicas licenciadas (só clipes comuns, playlists e
podcasts): aí o teste confere só a busca e avisa que músicas e álbuns não puderam ser conferidos. Se a
busca de músicas vier vazia, o app mostra os clipes do YouTube Music; se a busca do YouTube Music falhar,
cai na busca de vídeos do YouTube.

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

> O APK sai assinado com a chave do projeto, guardada nos *Secrets* do GitHub
> (`ANDROID_KEYSTORE_BASE64` e `ANDROID_KEYSTORE_PASSWORD`; veja [docs/LOGIN-GOOGLE.md](docs/LOGIN-GOOGLE.md)).
> Assim as atualizações instalam por cima, sem desinstalar. Sem esses Secrets, sai com a chave de debug.

## Rodar no seu computador

Precisa do [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou mais novo.

```bash
flutter pub get
flutter run -d windows        # no Windows (precisa do Visual Studio com "Desktop C++")
flutter run -d <seu-celular>  # Android com depuração USB ligada
flutter test                  # 146 testes
KAWAII_LIVE=1 flutter test test/live   # confere com o YouTube Music de verdade
```

Para atualizar as capturas do README:

```bash
KAWAII_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

## Como usar

1. Na aba **Buscar**, procure uma música, álbum ou artista. Em **Tudo** aparecem o melhor resultado e
   uma prateleira de cada tipo; as outras abas mostram só músicas, só álbuns etc. Toque numa música para
   ouvir, ou num álbum/artista para abrir a página dele. Curtir ou pôr numa playlist guarda a música na
   sua biblioteca.
2. Para as suas músicas, toque em **Adicionar músicas** (no Windows também dá para **Adicionar pasta**).
3. Nomes no formato `Artista - Título.mp3` viram artista e título automaticamente.
4. Toque no coração para curtir e no **…** para tocar depois, pôr numa playlist ou tirar da biblioteca.
5. Toque no botão de paleta para trocar de tema, segure para escolher na lista, ou abra a aba **Ajustes**,
   que também tem o idioma e o equalizador.
6. Ouça à vontade: a aba **Descobrir** vai aprendendo e sugerindo músicas novas. Não gostou de uma?
   Toque no **✕** e ela some (e o app sugere menos daquele jeito).
7. Não lembra o nome da música? Em **Buscar**, escolha **Pela letra** e digite o pedacinho que lembra.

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
    remote_player.dart         # tocar por um app oficial e acompanhar
    spotify_remote.dart        # pelo Spotify (kit oficial + login)
    spotify_catalog.dart       # busca, álbuns, artistas e playlists do Spotify
    ytmusic_app_remote.dart    # pelo app do YouTube Music (controles do Android)
    online_music.dart          # busca, rádio e áudio do YouTube Music (com plano B)
    ytmusic.dart               # leitura do YouTube Music: busca, álbum, artista, rádio
    audio_backend.dart         # tocador: just_audio no Android, audioplayers no Windows
    media_handler.dart         # segundo plano, notificação e tela de bloqueio (audio_service)
    equalizer_service.dart     # jeitos prontos e "Do meu jeito"
    history_service.dart       # o que foi ouvido, pulado e pesquisado (no aparelho)
    discover_service.dart      # o algoritmo do Descobrir
    lyrics_search.dart         # "Aparece na letra"
    settings_service.dart      # tema, idioma e por onde tocar
    google_account.dart        # login oficial do Google (Android e Windows)
    youtube_library.dart       # YouTube Data API: curtidas e playlists da conta
    account_service.dart       # entrar, listar e trazer para a biblioteca
  l10n/                        # traduções: o texto em português é a chave (en.dart, ja.dart)
  screens/                     # início, descobrir, buscar, biblioteca, ajustes, playlist, player, conta,
                               # álbum/artista do YouTube Music (music_page.dart)
  widgets/                     # bichinhos (art.dart), caixas com traço (doodle.dart), mini player, barra do Windows
```

## Inspiração e próximos passos

A ideia vem do [Blazify](https://github.com/rajendra7169/blazify), um player aberto com várias
"roupas" de player. O KawaiiSongs **não usa código dele**: é um projeto novo, em Flutter, com um
único código para Android e Windows.

Ideias para as próximas versões:

- [x] Controles na notificação e tocar com a tela apagada no Android (`audio_service`)
- [ ] Ler título, artista e capa de dentro do arquivo (tags ID3/Vorbis)
- [ ] Achar sozinho as músicas do celular (MediaStore) em vez de copiar
- [x] Equalizador (Android)
- [x] Descobrir com sugestões do seu gosto, busca pela letra, inglês e japonês
- [ ] Equalizador no Windows
- [ ] Mais orelhinhas: um player em formato de rádio, de fita cassete...

## Licença

[MIT](LICENSE). As fontes Fredoka e Nunito usam a SIL Open Font License.
