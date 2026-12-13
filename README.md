<div align="center">

<img src="docs/assets/icon.png" width="120" alt="Ícone do KawaiiSongs: uma coelhinha com uma nota musical" />

# KawaiiSongs

**Um player de música fofinho, moderno e sem anúncios, para Android e Windows.**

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

- **Toca suas músicas**: MP3, M4A, AAC, FLAC, OGG, OPUS e WAV (e WMA no Windows)
- **Fila de verdade**: tocar a partir de qualquer música, próxima/anterior, aleatório, repetir tudo ou uma
- **Curtidas, recentes e novidades** na tela inicial
- **Playlists**: criar, apagar, pôr e tirar músicas
- **Busca** por título ou artista
- **Timer de soneca**: 5 a 60 minutos e a música pausa sozinha
- **5 temas fofos** com troca instantânea (fica salvo)
- **Capinhas geradas**: cada música ganha uma cor pastel e um desenho (coração, estrela, nuvem, lua ou cereja)
- **Coelhinha mascote** que dança enquanto a música toca (no Windows)
- **Dois layouts**: navegação embaixo no celular; barra lateral, painel *Tocando agora* e barra de player no computador
- Sem conta, sem anúncios, sem rastreio: tudo fica no aparelho

## Os 5 temas

| # | Tema | Clima |
|---|------|-------|
| 1 | **Morango com Leite** | Rosa pastel, creme e bochechas coradas (padrão) |
| 2 | **Lavanda Sonhadora** | Lilás, azul-bebê e nuvens |
| 3 | **Menta & Pêssego** | Verde-menta fresquinho com toques de pêssego |
| 4 | **Bolinho de Mel** | Amarelo-manteiga, mel e pêssego |
| 5 | **Coelhinho da Meia-Noite** | Modo escuro: céu roxo, estrelinhas e rosa neon |

Os mockups de cada tema (Android e Windows) estão em [`docs/mockups`](docs/mockups), e as capturas do
app de verdade em [`docs/screenshots`](docs/screenshots). As cores ficam em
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
flutter test                  # 27 testes
```

Para atualizar as capturas do README:

```bash
KAWAII_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

## Como usar

1. Toque em **Adicionar músicas** (no Windows também dá para **Adicionar pasta**).
2. Nomes no formato `Artista - Título.mp3` viram artista e título automaticamente.
3. Toque no coração para curtir e no **…** para tocar depois, pôr numa playlist ou tirar da biblioteca.
4. Em **Temas**, escolha a roupinha do app.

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
    audio_backend.dart         # tocador (audioplayers); trocável nos testes
    settings_service.dart      # tema escolhido
  screens/                     # início, buscar, biblioteca, temas, playlist, player
  widgets/                     # coelhinha, capinhas, mini player, barra do Windows
```

## Inspiração e próximos passos

A ideia vem do [Blazify](https://github.com/rajendra7169/blazify), um player aberto com várias
"roupas" de player. O KawaiiSongs **não usa código dele**: é um projeto novo, em Flutter, com um
único código para Android e Windows.

O Blazify também toca músicas do YouTube Music; o KawaiiSongs, por enquanto, toca **só arquivos
locais**. Ideias para as próximas versões:

- [ ] Controles na notificação e tocar com a tela apagada no Android (`audio_service`)
- [ ] Ler título, artista e capa de dentro do arquivo (tags ID3/Vorbis)
- [ ] Achar sozinho as músicas do celular (MediaStore) em vez de copiar
- [ ] Letras sincronizadas (.lrc)
- [ ] Equalizador
- [ ] Mais orelhinhas: um player em formato de rádio, de fita cassete...

## Licença

[MIT](LICENSE). As fontes Fredoka e Nunito usam a SIL Open Font License.
