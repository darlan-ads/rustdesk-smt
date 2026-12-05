# Visual SMT no cliente (tema, fonte, logo, ícones)

O cliente Flutter usa o design system do smt_web (`src/lib/theme.ts`,
`src/styles.css`, `src/components/Logo.tsx`). Este documento diz o que foi
portado, onde mudar e como regenerar logos e ícones.

Prévia estática: abra `smt/branding/previa.html` no navegador (direto do
repositório; ela lê a fonte, as logos e os ícones dos caminhos reais do app).

## Onde está cada coisa

| O quê | Arquivo |
|---|---|
| Paleta, fonte, raios e ajustes do tema | `flutter/lib/smt/smt_theme.dart` (`SmtColors`, `SmtTheme`, `comMarcaSmt()`) |
| Gancho no tema do upstream | `flutter/lib/common.dart`: constantes de `MyTheme` apontam para `SmtColors`, e `lightTheme`/`darkTheme` terminam em `.comMarcaSmt()` |
| Cartão de ID/senha e largura da coluna da esquerda | `flutter/lib/smt/smt_home.dart`, chamado de `flutter/lib/desktop/pages/desktop_home_page.dart` |
| Fonte Poppins (400/500/600/700) + licença OFL | `flutter/assets/fonts/poppins/`, declarada em `flutter/pubspec.yaml` |
| Fontes vetoriais da marca | `smt/branding/src/*.svg` |
| Gerador de PNG/ICO/ICNS | `smt/branding/gerar-icones.sh` |

O `common.dart` do upstream foi alterado o mínimo possível (um `import`, oito
constantes e dois `.comMarcaSmt()`), para que versões novas do RustDesk entrem
com poucos conflitos. As linhas `static ThemeData lightTheme = ThemeData(` e
`static ThemeData darkTheme = ThemeData(` ficaram intactas de propósito: o
script `.github/patches/apply_flutter_3.44_source_patches.sh` (builds arm64)
procura por elas.

## Tokens usados

Valores iguais aos do smt_web. Mudou lá, mude em `SmtColors`.

- **Vermelho SMT** `smt50`…`smt950`; a cor da marca é `smt600` `#9F2D26`.
- **Ink** (cinza-azulado) `ink25`…`ink950`; texto `ink800` `#323A45`, fundo
  das telas `ink50` `#F1F3F7`, borda/divisor `ink200`.
- **Semânticas**: erro `#D32F2F` (mais frio que o vermelho da marca), sucesso
  `#387E18`, alerta `#A84D0D`, info `#1C5F96`.
- **Raio**: 8 (botões, campos), 12 (cartões), 14 (diálogos), 10 (menus), 6
  (tooltip).
- **Fonte**: Poppins embutida, sem Google Fonts em runtime. Caracteres que ela
  não tem (cirílico, CJK, árabe…) caem em `Segoe UI`/`Helvetica Neue`/`Roboto`/
  `Noto Sans`/`DejaVu Sans` e, se faltar, na fonte do sistema.
- **Botões** sem caixa alta (o Flutter já não muda a caixa) e sem sombra.

### Como as constantes do upstream foram mapeadas

| `MyTheme.` | Antes | Agora | Onde aparece |
|---|---|---|---|
| `accent` | `#0071FF` | `smt600` | traço do ID, ícones de destaque, checkbox, aba ativa, hover da barra remota |
| `accent50` / `accent80` | azul com alfa | `smt600` com o mesmo alfa | |
| `button` | `#2C8CFF` | `smt500` | botões próprios do RustDesk, barra da sessão remota |
| `grayBg` | `#EFEFF2` | `ink50` | fundo da coluna da esquerda, campos preenchidos |
| `border` / `hoverBorder` | `#CCC` / `#999` | `ink200` / `ink300` | |
| `darkGray` | `#949494` | `ink400` | texto secundário |

