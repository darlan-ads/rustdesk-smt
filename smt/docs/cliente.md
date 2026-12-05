# Cliente "SMT Acesso Remoto": o que muda em relação ao RustDesk

Base: RustDesk 1.5.4 (commit `3996bcf`), submódulo `libs/hbb_common` em `4aa4ed2`, **sem alterações no submódulo**.

Toda a configuração própria da SMT está num arquivo só: **`src/smt.rs`**. O resto do código só tem "ganchos" de uma linha que chamam esse módulo, o que facilita trazer versões novas do upstream.

## 1. Servidor e chave

| O quê | Valor | Onde |
|---|---|---|
| Servidor de ID (hbbs) | `acesso.smtsystems.com.br` (porta 21116) | `src/smt.rs` → `RENDEZVOUS_SERVER` |
| Servidor de relay (hbbr) | `acesso.smtsystems.com.br` (porta 21117) | mesmo valor de `RENDEZVOUS_SERVER` |
| Chave pública do servidor | `q4SGNfOHAl3JWNOcZ+rpdyD7crUpT4srQZE0yRzqbQU=` (VPS smt-acesso-remoto) | `src/smt.rs` → `RS_PUB_KEY` |
| Servidor de API | nenhum (desligado) | `src/smt.rs` → `register-device = N` |

### Como funciona

O RustDesk oficial configura clientes personalizados com um arquivo `custom.txt` **assinado com a chave privada da RustDesk** (recurso do Server Pro), então não dá para usá-lo. Em vez disso, `smt::init()` preenche **as mesmas estruturas em memória** que o `custom.txt` preencheria:

- `APP_NAME = "SMTAcessoRemoto"`;
- `OVERWRITE_SETTINGS`: `custom-rendezvous-server`, `relay-server`, `key` e `allow-auto-update = N`;
- `BUILTIN_SETTINGS`: `hide-server-settings = Y` e `register-device = N`;
- `HARD_SETTINGS`: `disable-account = Y` e `disable-ab = Y`.

`smt::init()` é chamado no início de `load_custom_client()` (`src/common.rs`), que o RustDesk já executa no começo de **todos** os processos de desktop: interface Flutter, `--server`, `--service` (serviço do Windows), `--tray`, `--cm`, `--portable-service`, instalador e o serviço do macOS. Assim, o cliente instalado como serviço e o portátil se comportam igual, e o usuário não digita nada.

### O usuário pode trocar o servidor? **Não (travado).**

Motivo: evitar que um cliente com a marca SMT acabe usando o servidor público da RustDesk, ou o de terceiros.

- As opções em `OVERWRITE_SETTINGS` sempre prevalecem sobre o arquivo de configuração. Qualquer tentativa de gravação (tela, `--config`, `--option`, IPC, deep link) é descartada pelo próprio `Config::set_option` do RustDesk.
- O botão "Servidor de ID/Relay" some das Configurações → Rede (`hide-server-settings`). As configurações de **proxy e WebSocket continuam visíveis**, porque podem ser necessárias em redes corporativas.

Efeitos colaterais conhecidos:

- Para trocar de servidor (por exemplo, apontar para um servidor de testes), é preciso **gerar outro build**. Também é possível renomear o executável no formato de licença do RustDesk (`…host=<servidor>,key=<chave>….exe`). Esse mecanismo do upstream foi mantido de propósito: só quem tem o arquivo consegue fazer isso, e ele não afeta instalações existentes.
- Se o domínio mudar, os clientes já instalados param de achar o servidor. Por isso o domínio `acesso.smtsystems.com.br` deve continuar existindo; troque só o IP no DNS.

### Como trocar a chave quando a VPS existir

1. Na VPS, copie o conteúdo de `id_ed25519.pub` da pasta de trabalho do hbbs/hbbr. É uma linha base64 de 44 caracteres terminada em `=`.
2. Use **uma** das opções:
   - **CI (recomendado):** defina a variável de ambiente `SMT_RS_PUB_KEY` com essa linha no passo do `cargo build` do workflow (por exemplo, um *secret* ou *variable* do GitHub Actions). O código lê o valor com `option_env!` na compilação. Se a variável estiver ausente ou vazia, o build usa o placeholder.
   - **No código:** em `src/smt.rs`, troque o texto `"SMT_PLACEHOLDER_PUBKEY"` pela chave e faça um commit. A chave pública não é segredo.
3. Opcional: `SMT_RENDEZVOUS_SERVER` sobrescreve o servidor da mesma forma, útil para builds de teste.

