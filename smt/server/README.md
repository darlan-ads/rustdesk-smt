# Servidor de acesso remoto SMT

Use uma VPS dedicada Debian ou Ubuntu **amd64**, com systemd, IPv4 público fixo, entrada UDP permitida e acesso ao console de recuperação da Locaweb. Confira a franquia mensal e a velocidade de saída contratadas. Em conexão direta o vídeo passa entre os clientes. Quando há relay, a VPS recebe e retransmite o tráfego de cada sessão.

## Preparar DNS e rede

1. Na zona de `smtsystems.com.br`, crie o registro **A** de nome `acesso` apontando para o IPv4 público. Use resolução DNS direta. Publique AAAA somente depois de testar a rota IPv6.
2. Se houver firewall de borda no painel da Locaweb, permita as entradas da tabela também nele. Aplique as mesmas restrições às famílias de IP disponíveis. Permita saída para DNS, repositórios da distribuição e GitHub via HTTPS.

| Entrada | Origem | Uso |
|---|---|---|
| TCP na porta real do SSH | IP/CIDR de administração, se fixo | Administração |
| TCP 21115 e 21116 | Clientes | Teste de NAT e sinalização |
| UDP 21116 | Clientes | Registro e conexão direta |
| TCP 21117 | Clientes | Relay |

3. De uma rede externa, confira `dig +short A acesso.smtsystems.com.br`. Entre por SSH e mantenha essa sessão aberta até conseguir entrar por uma segunda. Tenha o console de recuperação disponível durante as mudanças. Deixe 21118/21119 fechadas. O kit atende clientes nativos.

## Instalar

Copie a pasta `smt/server` para a VPS e entre nela. Execute por uma sessão SSH direta. O comando preserva os dados da sessão para validar a porta do servidor e o IP de origem antes de ativar o UFW.

```bash
sudo env SSH_CONNECTION="$SSH_CONNECTION" ./install.sh
```

Para restringir o SSH, substitua a rede de exemplo pela sua origem pública, considerando VPN, NAT ou bastion.

```bash
sudo env SSH_CONNECTION="$SSH_CONNECTION" SSH_SOURCE=203.0.113.25/32 ./install.sh
```

Sem `SSH_SOURCE`, o SSH aceita qualquer origem. Pelo console informe `SSH_PORT` se a porta for diferente de 22. Em cada reexecução, repita os parâmetros desejados, inclusive a restrição SSH. O kit substitui sua regra SSH anterior e preserva regras externas ao kit. Em uma VPS reaproveitada, revise previamente permissões amplas existentes com `sudo ufw status numbered`. A política padrão é negar novas entradas. Confira as regras IPv4 e IPv6 e teste uma nova sessão SSH antes de fechar a primeira.

O domínio padrão é `acesso.smtsystems.com.br` (variável `DOMAIN`). Os três pacotes oficiais amd64 têm os nomes `rustdesk-server-hbbs_1.1.16_amd64.deb`, `rustdesk-server-hbbr_1.1.16_amd64.deb` e `rustdesk-server-utils_1.1.16_amd64.deb`. O instalador verifica cada download contra o SHA-256 da release antes de instalar. [Release oficial 1.1.16](https://github.com/rustdesk/rustdesk-server/releases/tag/1.1.16)

O instalador configura drop-ins para `rustdesk-hbbs.service` e `rustdesk-hbbr.service` antes que o pós-instalação dos pacotes tente iniciá-los. Na primeira execução, `rustdesk-utils` gera um único par de chaves para os dois processos. Cada unidade exige os arquivos de identidade, roda com o usuário de sistema `rustdesk-server` e grava em `/var/lib/rustdesk-server`. Ambas usam `-k _`. O hbbs anuncia o relay em `<domínio>:21117`. A reexecução mantém a identidade e reinicia os serviços, interrompendo sessões em relay.

Por padrão, o kit habilita as atualizações automáticas do APT com as origens configuradas pela distribuição. Use `AUTO_UPDATES=0` para deixar a periodicidade sob controle da distribuição ou do administrador. Para conferir as origens efetivas, rode `sudo unattended-upgrade --dry-run --debug`.

## Configurar o cliente oficial

Guarde o valor **Key** impresso ao final. Para recuperá-lo, execute `sudo cat /var/lib/rustdesk-server/id_ed25519.pub`. Distribua somente a chave pública.

Nas configurações de rede do RustDesk **nos dois computadores**, abra a configuração de servidores, preencha **ID Server** com `acesso.smtsystems.com.br` e **Key** com o conteúdo integral da chave pública. Deixe **Relay Server** e **API Server** vazios. Conecte pelo ID do outro computador e autorize o acesso.

No Windows também é possível renomear o cliente portátil como `rustdesk-host=acesso.smtsystems.com.br,key=<chave>.exe`, substituindo `<chave>` pelo valor integral, sem os sinais angulares. O parser separa campos por vírgula, remove `.exe` e preserva `+` e todos os `=` da chave. Uma vírgula extra antes de `.exe` protege o valor quando um download duplicado ganha o sufixo ` (1)`. Se a chave incluir `/`, use os campos de rede: o Windows impede a barra no nome e esse formato não decodifica `%2F` nem substituições por `_`. [Parser e testes de nomes](../../src/custom_server.rs)

## Operar e atualizar

```bash
systemctl status rustdesk-hbbs rustdesk-hbbr
sudo journalctl -u rustdesk-hbbs -u rustdesk-hbbr -f
sudo journalctl --disk-usage
sudo ufw status verbose
sudo ss -lntup
```

Os logs vão ao journald. Os limites definidos se aplicam ao journal do sistema inteiro (128 MiB persistentes, 32 MiB voláteis).

Antes de atualizar, faça backup e agende a interrupção. Para uma nova release, confira pacotes, nomes das unidades, flags e digests publicados na página oficial. Informe `VERSION`, `HBBS_SHA256`, `HBBR_SHA256` e `UTILS_SHA256` junto às variáveis usadas na instalação. O instalador exige os três digests para qualquer versão diferente da fixada. Repita os testes de aceitação.

## Backup e recuperação

Execute `sudo ./backup.sh` ou `sudo ./backup.sh /diretorio/privado`. O padrão é `/var/backups/rustdesk-server`. A API de backup do SQLite incorpora as transações confirmadas em `db_v2.sqlite3-wal` e produz um banco independente. O índice transitório `-shm` é recriado pelo SQLite. O tar.gz também contém a identidade privada e pública. Transfira-o por canal seguro para armazenamento criptografado, restrito e externo à VPS. O tar.gz local tem modo 0600 e contém a chave privada em claro.

Em uma VPS nova, instale primeiro a mesma versão com os mesmos parâmetros. Copie um backup confiável e rode `sudo ./restore.sh /caminho/rustdesk-DATA.tar.gz`. O script valida o conteúdo e o banco antes de parar os serviços, troca o diretório de dados e inicia ambos. Anote o caminho impresso dos dados anteriores: ele permite recuperação manual com as duas unidades paradas. Guarde-o com o mesmo cuidado dedicado ao backup. Compare a chave impressa com a pública arquivada, atualize o registro A se o endereço mudou e reconecte dois clientes já configurados. [Checklist de aceitação](TESTES.md)
