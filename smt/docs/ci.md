# Build Windows x64 do SMT Acesso Remoto

Com o workflow na branch padrão e o GitHub Actions habilitado no fork, abra **Actions → SMT Acesso Remoto Windows x64 → Run workflow**, escolha a branch e confirme. Ao terminar, abra a execução e baixe o artifact **SMT-Acesso-Remoto-x64**. O ZIP contém o EXE portátil autoextraível e o MSI para instalação. Os outros artifacts são componentes intermediários.

Para publicar uma release, marque o commit que deve ser distribuído. Exemplo, supondo que `origin` aponte para `darlan-ads/rustdesk-smt` e que a tag seja nova:

```sh
git tag smt-v1.5.4-1 <commit>
git push origin smt-v1.5.4-1
```

O push da tag `smt-v*` recompila o cliente e anexa os dois arquivos à **Release** dessa tag no fork. O job de publicação usa o token automático do GitHub com `contents: write`. O disparo manual só publica o artifact do run. Os binários saem sem assinatura Authenticode e o Windows pode exibir um aviso de editor desconhecido.

## Custo e manutenção

Reserve cerca de **1 a 3 horas** por execução fria, estimativa ainda sem medição no fork. O tempo depende principalmente das dependências nativas compiladas pelo vcpkg, do Rust e da fila do runner. Por isso o push comum na `master` não dispara o build.

Ao atualizar o RustDesk, compare o job Windows x64 com `build-for-windows-flutter` em `flutter-build.yml` e a geração do bridge com a variante Flutter 3.22.3 em `bridge.yml`. O fork usa somente essa variante e chama o workflow do auxiliar de janela com `platform: x64`. O cliente usa Flutter 3.24.5, Rust 1.75, LLVM 15.0.6 e o commit de vcpkg fixado no YAML. O primeiro run verifica na prática a imagem Windows, a resolução dos pacotes e os downloads do engine e dos drivers. Mudanças no conteúdo dos ZIPs com SHA-256 fixado exigem revisar o novo conteúdo antes de atualizar o hash.

Em **Settings → Secrets and variables → Actions → Variables**, configure `SMT_RS_PUB_KEY` com o conteúdo de `id_ed25519.pub` do servidor. Para apontar um build a outro servidor de ID e relay, defina também `SMT_RENDEZVOUS_SERVER`. O Cargo herda essas variáveis de `build.py` e o Rust incorpora os valores ao cliente. Se estiverem vazias, o build usa os padrões de `src/smt.rs`. Com a chave provisória, o workflow emite um aviso e os pacotes servem para testar a instalação. A conexão ao servidor exige a chave pública correta.

Para homologar um run manual em Windows x64:

1. Abra `SMT-Acesso-Remoto-x64.exe`. O portátil extrai e executa `%LOCALAPPDATA%\smtacessoremoto\SMTAcessoRemoto.exe`. O nome distribuído pode ser usado como está e não contém configuração de servidor.
2. Instale o MSI em uma VM limpa. Confira **SMT Acesso Remoto** em Aplicativos instalados e nos atalhos de abertura. O serviço `SMTAcessoRemoto` deve executar `C:\Program Files\SMTAcessoRemoto\SMTAcessoRemoto.exe`. A inicialização automática usa o atalho técnico `SMTAcessoRemoto Tray.lnk`.
3. Confira a conexão ao servidor SMT com a chave definitiva e teste a desinstalação antes de publicar a tag.

## Workflows herdados

Para manter apenas o build SMT automático, o administrador pode executar o bloco abaixo depois de habilitar Actions no fork. Ele desativa os agendamentos, os builds de tags do upstream e as verificações em pushes e PRs.

```sh
for workflow in flutter-nightly.yml update-webpki-roots.yml fdroid.yml flutter-tag.yml \
                ci.yml flutter-ci.yml pr-evidence-check.yml; do
  gh workflow disable "$workflow" --repo darlan-ads/rustdesk-smt
done
```

`clear-cache.yml` e `playground.yml` só rodam manualmente. `flutter-build.yml` e `bridge.yml` só rodam quando chamados. Mantenha `third-party-RustDeskTempTopMostWindow.yml` habilitado para fornecer a DLL x64 ao build SMT. Nenhum workflow herdado precisa de edição.