**Atenção:** um build com o placeholder **não consegue conectar**. O hbbs rodando com chave responde "Key mismatch" ("Chave incompatível"), ou seja, o build falha de forma segura. Esse build só serve para validar instalação, nome e ausência de chamadas ao upstream.

## 2. Nome do aplicativo

São usados dois nomes:

| Nome | Valor | Usado em |
|---|---|---|
| Técnico (`APP_NAME`) | `SMTAcessoRemoto` | pasta de configuração e de logs, nome do serviço do Windows, pasta em `Program Files`, nome do `.exe` instalado, chaves de registro, regra de firewall, IPC/mutex, esquema de link `smtacessoremoto://`, atalhos do Menu Iniciar/Área de Trabalho, "Programas e Recursos" |
| Exibido (`DISPLAY_NAME`) | `SMT Acesso Remoto` | título das janelas, todos os textos traduzidos (cada "RustDesk" vira "SMT Acesso Remoto"), dica do ícone da bandeja, "Sobre SMT Acesso Remoto" |

No MSI do fork, “Aplicativos instalados” e os atalhos de abertura também exibem **SMT Acesso Remoto**. O instalador próprio do EXE usa o nome técnico nesses locais. Consulte [Build Windows x64](ci.md).

**Por que não usar "SMT Acesso Remoto" em tudo:** o instalador do RustDesk recusa nomes com espaço (`validate_install_app_name` em `src/platform/mod.rs` aceita só letras, números, `-` e `_`), e os scripts do Windows usam o nome sem aspas (`sc create {app_name} …`). Com espaço, o serviço não seria criado.

Consequências:

