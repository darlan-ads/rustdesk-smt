# Instaladores do SMT Acesso Remoto

## Windows x64

Com o workflow na branch padrão e o GitHub Actions habilitado no fork, abra **Actions → SMT Acesso Remoto Windows x64 → Run workflow**, escolha a branch e confirme. Ao terminar, abra a execução e baixe o artifact **SMT-Acesso-Remoto-x64**. O ZIP contém o EXE portátil autoextraível e o MSI para instalação. Os outros artifacts são componentes intermediários.

Para publicar uma release, marque o commit que deve ser distribuído. Exemplo, supondo que `origin` aponte para `darlan-ads/rustdesk-smt` e que a tag seja nova:

```sh
git tag smt-v1.5.4-1 <commit>
git push origin smt-v1.5.4-1
```

O push da tag `smt-v*` recompila o cliente e anexa os dois arquivos à **Release** dessa tag no fork. O job de publicação usa o token automático do GitHub com `contents: write`. O disparo manual só publica o artifact do run. Os binários saem sem assinatura Authenticode e o Windows pode exibir um aviso de editor desconhecido.

### Custo e manutenção do Windows

Reserve cerca de **1 a 3 horas** por execução fria, estimativa ainda sem medição no fork. O tempo depende principalmente das dependências nativas compiladas pelo vcpkg, do Rust e da fila do runner. Por isso o push comum na `master` não dispara o build.

Ao atualizar o RustDesk, compare o job Windows x64 com `build-for-windows-flutter` em `flutter-build.yml` e a geração do bridge com a variante Flutter 3.22.3 em `bridge.yml`. O fork usa somente essa variante e chama o workflow do auxiliar de janela com `platform: x64`. O cliente usa Flutter 3.24.5, Rust 1.75, LLVM 15.0.6 e o commit de vcpkg fixado no YAML. O primeiro run verifica na prática a imagem Windows, a resolução dos pacotes e os downloads do engine e dos drivers. Mudanças no conteúdo dos ZIPs com SHA-256 fixado exigem revisar o novo conteúdo antes de atualizar o hash.

Em **Settings → Secrets and variables → Actions → Variables**, configure `SMT_RS_PUB_KEY` com o conteúdo de `id_ed25519.pub` do servidor. Para apontar um build a outro servidor de ID e relay, defina também `SMT_RENDEZVOUS_SERVER`. O Cargo herda essas variáveis de `build.py` e o Rust incorpora os valores ao cliente. Se estiverem vazias, o build usa os padrões de `src/smt.rs`. Com a chave provisória, o workflow emite um aviso e os pacotes servem para testar a instalação. A conexão ao servidor exige a chave pública correta.

Para homologar um run manual em Windows x64:

1. Abra `SMT-Acesso-Remoto-x64.exe`. O portátil extrai e executa `%LOCALAPPDATA%\smtacessoremoto\SMTAcessoRemoto.exe`. O nome distribuído pode ser usado como está e não contém configuração de servidor.
2. Instale o MSI em uma VM limpa. Confira **SMT Acesso Remoto** em Aplicativos instalados e nos atalhos de abertura. O serviço `SMTAcessoRemoto` deve executar `C:\Program Files\SMTAcessoRemoto\SMTAcessoRemoto.exe`. A inicialização automática usa o atalho técnico `SMTAcessoRemoto Tray.lnk`.
3. Confira a conexão ao servidor SMT com a chave definitiva e teste a desinstalação antes de publicar a tag.

## macOS

Em **Actions → SMT Acesso Remoto macOS → Run workflow**, selecione a branch. Em um Mac com chip Apple, baixe o artifact **SMT-Acesso-Remoto-aarch64** e extraia o ZIP. Em um Mac Intel, escolha **SMT-Acesso-Remoto-x86_64**. Cada ZIP contém um DMG da respectiva arquitetura. O push de uma tag `smt-v*` anexa os dois DMGs à mesma Release dos instaladores Windows.

### Instalação e permissões