Ficaram como estavam: `idColor` e `cmIdColor` (só mobile/CM), `canvasColor`
(fundo da tela remota), `dark`, as cores de link (azul) e as dos ícones de
mensagem (sucesso/erro/info).

### Claro e escuro

| | Claro | Escuro |
|---|---|---|
| Fundo da tela | branco (painel direito), `ink50` (coluna) | `ink950`, coluna `ink900` |
| Cartão de ID | branco, borda `ink200` | `ink950`, borda `ink800` |
| primary | `smt600` (branco sobre ele 7,3:1) | `smt400` (4,6:1 sobre `ink950`) |
| Botão principal | `smt600` | `smt500` (texto branco 5,3:1) |
| Texto | `ink800` (10,3:1 sobre `ink50`); secundário `ink500` (4,7:1) | branco do Material |
| Tooltip | fundo `ink900`, texto branco 12/500 | padrão do Material |

## Logos e ícones

Fonte única: os paths de `Logo.tsx` (logo SMT 2024), copiados para
`smt/branding/src/`:

- `logo-claro.svg`: "S" vermelho `#AF2233` + "smt systems" grafite (variante
  `original`), para fundo claro.
- `logo-escuro.svg`: tudo branco (variante `branca`), para fundo escuro.
- `emblema.svg`: o recorte `soMarca` (só o emblema), com o "S" preenchido de
  branco como no favicon do smt_web, para ler igual em fundo claro e escuro.
- `icone.svg`: o emblema com ~4% de margem, base de todos os ícones do app.
- `icone-mac.svg`: o emblema num "squircle" branco na grade de ícones do macOS.
- `tray-mac-preto.svg` / `tray-mac-branco.svg`: silhueta para a barra de menus
  do macOS (imagem "template": o sistema só usa o alfa).

### Arquivos gerados e quem os lê

| Arquivo | Tamanhos | Lido por |
|---|---|---|
| `res/icon.ico` | 16, 20, 24, 32, 40, 48, 64, 96, 128, 256 (PNG dentro do ICO) | `build.rs` (exe Rust), `libs/portable/build.rs`, MSI (`res/msi/preprocess.py`) |
| `flutter/windows/runner/resources/app_icon.ico` | cópia do anterior | `Runner.rc` (exe do Flutter no Windows) |
| `res/tray-icon.ico` | 32 | `src/tray.rs` (bandeja Windows/Linux, embutido) |
| `res/mac-tray-dark-x2.png` / `-light-x2.png` | 60 / 48 | `src/tray.rs` (macOS usa o dark como template) |
| `res/icon.png` | 1024 | `flutter_launcher_icons` (pubspec) se for rodado |
| `res/mac-icon.png` | 1024 | `flutter_launcher_icons` (macOS) |
| `flutter/macos/Runner/AppIcon.icns` | 16…1024 | app do macOS |
| `res/32x32.png`, `64x64.png`, `128x128.png`, `128x128@2x.png` | 32/64/128/256 | `Cargo.toml` (bundle), pacotes Linux (`build.py`, `PKGBUILD`, `.spec`) |
| `res/scalable.svg` | vetor | pacotes Linux (ícone hicolor) e AppImage |
| `flutter/assets/icon.svg` | vetor | `loadIcon()` (ícone da aba da janela e do gerenciador de conexões) |
| `flutter/assets/logo_light.png`, `logo_dark.png`, `logo.png` | 900×288 | `loadLogo()` no topo da coluna esquerda (caixa máx. 300×60) |

Ficaram de fora, de propósito:

- `flutter/assets/icon.png` e `flutter/assets/icon.ico` não foram criados. O
  primeiro faria `src/tray.rs` trocar o ícone template do macOS por um PNG
  colorido; o segundo só serve a clientes personalizados do RustDesk Server Pro.
- `res/logo.svg`, `res/logo-header.svg`, `res/design.svg` e
  `res/rustdesk-banner.svg` só aparecem nos READMEs do RustDesk (créditos do
  upstream). O app não os lê.
