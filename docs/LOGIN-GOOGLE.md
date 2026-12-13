# Ligar o "Entrar com Google" ♡

Com o login, a pessoa toca em **Biblioteca → nuvenzinha (Trazer do YouTube Music) → Entrar com Google** e traz as playlists e as músicas curtidas do YouTube Music para o KawaiiSongs. Depois disso tudo toca pelo app, sem anúncios.

O app usa o caminho oficial do Google (API do YouTube, **só leitura**). Ele não muda nada na conta e guarda as músicas só no aparelho.

Para isso o app precisa de "chaves" do Google Cloud. Essa parte é feita uma vez só, por quem monta o app (você). Leva uns 20 minutos.

---

## 1. Criar o projeto no Google Cloud

1. Entre em <https://console.cloud.google.com> com a sua conta Google.
2. No topo, clique no seletor de projetos → **Novo projeto** → nome `KawaiiSongs` → **Criar**.
3. Com o projeto selecionado, vá em **APIs e serviços → Biblioteca**, procure **YouTube Data API v3** e clique em **Ativar**.

## 2. Tela de permissão (o que aparece na hora de entrar)

Vá em **APIs e serviços → Tela de permissão OAuth** (às vezes aparece como **Google Auth Platform**).

1. **Branding / Informações do app**: nome `KawaiiSongs`, seu e-mail de suporte e seu e-mail de contato.
2. **Público (Audience)**: tipo **Externo**. Deixe em **Teste** (*Testing*).
3. Em **Usuários de teste**, adicione o Gmail da sua mãe e o seu. Até 100 contas podem entrar enquanto o app estiver em teste, e só essas contas conseguem fazer login.
4. **Acesso a dados (Data access)** → **Adicionar escopos** → marque `.../auth/youtube.readonly` → **Salvar**.

> Em modo de teste, o Google mostra um aviso "O Google não verificou este app". É normal. Toque em **Continuar**.
> Nesse modo o login vale por 7 dias. Depois disso, é só entrar de novo para trazer playlists novas. As músicas já trazidas continuam no app.

## 3. A chave de assinatura do Android

O login do Google no Android só funciona se o APK for sempre assinado com a **mesma chave**, cadastrada no Google Cloud. Crie a sua chave uma vez e guarde bem o arquivo e a senha.

No seu computador, abra um terminal. O `keytool` vem com o Java ou com o Android Studio, em `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`. Rode:

```
keytool -genkeypair -v -keystore kawaiisongs.jks -alias kawaiisongs -keyalg RSA -keysize 2048 -validity 10000
```

Escolha uma senha e responda às perguntas (pode ser só o seu nome). Depois veja a "impressão digital" SHA-1 da chave:

```
keytool -list -v -keystore kawaiisongs.jks -alias kawaiisongs
```

Copie a linha **SHA1:** (algo como `AB:CD:12:...`).

## 4. Criar os três clientes OAuth

Em **APIs e serviços → Credenciais → Criar credenciais → ID do cliente OAuth**, crie estes três:

| Tipo | Preencha | Guarde |
|---|---|---|
| **Android** | Nome do pacote: `app.kawaiisongs.kawaii_songs`<br>SHA-1: a do passo 3 | (nada, só precisa existir) |
| **Aplicativo da Web** | Só o nome (`KawaiiSongs web`), sem endereços | o **ID do cliente** |
| **App para computador** | Só o nome (`KawaiiSongs Windows`) | o **ID do cliente** e a **chave secreta** |

O Android usa o ID do cliente **da Web**. Parece estranho, mas é assim que o login do Android funciona.

## 5. Colocar as chaves no GitHub

No repositório, vá em **Settings → Secrets and variables → Actions**.

Os IDs dos clientes (Web e para computador) não são segredo: ficam no código, em
`lib/services/google_account.dart` (`GoogleConfig`). Se você fizer seu próprio projeto no Google Cloud,
troque os dois IDs lá.

Na aba **Secrets**, crie:

| Nome | Valor |
|---|---|
| `GOOGLE_DESKTOP_CLIENT_SECRET` | chave secreta do cliente para computador |
| `ANDROID_KEYSTORE_PASSWORD` | a senha da chave do passo 3 |
| `ANDROID_KEYSTORE_BASE64` | o arquivo `kawaiisongs.jks` em texto (veja abaixo) |

Para transformar a chave em texto, no **PowerShell** do Windows, na pasta do arquivo:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("kawaiisongs.jks")) | Set-Clipboard
```

Isso copia o texto. Cole em `ANDROID_KEYSTORE_BASE64`. No Linux ou macOS, use `base64 -w0 kawaiisongs.jks`.

## 6. Montar e instalar

1. Na aba **Actions** do GitHub, abra **Build KawaiiSongs** → **Run workflow**. Ou envie qualquer mudança para o `main`.
2. No fim, baixe **KawaiiSongs-android** (APK) e **KawaiiSongs-windows** (zip).
3. **Importante no celular:** o APK agora é assinado com a chave nova. Por isso, **desinstale a versão antiga** antes de instalar esta, senão o Android recusa. As playlists do YouTube Music voltam com um toque. Músicas do próprio aparelho precisam ser adicionadas de novo.

## Usando

1. **Biblioteca → ícone da nuvenzinha** (ou **Trazer do YouTube Music** na tela inicial vazia).
2. **Entrar com Google** → escolher a conta → **Continuar**.
3. **Trazer tudo**, ou **Trazer** só nas playlists que quiser. As curtidas do YouTube viram as curtidas do app, e cada playlist vira uma playlist com o mesmo nome.

No Windows, o login abre no navegador. Depois de entrar, aparece "Pronto!" e é só voltar para o app. Lá o login não fica salvo: ao fechar o app, ele é esquecido, mas as músicas trazidas ficam.

## Se der problema

| O que aparece | O que fazer |
|---|---|
| "Esta versão do app foi montada sem as chaves do Google" | As variáveis do passo 5 não chegaram no build. Confira os nomes e monte de novo. |
| A janelinha do Google fecha sozinha ou dá erro 10 / "developer error" (Android) | A SHA-1 ou o nome do pacote do cliente Android não batem com a chave usada no APK. |
| "Acesso bloqueado: o app não concluiu a verificação" | A conta não está em **Usuários de teste** (passo 2). |
| "A API do YouTube não está ligada" | Ative a **YouTube Data API v3** (passo 1). |
| "O limite diário de importação acabou" | A cota grátis é de 10.000 unidades por dia, o que dá para trazer umas 200 mil músicas. Tente no dia seguinte. |

### Limites

- Mixes automáticos do YouTube Music ("Supermix", "Minha Mix") não aparecem pela API oficial, só as playlists que a pessoa criou ou salvou e as músicas curtidas.
- No máximo 1.500 músicas por playlist.
- Para liberar o login para qualquer pessoa, e não só para os usuários de teste, o Google pede uma verificação do app.
