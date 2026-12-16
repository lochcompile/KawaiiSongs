# Tocar pelo Spotify

O KawaiiSongs usa o **Spotify** para tudo o que é online:

- a **busca**, os **álbuns**, os **artistas** e as **playlists** vêm do Spotify;
- as músicas **tocam pelo app oficial do Spotify**, escondido no fundo, com a
  conta de quem usa o celular. Com Premium: sem anúncios, com a tela apagada e
  qualquer música;
- a fila, a letra sincronizada, o Descobrir, o histórico e os controles ficam
  no KawaiiSongs. Não precisa abrir o Spotify.

O Spotify não entrega o som das músicas para outros apps (é protegido), por
isso quem toca é o app dele. O Spotify Grátis também funciona, mas com as
regras dele: anúncios, modo aleatório e limite de pulos.

No **Windows** também dá: o login abre no navegador e as músicas tocam no
**app do Spotify do computador** (o KawaiiSongs abre ele sozinho, minimizado,
e manda tocar pela API oficial do Spotify). Para escolher a música é preciso
ter **Premium**.

## Spotify: cadastro grátis, uma vez só (uns 10 minutos)

O Spotify exige que todo app que usa o kit oficial dele seja cadastrado. Quem
faz o cadastro é você (dono do app); depois é só pôr quem vai usar numa lista.

1. Entre em <https://developer.spotify.com/dashboard> com a sua conta do
   Spotify (aceite os termos se pedir).
2. Toque em **Create app** e preencha:
   - **App name**: `KawaiiSongs`
   - **App description**: `Player fofinho que toca pelo Spotify`
   - **Redirect URIs**: `spotify-sdk://auth` (exatamente assim) e toque em **Add**;
     para o Windows, adicione também `http://127.0.0.1:43519/callback` e toque em **Add**
   - **Which API/SDKs are you planning to use?**: marque **Android** e **Web API**
   - Aceite os termos e toque em **Save**.
3. No app criado, abra **Settings** › **Edit** e, na parte **Android packages**:
   - **Package name**: `app.kawaiisongs.kawaii_songs`
   - **SHA1 fingerprint**: a SHA-1 da chave que assina o app (veja
     [CHAVE-ANDROID.md](CHAVE-ANDROID.md):
     `keytool -list -v -keystore kawaiisongs.jks -alias kawaiisongs`).
   - Toque em **Add** e depois **Save**.
4. Ainda em **Settings**, copie o **Client ID** (não precisa do Client secret).
5. Abra **User Management** e adicione o nome e o e-mail **da conta do Spotify**
   de cada pessoa que vai usar (por exemplo, a sua irmã). Enquanto o app estiver
   em modo de desenvolvimento, só quem estiver nessa lista consegue conectar.
6. Coloque o Client ID no app, de um destes jeitos:
   - **No celular**: **Ajustes › Spotify**, campo **Client ID do Spotify**; ou
   - **Para todos os celulares de uma vez**: no GitHub do app, **Settings ›
     Secrets and variables › Actions › New repository secret**, nome
     `SPOTIFY_CLIENT_ID`, valor = o Client ID. O próximo app montado já vem
     com ele. (O Client ID não é senha; ele só identifica o app.)

7. Toque em **Entrar com Spotify** (logo abaixo, em Ajustes). O Spotify pede
   para permitir o KawaiiSongs: toque em **Concordo / Agree**. Deu certo quando
   aparece **Conectado ao Spotify: (seu nome)**. Se der erro, o **Detalhe**
   embaixo do botão diz o motivo (veja a tabela abaixo).

   Só precisa entrar **uma vez**: o login fica guardado no aparelho e se renova
   sozinho (o jeito oficial do Spotify para apps de celular, chamado PKCE), sem
   abrir a tela do Spotify de novo. Para desconectar, toque em **Sair**. Se você
   tirar o acesso do KawaiiSongs na sua conta do Spotify, o app pede para
   entrar de novo.

Pronto: busque, toque e pronto. No player, tocar no **nome do artista** abre a
página dele.

## Se der errado

Em **Ajustes › Spotify › Ver registro (log)** aparece o que o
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
| "Não achei … no Spotify" | Essa música não está no Spotify (ou tem outro nome lá). Acontece com músicas guardadas de antes, que vinham do YouTube. |

## No Windows

1. No painel do Spotify (<https://developer.spotify.com/dashboard>), abra o app
   KawaiiSongs › **Settings** › **Edit** e, em **Redirect URIs**, adicione
   `http://127.0.0.1:43519/callback` (exatamente assim). Toque em **Add** e
   depois em **Save**.
2. Instale o app do Spotify no computador e entre na conta.
3. No KawaiiSongs, abra **Ajustes › Spotify** e toque em **Entrar com Spotify**.
   O navegador abre a página do Spotify: toque em **Concordo / Agree**. Quando
   aparecer "Pronto! Pode voltar para o KawaiiSongs", volte ao app.
4. Toque numa música: se o Spotify do computador estiver fechado, o KawaiiSongs
   abre ele minimizado e manda tocar.

| O que aparece | O que fazer |
|---|---|
| "INVALID_CLIENT: Invalid redirect URI" no navegador | Falta o Redirect URI `http://127.0.0.1:43519/callback` no painel (passo 1). |
| "A porta 43519 do computador está ocupada" | Feche o outro KawaiiSongs aberto e tente de novo. |
| "Abra o app do Spotify no computador e entre na conta" | Abra o Spotify, entre na conta e toque na música de novo. |
| "Para escolher a música é preciso ter o Spotify Premium" | A API do Spotify só deixa outro app escolher a música com Premium. |