- Android/iOS: os ícones de lá não foram regenerados (fora de escopo). Para
  gerar, `flutter pub run flutter_launcher_icons` já aponta para os novos
  `res/icon.png`/`res/mac-icon.png`.
- `*.png` está no `.gitignore` da raiz; os PNG gerados foram adicionados com
  `git add -f`.

### Como regenerar

```sh
brew install librsvg imagemagick   # uma vez
smt/branding/gerar-icones.sh        # da raiz do repositório
git add -f res/*.png flutter/assets/logo*.png
```

O script desenha cada tamanho direto do SVG (não reduz um PNG grande) e
empacota o `.ico` com PNG em cada entrada (formato aceito desde o Windows Vista;
o `.ico` cai de 124 KB para 19 KB). O `.icns` usa o `iconutil`, que só existe no
macOS.

Não use `res/gen_icon.sh` do upstream: ele grava `app_icon_<n>.png` mas monta o
`.ico` a partir de `<n>.png`, arquivos que ele não cria, e parte de um PNG em
vez do vetor.

Para trocar a logo: edite os SVGs em `smt/branding/src/` (ou copie de novo os
paths de `Logo.tsx`) e rode o script.

## Tela principal

Mudanças pequenas em `desktop_home_page.dart`, com a lógica em
`flutter/lib/smt/smt_home.dart`:

- a logo SMT aparece no topo da coluna da esquerda (o `loadLogo()` do upstream
  já mostra `assets/logo_light.png`/`logo_dark.png` quando existem);
- ID e senha ficam num cartão (raio 12, borda `ink200`) em vez de soltos no
  fundo cinza;
- a coluna da esquerda passou de 200 para 220 px, para o cartão não estreitar o
  ID (um ID de 10 dígitos em Poppins 22 mede ~148 px; o espaço útil é ~158 px);
- o traço ao lado do ID e da senha usa `MyTheme.accent`, agora vermelho.

As linhas de atualização/links desse arquivo não foram tocadas.

## Diferenças conscientes em relação ao smt_web

- **Foco de campo vermelho.** No smt_web o anel de foco é neutro. No Flutter
  (Material 2) a borda de foco vem de `colorScheme.primary`; trocá-la pelo
  `InputDecorationTheme.focusedBorder` faria aparecer borda em campos que o
  RustDesk desenha sem borda (o ID, a senha), porque o tema vence o
  `border: InputBorder.none` deles quando focados.
- **Escala de fonte do upstream mantida** (19/14/12, `height: 1.25`). Trocar
  pela escala do smt_web mexeria no layout de todas as telas.
- **Escuro**: o smt_web não tem tema escuro; foi derivado da escala ink.

## O que só dá para validar no build (CI)

O Flutter não está instalado nesta máquina e o build completo depende de
Rust/vcpkg. O que foi verificado aqui:

- as APIs usadas em `smt_theme.dart`/`smt_home.dart` existem no Flutter 3.24.5
  (Windows x64, Linux, macOS x64) e no 3.44.9 (builds arm64), conferidas no
  código-fonte do Flutter dessas versões;
- o script de patch do Flutter 3.44 roda limpo sobre o `common.dart` alterado;
- todos os assets e fontes declarados no `pubspec.yaml` existem;
- o `.ico` tem os 10 tamanhos e o `.icns` foi gerado pelo `iconutil`.

Falta ver no app compilado:

- se compila (`flutter build windows`) e se `flutter test` continua passando;
- se a Poppins, que é mais larga e mais alta que a Segoe UI, não corta texto
  em lugares de altura/largura fixas (abas, barra da sessão remota, diálogos
  estreitos);
- o cartão de ID/senha nos modos claro/escuro e no modo "só recebe conexão"
  (`incoming only`, coluna de 280 px);
- o ícone na barra de tarefas, no atalho, no instalador MSI e na bandeja
  (Windows), e na barra de menus (macOS).
