# A chave de assinatura do Android

O APK precisa ser sempre assinado com a **mesma chave**:

- para as atualizações instalarem por cima, sem desinstalar;
- porque o Spotify confere a "impressão digital" (SHA-1) dessa chave no login
  (veja [SPOTIFY.md](SPOTIFY.md), passo 3).

Crie a chave uma vez e guarde bem o arquivo e a senha.

## 1. Criar a chave

No seu computador, abra um terminal. O `keytool` vem com o Java ou com o
Android Studio, em `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`.
Rode:

```
keytool -genkeypair -v -keystore kawaiisongs.jks -alias kawaiisongs -keyalg RSA -keysize 2048 -validity 10000
```

Escolha uma senha e responda às perguntas (pode ser só o seu nome). Depois veja
a SHA-1 da chave:

```
keytool -list -v -keystore kawaiisongs.jks -alias kawaiisongs
```

Copie a linha **SHA1:** (algo como `AB:CD:12:...`). É ela que vai no painel do
Spotify.

## 2. Colocar a chave no GitHub

No repositório, vá em **Settings → Secrets and variables → Actions** e crie:

| Nome | Valor |
|---|---|
| `ANDROID_KEYSTORE_PASSWORD` | a senha da chave |
| `ANDROID_KEYSTORE_BASE64` | o arquivo `kawaiisongs.jks` em texto (veja abaixo) |
| `SPOTIFY_CLIENT_ID` | (opcional) o Client ID do Spotify, para já vir no app |

Para transformar a chave em texto, no **PowerShell** do Windows, na pasta do
arquivo:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("kawaiisongs.jks")) | Set-Clipboard
```

Isso copia o texto. Cole em `ANDROID_KEYSTORE_BASE64`. No Linux ou macOS, use
`base64 -w0 kawaiisongs.jks`.

Sem esses Secrets, o APK sai assinado com uma chave de teste, que muda a cada
máquina: aí o login do Spotify não bate com a SHA-1 cadastrada.
