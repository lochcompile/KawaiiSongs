<div align="center">

<img src="docs/assets/icon.png" width="120" alt="Ícone do KawaiiSongs: uma coelhinha com uma nota musical" />

# KawaiiSongs

**Um player de música fofinho, moderno e sem anúncios, para Android e Windows,
com músicas do Spotify e das suas pastas.**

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

- **Busca e toca do Spotify (Android)**: a busca, os álbuns, os artistas e as playlists vêm do Spotify, com abas **Tudo, Músicas, Álbuns, Artistas e Playlists**, o "melhor resultado" em destaque e páginas de **álbum** e de **artista**. As músicas tocam pelo **app oficial do Spotify**, escondido no fundo, com a conta de quem usa (Premium: sem anúncios, com a tela apagada); a fila, a letra, o Descobrir e os controles ficam no KawaiiSongs. Login pelo botão **Entrar com Spotify** em Ajustes, **uma vez só**: a entrada fica salva e se renova sozinha. Veja [docs/SPOTIFY.md](docs/SPOTIFY.md). Um álbum ou playlist vira playlist sua com **Salvar como playlist**
- **Toque no nome do artista** no player ou na letra para abrir a página dele
- **Página do artista** no estilo do Spotify, só que fofa: foto, seguidores e gêneros; **Populares** (as 5 mais ouvidas, até 10 com "Ver mais", com a popularidade em coraçõezinhos); **Músicas que você curtiu** daquele artista; **Seguir** (o artista vai para **Biblioteca › Artistas**); e a **Discografia** separada em **Álbuns**, **Singles e EPs** e **Coletâneas**, mais **Aparece em**. O Spotify não informa o número de streams, só a popularidade (0 a 100)
- **Registro (log)** em **Ajustes › Spotify**: mostra o que o app buscou, o que mandou tocar e o que o Spotify tocou, com botão de copiar
- **Descobrir, com sugestões do seu gosto**: o app lembra o que você ouviu, até onde ouviu, o que pulou e o que pesquisou, e monta um mix "Feito pra você" com músicas novas parecidas, cada uma dizendo o porquê ("Porque você ouviu…"). Tem prateleiras por música, "Ouvidas recentemente", "Suas buscas" e um **✕ Não curti** que ensina o algoritmo. Tudo fica só no aparelho (veja [Como o Descobrir escolhe](#como-o-descobrir-escolhe))
- **Climas**: cartões (Lo-fi fofinho, J-pop, K-pop, Anime, City pop, Pop BR) que abrem uma busca
- **Busca pela letra ("Aparece na letra")**: lembra só de um pedaço? Escolha **Pela letra**, digite o trecho e o app procura, confere nas letras e mostra a linha onde ele aparece
- **Toca com a tela apagada no Android**: continua em segundo plano, com controles na notificação, na tela de bloqueio e no fone Bluetooth; pausa sozinho numa ligação ou se o fone desconectar. Tocar na notificação do KawaiiSongs abre a tela "Tocando agora" (mesmo com o app fechado). O Spotify toca só por trás: se a tela dele abrir por cima, o KawaiiSongs volta para a frente. Enquanto o Spotify toca, o KawaiiSongs toca um silêncio junto (sem atrapalhar o Spotify), porque o Android deixa como principal a notificação de quem começou a tocar som por último. O Spotify sempre mostra a notificação dele também (é regra do app dele); para esconder, dá para desligar as notificações do Spotify nos ajustes do Android
- **Repetir ou seguir?**: um botãozinho no player mostra o que acontece quando a música acaba e deixa escolher: seguir com músicas parecidas, parar no fim, repetir a fila ou repetir esta música. A escolha fica salva
- **Equalizador** (Android): 6 jeitos prontos (Normal, Grave fofinho, Voz clarinha, Pop, Lo-fi quentinho, Brilhinho) ou "Do meu jeito", faixa por faixa. Fica em **Ajustes** e no player. No Windows, use o equalizador do sistema
- **42 idiomas**, guardadinhos numa pastinha em **Ajustes › Idioma** (ou segue o idioma do aparelho): português, inglês, japonês, espanhol, francês, italiano, romeno, alemão, holandês, africâner, sueco, islandês, irlandês, escocês (Scots), latim, esperanto, polonês, lituano, estoniano, russo, mongol, armênio, hebraico, iídiche, ladino (judeu-espanhol), árabe, farsi, coreano, mandarim, cantonês, niueano, guarani, nheengatu, hunsrik e toki pona. E línguas de filmes, séries e jogos: alto valiriano, klingon, na'vi, quenya e sindarin (as élficas do Tolkien), mandaloriano (mando'a) e simlish (que não tem sentido de propósito). Essas línguas inventadas têm poucas palavras, então parte do texto é aproximada. Hebraico, iídiche, árabe e farsi viram da direita para a esquerda. As traduções foram feitas sem revisão de falantes nativos: correções são bem-vindas
- **Toca suas músicas**: MP3, M4A, AAC, FLAC, OGG, OPUS e WAV (e WMA no Windows)
- **Letras sincronizadas** (também nas músicas do Spotify): a linha que está tocando aparece num balãozinho de conversa, falada pelo bichinho da música, e a letra inteira rola sozinha (toque numa linha para pular até ela). Vêm do [LRCLIB](https://lrclib.net), um banco aberto e gratuito, ou de um arquivo `.lrc` com o mesmo nome ao lado da música
- **Fila de verdade**: tocar a partir de qualquer música, próxima/anterior, aleatório, repetir tudo ou uma. O **|◀** volta ao começo da música (ou para a anterior, nos 3 primeiros segundos); no fim da fila, o **▶|** e o fim da música ligam o **rádio**: músicas parecidas (do mesmo artista, pelo Spotify) entram na fila e a música continua
- **Curtidas, recentes e novidades** na tela inicial
- **Playlists**: criar com ideias de nome e já sair pondo músicas (busca no Spotify e na biblioteca, com **+** e **✓**); capa com as capinhas das músicas, total de músicas e de tempo; **arrastar** para mudar a ordem, **deslizar** para tirar (com **Desfazer**), renomear e apagar; **Sugestões para esta playlist** com músicas parecidas; no **…** de uma música, o ✓ mostra em quais playlists ela já está
- **Busca** na sua biblioteca e no Spotify ao mesmo tempo, com as buscas recentes à mão
- **Timer de soneca**: 5 a 60 minutos e a música pausa sozinha
- **23 temas fofos** (à mostra em Ajustes) com um **botão de tema** no topo: tocar troca para o próximo (com animação suave das cores), segurar abre a lista. Fica salvo
- **15 fontes** numa pastinha em Ajustes: 9 fofinhas (Fredoka, Baloo, Comfortaa, Quicksand, Mali, Sniglet, Grandstander, Patrick Hand, Chewy) e 6 pixeladas (Pixelify Sans, Press Start 2P, VT323, Silkscreen, Jersey 10, DotGothic16). Cada uma aparece escrita nela mesma
- **12 climas/gêneros** no Início e na Busca (lo-fi, J-pop, K-pop, anime, city pop, pop BR, Vocaloid, indie, rock, MPB, games e para estudar), ocupando a tela toda no computador
- **Tamanho da interface**: Smol, Padrão, Comfy ou Big. Botões, ícones e letras mudam juntos
- **Visual kawaii com traço (*lineart*)**: caixas contornadas com sombra carimbada, fundo de bolinhas que desliza, rabisquinhos flutuando, polaroides com fita adesiva e janelinhas com barra de título; no player, o fundo puxa para a cor da capinha
- **Capinhas**: a do Spotify quando a música é online; nas locais, uma cor pastel e um desenho (coração, estrela, nuvem, lua ou cereja)
- **Bichinhos em traço** (coelhinha, gatinho, ursinho, pandinha e pintinho, desenhos originais) que piscam, mexem as orelhas e pulam enquanto a música toca; cada música ganha o seu, e o botão de tocar tem orelhinhas de coelho
- **Dois layouts**: navegação embaixo no celular; barra lateral, painel *Tocando agora* e barra de player no computador
- Sem anúncios e sem rastreio: biblioteca, curtidas, playlists e histórico ficam no aparelho (dá para apagar o histórico no Descobrir). O login do Spotify é o oficial; o app não vê a senha

## Como o Descobrir escolhe

Não tem servidor nem conta: o "algoritmo" roda no próprio aparelho, em
[`lib/services/discover_service.dart`](lib/services/discover_service.dart).

1. **Seu gosto.** Cada música ganha um peso: tocar várias vezes e ouvir até o fim somam, pular nos
   primeiros segundos tira, e o que você ouviu há muito tempo vale menos (meia-vida de umas semanas).
   Curtidas valem bastante, músicas em playlists um pouco. As buscas viram palavras do gosto (lofi,
   anime…). Os pesos das músicas somam nos artistas; cada "Não curti" desconta do artista.
2. **Sementes.** Sorteia, com mais chance para as de peso maior, até 5 músicas, 2 artistas e 2 buscas.
   O sorteio faz o mix variar a cada atualização.
3. **Candidatas.** Para cada música-semente pega outras do mesmo artista no Spotify (o Spotify não
   deixa apps novos usarem as recomendações dele); para artistas e buscas, uma busca no Spotify. Tira o que você já conhece (mesmo com outro nome, como "(Lyric Video)"), o que você
   dispensou e o que não é música (react, tutorial, podcast…).
4. **Nota.** Quanto mais no topo das relacionadas e quanto mais forte a semente, maior a nota. Quem
   aparece por várias sementes ganha bônus, artistas que você curte sobem, os dispensados descem, e
   uma sugestão que já apareceu muitas vezes sem você tocar vai cedendo o lugar.
5. **Variedade.** No máximo 2 músicas por artista e 6 por semente, num mix de até 30.

As sugestões se atualizam sozinhas depois de 6 horas ou de 8 músicas novas, ou no botão de atualizar.

## Sobre o Spotify

O KawaiiSongs usa só caminhos oficiais do Spotify: o kit
[spotify_sdk](https://pub.dev/packages/spotify_sdk) (App Remote) para mandar o app do Spotify tocar,
pausar e pular, e a [Web API](https://developer.spotify.com/documentation/web-api) para a busca, os
álbuns, os artistas e as playlists. O som vem do app do Spotify: o Spotify não entrega o áudio para
outros apps. No **Android** o KawaiiSongs usa o kit oficial; no **Windows**, o login abre no navegador
e a música toca no app do Spotify do computador (aberto sozinho, minimizado), comandado pela
[API oficial](https://developer.spotify.com/documentation/web-api/reference/start-a-users-playback).
Para escolher a música é preciso ter Premium. Veja [docs/SPOTIFY.md](docs/SPOTIFY.md).

O app do Spotify só conta a posição da música quando algo muda (pausa, pulo); entre uma notícia e
outra o KawaiiSongs conta o tempo sozinho, para a letra andar junto.

Para a música começar mais rápido, o KawaiiSongs já conversa com o Spotify assim que abre (e quando
volta para a frente), desde que a conta esteja conectada.

**A notificação do Spotify.** Enquanto toca, o Spotify sempre mostra a notificação dele, e nenhum outro
app consegue esconder. Para ficar só a do KawaiiSongs, toque em **Ajustes › Esconder a notificação do
Spotify**: abre a tela do Android onde dá para desligar as notificações do Spotify. A música continua
tocando normalmente.

## Os 23 temas

| # | Tema | Clima |
|---|------|-------|
| 1 | **Morango com Leite** | Rosa pastel, creme e bochechas coradas (padrão) |
| 2 | **Lavanda Sonhadora** | Lilás, azul-bebê e nuvens |
| 3 | **Menta & Pêssego** | Verde-menta fresquinho com toques de pêssego |
| 4 | **Bolinho de Mel** | Amarelo-manteiga, mel e pêssego |
| 5 | **Coelhinho da Meia-Noite** | Modo escuro: céu roxo, estrelinhas e rosa neon |
| 6 | **Marshmallow de Unicórnio** | Arco-íris pastel (bolinhas do fundo coloridas), nuvenzinhas e muito brilho. Tem um unicórnio de bichinho |
| 7 | **Céu de Algodão** | Azul-bebê, nuvens fofinhas e um solzinho tímido |
| 8 | **Conchinha de Sereia** | Água-marinha, conchinhas e pérolas |
| 9 | **Algodão-Doce** | Rosa e azul, como no parquinho |
| 10 | **Chuva de Sakura** | Pétalas de cerejeira e chá verde |
| 11 | **Chocolate Quente** | Cacau, chantilly e marshmallow |
| 12 | **Limonada Rosa** | Limão-siciliano com morango |
| 13 | **Galáxia de Bolso** | Modo escuro: azul-noite, planetinhas e ciano |
| 14 | **Matcha Latte** | Verde matcha, leitinho e doce de feijão |
| 15 | **Morceguinho Fofo** | Modo escuro: roxo, abóbora e muita fofura |
| 16 | **Dragãozinho de Fogo** | Modo escuro: preto, vermelho-fogo e dourado. Tem um dragãozinho preto de chifres dourados |
| 17 | **Floresta que Brilha** | Modo escuro: os bichinhos ficam azuis e as plantinhas brilham no escuro |
| 18 | **Rosa Gótica** | Modo escuro: vinho, preto e prata, com rosas e um morceguinho de dentinhos |
| 19 | **Galáxia Bem Distante** | Modo escuro: espaço sem fim, estrelinhas e brilho de neon |
| 20 | **Escola de Magia** | Pergaminho, vinho e dourado, com uma corujinha |
| 21 | **Coelhinha Rebelde** | Lilás-acinzentado, com detalhes pretos e rosinha. Tem uma coelhinha de capuz preto |
| 22 | **Capuzinho Rosa** | Branco e rosa, com uma coelhinha de capuz rosa e florzinha |
| 23 | **Sapinho do Lago** | Verde-sapinho, branco e azul-lagoa, com um sapinho de bochechas rosadas |

Há um protótipo interativo (abra no navegador, troque de tema e toque nas músicas) em
[`docs/prototipo/index.html`](docs/prototipo/index.html), mockups em [`docs/mockups`](docs/mockups) e
capturas do app de verdade em [`docs/screenshots`](docs/screenshots). As cores ficam em
[`lib/theme/kawaii_theme.dart`](lib/theme/kawaii_theme.dart): para criar mais um tema, copie um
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
> (`ANDROID_KEYSTORE_BASE64` e `ANDROID_KEYSTORE_PASSWORD`; veja [docs/CHAVE-ANDROID.md](docs/CHAVE-ANDROID.md)).
> Assim as atualizações instalam por cima, sem desinstalar. Sem esses Secrets, sai com a chave de debug.

## Rodar no seu computador

Precisa do [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou mais novo.

```bash
flutter pub get
flutter run -d windows        # no Windows (precisa do Visual Studio com "Desktop C++")
flutter run -d <seu-celular>  # Android com depuração USB ligada
flutter test                  # 132 testes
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
  theme/kawaii_theme.dart      # os 23 temas
  theme/fonts.dart             # as 15 fontes e os tamanhos da interface
  models/song.dart             # música, leitura do nome do arquivo, capinha
  models/music.dart            # álbum, artista, playlist e busca do catálogo
  services/
    library_service.dart       # biblioteca, curtidas, playlists, importar (salvo no aparelho)
    player_service.dart        # fila, aleatório, repetir, timer de soneca
    remote_player.dart         # tocar pelo app do Spotify e acompanhar (posição contínua)
    spotify_remote.dart        # pelo Spotify (kit oficial + login)
    spotify_catalog.dart       # busca, álbuns, artistas e playlists do Spotify
    online_music.dart          # o que o catálogo online oferece (para os testes trocarem)
    app_log.dart               # o registro (log) de Ajustes
    audio_backend.dart         # tocador: just_audio no Android, audioplayers no Windows
    media_handler.dart         # segundo plano, notificação e tela de bloqueio (audio_service)
    equalizer_service.dart     # jeitos prontos e "Do meu jeito"
    history_service.dart       # o que foi ouvido, pulado e pesquisado (no aparelho)
    discover_service.dart      # o algoritmo do Descobrir
    lyrics_search.dart         # "Aparece na letra"
    settings_service.dart      # tema, fonte, tamanho, idioma e Client ID do Spotify
  l10n/                        # traduções: o texto em português é a chave (en.dart, ja.dart, ko.dart…)
  screens/                     # início, descobrir, buscar, biblioteca, ajustes, playlist, player,
                               # registro, álbum do Spotify (music_page.dart),
                               # página do artista (artist_page.dart)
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
- [x] Descobrir com sugestões do seu gosto, busca pela letra, 42 idiomas
- [ ] Equalizador no Windows
- [ ] Mais orelhinhas: um player em formato de rádio, de fita cassete...

## Licença

[MIT](LICENSE). As fontes ficam em [`assets/fonts`](assets/fonts), cada uma com a sua licença ao
lado: quase todas usam a SIL Open Font License; a Chewy usa a Apache License 2.0.