1. Abra o DMG e arraste o aplicativo para o atalho **Applications**. Ejete o disco e abra o app instalado. Mantenha o caminho `/Applications/SMTAcessoRemoto.app`, usado pelo serviço.
2. Na distribuição com Developer ID e notarização, abra o app pelo Finder. Para testar um build ad-hoc obtido diretamente do fork, clique com o botão direito no app e escolha **Abrir → Abrir**. Se essa opção estiver indisponível, tente abrir o app e acesse **Ajustes do Sistema → Privacidade e Segurança → Abrir Mesmo Assim**. Para esse build de teste, também é possível remover a quarentena apenas da cópia instalada com `xattr -dr com.apple.quarantine /Applications/SMTAcessoRemoto.app`.
3. No app, instale o serviço e confirme o pedido de administrador. Em **Privacidade e Segurança**, habilite o app em **Gravação de Tela** (ou **Gravação de Tela e Áudio do Sistema**) e **Acessibilidade**. Encerre e reabra o aplicativo para aplicar as permissões. Uma nova versão assinada ad-hoc pode precisar de nova autorização.
4. Confira o ID e o status **Pronto**, conecte-se de outra máquina SMT e teste a imagem e o controle de mouse e teclado. Após novo login, confira o serviço com `launchctl print system/com.carriez.SMTAcessoRemoto_service` e o agente com `launchctl print "gui/$(id -u)/com.carriez.SMTAcessoRemoto_server"`.

### Assinatura e notarização

O build padrão usa assinatura ad-hoc. Para distribuir com Developer ID, configure os quatro **repository secrets** em **Settings → Secrets and variables → Actions** no fork.

| Secret | Conteúdo |
|---|---|
| `MACOS_P12_BASE64` | Certificado **Developer ID Application** e sua chave privada exportados como arquivo .p12, codificado em base64. A presença deste secret ativa o fluxo de assinatura e notarização. |
| `MACOS_P12_PASSWORD` | Senha de exportação do .p12. |
| `MACOS_CODESIGN_IDENTITY` | Nome completo da identidade, por exemplo `Developer ID Application: Nome (TEAMID)`, sem aspas no valor. |
| `MACOS_NOTARIZE_JSON` | Conteúdo JSON produzido por `rcodesign encode-app-store-connect-api-key` para a chave de API autorizada no App Store Connect. |

Com o certificado configurado, o workflow assina o app e os componentes internos com hardened runtime, assina o DMG e solicita a notarização à Apple. O upload depende da validação do ticket anexado ao DMG.

### Identidade do bundle e manutenção

O Xcode compila o produto original para preservar o módulo Swift usado pelo menu e pela janela. Após a compilação, o empacotador usa `SMTAcessoRemoto` para o bundle e seu executável, `SMT Acesso Remoto` como nome exibido e `br.com.smtsystems.acessoremoto` como identificador do bundle. O esquema de links é `smtacessoremoto://`. O agente executa `Contents/MacOS/SMTAcessoRemoto --server` e o daemon executa `Contents/MacOS/service`. O Rust já monta esses caminhos com o nome técnico e associa os plists ao identificador do bundle. Os labels do launchd mantêm o prefixo `com.carriez` esperado pelo cliente.

Os dois builds usam os padrões de servidor e chave pública de `src/smt.rs`, com as mesmas variáveis opcionais do Windows. O CI confere a arquitetura do app e do serviço, compara o ícone com `flutter/macos/Runner/AppIcon.icns`, verifica a assinatura e executa o cliente com `--version`. A bandeja usa `res/mac-tray-dark-x2.png` como imagem de modelo do macOS. Ao atualizar o upstream, confira a matriz de `build-for-macOS` e as duas variantes de `bridge.yml`. Apple Silicon usa Flutter 3.44.9 e ScreenCaptureKit. Intel usa Flutter 3.24.5.

## Workflows herdados

Para manter apenas o build SMT automático, o administrador pode executar o bloco abaixo depois de habilitar Actions no fork. Ele desativa os agendamentos, os builds de tags do upstream e as verificações em pushes e PRs.

```sh
for workflow in flutter-nightly.yml update-webpki-roots.yml fdroid.yml flutter-tag.yml \
                ci.yml flutter-ci.yml pr-evidence-check.yml; do
  gh workflow disable "$workflow" --repo darlan-ads/rustdesk-smt
done
```

`clear-cache.yml` e `playground.yml` só rodam manualmente. `flutter-build.yml` e `bridge.yml` só rodam quando chamados. Mantenha `third-party-RustDeskTempTopMostWindow.yml` habilitado para fornecer a DLL x64 ao build SMT. Nenhum workflow herdado precisa de edição.
