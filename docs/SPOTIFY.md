# Tocar pelo Spotify (e pelo YouTube Music oficial)

O YouTube barra o áudio tocado fora dos apps dele. Por isso o KawaiiSongs pode
mandar o **app oficial** tocar as músicas, com a conta Premium de quem usa o
celular: sem anúncios, com a tela apagada e qualquer música. A busca, os
álbuns, o Descobrir, a fila, a letra e o histórico continuam no KawaiiSongs.

Escolha em **Ajustes › Tocar músicas online por**:

| Opção | Precisa de | Como fica |
|---|---|---|
| **Spotify** | App do Spotify instalado e logado. Premium para escolher a música e não ter anúncios | O Spotify toca; o KawaiiSongs mostra o tempo, pausa, pula e manda a próxima da fila |
| **YouTube Music** | App do YouTube Music instalado e logado. Premium para não ter anúncios e tocar com a tela apagada | Ao escolher uma música, o YouTube Music abre por um instante e começa a tocar; volte para o KawaiiSongs |
| **Direto do YouTube** | Nada | O YouTube costuma barrar |

O Spotify Grátis também funciona, mas com as regras dele: anúncios, modo
aleatório e limite de pulos.

## YouTube Music: dar a permissão (1 minuto)

1. Em **Ajustes**, escolha **YouTube Music** e toque em **Dar permissão**.
2. O Android abre **Acesso às notificações**. Ative o **KawaiiSongs** e confirme.
3. Volte para o app: aparece **Permissão dada**.

Essa permissão deixa o KawaiiSongs ver qual música o YouTube Music está tocando
e pausar/pular. O app não lê nenhuma notificação.

## Spotify: cadastro grátis, uma vez só (uns 10 minutos)

O Spotify exige que todo app que usa o kit oficial dele seja cadastrado. Quem
faz o cadastro é você (dono do app); depois é só pôr quem vai usar numa lista.

1. Entre em <https://developer.spotify.com/dashboard> com a sua conta do
   Spotify (aceite os termos se pedir).
2. Toque em **Create app** e preencha:
   - **App name**: `KawaiiSongs`
   - **App description**: `Player fofinho que toca pelo Spotify`
   - **Redirect URIs**: `spotify-sdk://auth` (exatamente assim) e toque em **Add**
   - **Which API/SDKs are you planning to use?**: marque **Android** e **Web API**
   - Aceite os termos e toque em **Save**.
3. No app criado, abra **Settings** › **Edit** e, na parte **Android packages**:
   - **Package name**: `app.kawaiisongs.kawaii_songs`
   - **SHA1 fingerprint**: a mesma SHA-1 da chave do app que você usou no
     cadastro do Google ([LOGIN-GOOGLE.md](LOGIN-GOOGLE.md), passo da chave:
     `keytool -list -v -keystore kawaiisongs.jks -alias kawaiisongs`).
   - Toque em **Add** e depois **Save**.
4. Ainda em **Settings**, copie o **Client ID** (não precisa do Client secret).
5. Abra **User Management** e adicione o nome e o e-mail **da conta do Spotify**
   de cada pessoa que vai usar (por exemplo, a sua irmã). Enquanto o app estiver
   em modo de desenvolvimento, só quem estiver nessa lista consegue conectar.
6. Coloque o Client ID no app, de um destes jeitos:
   - **No celular**: **Ajustes › Tocar músicas online por › Spotify**, campo
     **Client ID do Spotify**; ou
   - **Para todos os celulares de uma vez**: no GitHub do app, **Settings ›
     Secrets and variables › Actions › New repository secret**, nome
     `SPOTIFY_CLIENT_ID`, valor = o Client ID. O próximo app montado já vem
     com ele. (O Client ID não é senha; ele só identifica o app.)

7. Toque em **Entrar com Spotify** (logo abaixo, em Ajustes). O Spotify pede
   para permitir o KawaiiSongs: toque em **Concordo / Agree**. Deu certo quando
   aparece **Conectado ao Spotify: (seu nome)**. Se der erro, o **Detalhe**
   embaixo do botão diz o motivo (veja a tabela abaixo).

Com o Spotify escolhido, a **busca, os álbuns, os artistas e as playlists vêm
do Spotify** (o título da busca mostra "Spotify"). Se o Spotify não responder,
a busca volta a usar o YouTube Music.

## Se der errado

Em **Ajustes › Tocar músicas online por › Ver registro (log)** aparece o que o
app fez: o que buscou no Spotify, a faixa que escolheu, o que o Spotify
realmente tocou e o tipo de conta (Premium ou Grátis). O botão **Copiar** copia
tudo para mandar a quem estiver ajudando.

Se tocar uma música aleatória: o app do Spotify no celular está numa conta
**Grátis** (o botão Entrar com Spotify mostra "(Grátis)"). Entre no app do
Spotify com a conta Premium e toque em **Entrar de novo**.

O aviso do player (e o botão Entrar com Spotify) mostra um **Detalhe** pequenininho embaixo. Ele ajuda a achar o problema:

| O que aparece | O que fazer |
|---|---|
| "Falta o Client ID do Spotify" | Passo 6. |
| "O app do Spotify não está instalado" | Instale o Spotify e entre na conta. |
| "O Spotify não deixou conectar" com `AUTHENTICATION` ou `INVALID_CLIENT` | Confira o Client ID, o Redirect URI `spotify-sdk://auth`, o nome do pacote e a SHA-1 (passos 2 e 3), e se a conta está em **User Management** (passo 5). |
| "O Spotify não tocou… Premium" | No Spotify Grátis não dá para escolher a música exata. |
| "O Spotify não respondeu" com `/v1/me 403` | A conta não está em **User Management** (passo 5). |
| "Não achei … no Spotify" | Essa música não está no Spotify (ou tem outro nome lá). |
| "Falta a permissão para o KawaiiSongs acompanhar o YouTube Music" | Veja "YouTube Music: dar a permissão". |