- A configuração fica em `%APPDATA%\SMTAcessoRemoto\` (usuário) e no perfil do serviço (`C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\SMTAcessoRemoto\`). Por isso o app **convive** com um RustDesk original instalado na mesma máquina: serviço, configuração e IPC são separados.
- Ao instalar, o RustDesk já renomeia o executável para `SMTAcessoRemoto.exe` (`rename_exe_cmd`) dentro de `C:\Program Files\SMTAcessoRemoto\`.
- `is_custom_client()` passa a ser verdadeiro. Esse é o caminho que o próprio RustDesk usa para clientes personalizados: esconde o cartão de atualização, a opção "verificar atualização ao iniciar" e o fluxo de MSI do upstream, e mostra "Desenvolvido por RustDesk" na tela inicial (crédito AGPL mantido).
- Os textos de `src/lang/*.rs` **não precisaram de alteração**: o `translate()` troca "RustDesk" pelo nome exibido. A exceção é `powered_by_me` ("Desenvolvido por RustDesk"), que continua citando o RustDesk de propósito.

## 3. Atualização automática: desligada

- `src/smt.rs` → `UPDATE_CHECK_ENABLED = false`. A função `do_check_software_update()` (`src/common.rs`) retorna logo no início, então **nenhuma** consulta a `https://api.rustdesk.com/version/latest` é feita. Esse é o único ponto pelo qual passam a checagem manual, a automática (Windows e serviço do macOS) e a da interface.
- `allow-auto-update` fica travado em `N`. No Windows instalado, a caixa "Atualização automática" aparece desmarcada e desabilitada.
- Além disso, por ser cliente personalizado, o upstream já esconde o cartão "nova versão disponível" (com os links de download e changelog para github.com/rustdesk) e a opção "Verificar atualização ao iniciar".
- `src/updater/artifact.rs` (lista de URLs permitidas, só `github.com/rustdesk/rustdesk/releases`) **não foi alterado**: como nenhuma URL de atualização é obtida, nada é baixado. A lista só restringe downloads.
- Para ter atualização própria no futuro, será preciso um servidor de versões da SMT e mudanças no updater. Isso é uma pendência.

## 4. Chamadas de rede e links para rustdesk.com

### Chamadas automáticas (sem clique)

| Chamada | Situação |
|---|---|
| `api.rustdesk.com/version/latest` (checagem de versão) | **desligada** (item 3) |
| `admin.rustdesk.com` (fallback da API) | **não ocorre**: com `register-device = N`, `get_api_server()` retorna vazio antes de chegar ao fallback |
| `rs-ny.rustdesk.com` (servidor público padrão) | **não ocorre**: o servidor está travado em `acesso.smtsystems.com.br` |
| heartbeat, sincronização, auditoria e upload de gravação (`/api/...`) | **não ocorrem**: dependem de servidor de API, que está vazio |
| login, catálogo de endereços e grupos | **escondidos** (`disable-account`, `disable-ab`); o Flutter não chama a API |
| STUN do WebRTC (Cloudflare, Google, antisip, nextcloud; não é RustDesk) | só se a opção experimental `enable-webrtc` for ligada (desligada por padrão) |

"Favoritos" e "Recentes" continuam funcionando, porque são locais.

### Links clicáveis que continuam apontando para rustdesk.com (registrados, não alterados)

- **Sobre** (Configurações → Sobre): "Declaração de privacidade" (`rustdesk.com/privacy.html`), "Site" (`rustdesk.com`) e copyright "Purslane Tech Pte. Ltd." + licença. **Mantidos por causa dos créditos/AGPL.**
- Tela inicial: "Desenvolvido por RustDesk" → `rustdesk.com` (crédito).
- Instalador (`install_page.dart`): link da política de privacidade → `rustdesk.com/privacy.html`. **Pendência:** trocar por uma política da SMT quando houver.
- Links de documentação para Linux/macOS (X11, tela de login, permissões do macOS) em `desktop_home_page.dart`, `src/client.rs` e nas chaves `doc_*` de `src/lang/en.rs`: úteis, mantidos.
- `connection_page.dart` → `rustdesk.com/pricing`: só aparece quando o servidor é o público. Nunca aparece aqui.

Esses links ficam no código Flutter, que é da tarefa de visual. Não foram alterados para evitar conflito.

## 5. Arquivos alterados

| Arquivo | Mudança |
|---|---|
| `src/smt.rs` (novo) | todas as constantes e o `init()`, mais 2 testes unitários |
| `src/lib.rs` | `mod smt;` |
| `src/common.rs` | `smt::init()` no início de `load_custom_client()`; retorno antecipado em `do_check_software_update()` |
| `src/lang.rs` | o `translate()` usa o nome exibido no lugar do técnico |
| `src/flutter_ffi.rs` | `main_get_app_name` / `main_get_app_name_sync` retornam o nome exibido |
| `src/flutter.rs` | `get_rustdesk_app_name` (usada por `flutter/windows/runner/main.cpp` para título e busca da janela) retorna o nome exibido |
| `src/core_main.rs` | busca da janela principal (repasse de links `smtacessoremoto://`) pelo nome exibido, igual ao título da janela |
| `src/tray.rs` | dica do ícone da bandeja com o nome exibido |

Nenhum arquivo Dart, de workflow, de ícone ou do submódulo foi alterado.

## 6. Limitações conhecidas / pendências

1. **Nome do executável portátil:** o build continua gerando `rustdesk.exe` (não renomeamos crate, binário nem scripts, para não quebrar `build.py` e os workflows). O cliente instalado é renomeado para `SMTAcessoRemoto.exe` automaticamente. No modo portátil, algumas rotinas que procuram o processo pelo nome (`<app>.exe`) não o encontram, por exemplo a detecção de um `--portable-service` já em execução. **Recomendação para o CI (tarefa B):** distribuir o executável/instalador com o nome `SMTAcessoRemoto…exe`. O Flutter carrega `librustdesk.dll` pelo nome da DLL, então renomear o `.exe` é seguro. O empacotador portátil (`libs/portable`) também extrai e executa `rustdesk.exe`, e isso fica como pendência.
2. **MSI** (`res/msi`): continua com o nome RustDesk. O fluxo validado aqui é o instalador próprio do app (botão "Instalar" / `--silent-install`).
3. **Linux:** o .deb x86_64 usa `smtacessoremoto` para pacote, binário e unidade systemd. O menu exibe **SMT Acesso Remoto** e os links usam `smtacessoremoto://`. A interface e o serviço passam por `core_main → load_custom_client → smt::init`, com o mesmo servidor e chave travados. O bundle fica em `/usr/share/smtacessoremoto`. O carregador DRM usa o caminho absoluto `/usr/lib/rustdesk/libdrmtap.so.0` e a janela GTK busca o ícone de tema `rustdesk`. Por isso o pacote declara conflito com o RustDesk oficial. Consulte o [roteiro de instalação e teste](ci.md#linux-x86_64). No Android, o `custom_client_config` chega por JNI sem passar por `load_custom_client()`.
4. **Impressora remota:** a interface filtra a "impressora do próprio app" pelo nome exibido (`SMT Acesso Remoto Printer`), enquanto o driver é instalado com o nome técnico (`SMTAcessoRemoto Printer`). Por isso a própria impressora pode aparecer na lista de impressoras. O efeito é só cosmético e o recurso vem desligado por padrão.
5. **Nome técnico visível no Windows:** "Programas e Recursos", atalhos e o serviço ("SMTAcessoRemoto Service") mostram `SMTAcessoRemoto`. Isso é aceitável. Mudar exigiria alterar os scripts de instalação do upstream.

## 7. Verificação

### O que foi feito sem compilar

A máquina de desenvolvimento não tem Rust nem Flutter, e o build depende de vcpkg. A revisão foi manual:

- busca de todos os usos de `APP_NAME`, `get_app_name()`, `OVERWRITE_SETTINGS`, `get_api_server`, `do_check_software_update`, `SOFTWARE_UPDATE_URL` e `rustdesk.com`;
- conferência de tipos (`&str`/`String`) em cada gancho;
- conferência de `cfg` por plataforma: `do_check_software_update` e `load_custom_client` não têm `cfg`, e `tray.rs`, `core_main.rs` e `flutter.rs` já são compilados só onde são usados;
- `const fn` com `match` e guarda, além de `str::is_empty` em contexto `const`, funcionam no Rust 1.75 (MSRV do projeto).

### O que só o build do CI (Windows) valida

- se o código compila (`cargo build --features flutter`, release) e se os testes passam (`cargo test --lib`, incluindo `smt::tests`);
- `rustfmt --check` em `src/smt.rs` e nos ganchos;
- se a variável `SMT_RS_PUB_KEY` é repassada pelo workflow ao passo do `cargo` (se não for, o build sai com o placeholder).

### Roteiro de teste manual (Windows x64)

1. **Antes de abrir o app, bloquear o upstream (opcional, para provar a ausência de chamadas):** como administrador, adicione ao `C:\Windows\System32\drivers\etc\hosts`:
   ```
   0.0.0.0 rustdesk.com
   0.0.0.0 api.rustdesk.com
   0.0.0.0 admin.rustdesk.com
   0.0.0.0 rs-ny.rustdesk.com
   ```
   Depois rode `ipconfig /flushdns`.
2. **Portátil:** execute o `.exe` baixado do CI.
   - O título da janela deve ser "SMT Acesso Remoto".
   - Configurações → Rede: o botão "Servidor de ID/Relay" não aparece. Proxy continua disponível.
   - Configurações → Conta e as abas "Catálogo de endereços" e "Dispositivos acessíveis" não aparecem. "Favoritos" e "Recentes" aparecem.
   - Configurações → Sobre: "Sobre SMT Acesso Remoto", versão, copyright do RustDesk e licença visíveis.
   - Tela inicial: "Desenvolvido por RustDesk" visível. Nenhum cartão de atualização.
3. **Instalar** (botão "Instalar" na tela inicial):
   - `C:\Program Files\SMTAcessoRemoto\SMTAcessoRemoto.exe` existe;
   - `sc query SMTAcessoRemoto` mostra o serviço `RUNNING`;
   - a regra "SMTAcessoRemoto Service" existe no Firewall do Windows;
   - o ícone da bandeja mostra a dica "SMT Acesso Remoto …";
   - Configurações → Geral: "Atualização automática" aparece desmarcada e desabilitada.
4. **Conferir o servidor usado:**
   - log do serviço: `C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\SMTAcessoRemoto\log\server\` (ou `%APPDATA%\SMTAcessoRemoto\log\` para o processo do usuário). Procure linhas com `acesso.smtsystems.com.br:21116`;
   - o arquivo `SMTAcessoRemoto2.toml` na pasta `config` **não** precisa conter `custom-rendezvous-server`, porque o valor vem do código.
5. **Conferir que não há chamada ao upstream:**
   - depois de alguns minutos de uso: `ipconfig /displaydns | findstr /i rustdesk` não deve listar nada (faça sem o bloqueio do passo 1);
   - ou, no PowerShell: `Get-NetTCPConnection -OwningProcess (Get-Process SMTAcessoRemoto).Id | Select RemoteAddress,RemotePort` deve mostrar só o IP da VPS (portas 21116/21117) e conexões locais;
   - ou capture com Wireshark/`pktmon` usando o filtro `dns.qry.name contains "rustdesk"`.
6. **Com a VPS no ar e a chave real no build:** o ID aparece com status "Pronto". A conexão entre duas máquinas com o cliente SMT funciona. Com o build com placeholder, deve aparecer o erro de chave ("Key mismatch"), e isso é o esperado.
7. **Desinstalar** (Menu Iniciar → "Uninstall SMTAcessoRemoto"): o serviço e a pasta em `Program Files` são removidos.
