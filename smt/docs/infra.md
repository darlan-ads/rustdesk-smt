# Infraestrutura do servidor (Locaweb Cloud)

Criada em 05/12/2026.

| Item | Valor |
|---|---|
| VM | `smt-acesso-remoto`, zona ZP01, oferta **micro** (1 vCPU 2 GHz, 1 GB RAM, 40 GB) |
| Sistema | Ubuntu 24.04 LTS, x86_64 |
| Rede | `smt-acesso-remoto-net`, isolada (10.1.1.0/24), sem outras VMs |
| IP interno | 10.1.1.103 |
| IP público | **191.252.231.176** (o source NAT da rede) |
| DNS | `acesso.smtsystems.com.br` → registro A para 191.252.231.176 |
| Acesso SSH | `root`, só por chave (`~/.ssh/smt_locaweb` no Mac do Darlan; par `smt-acesso-remoto` no painel) |
| Software | rustdesk-server OSS 1.1.16 (`.deb` oficiais), instalado por `smt/server/install.sh` |
| Chave pública | `q4SGNfOHAl3JWNOcZ+rpdyD7crUpT4srQZE0yRzqbQU=` |

## Firewall do IP público (painel Locaweb)

| Origem | Protocolo | Portas |
|---|---|---|
| 0.0.0.0/0 | TCP | 21115–21117 |
| 0.0.0.0/0 | UDP | 21116 |
| 0.0.0.0/0 | TCP | 80, 443 (nginx: Let's Encrypt e acesso pelo navegador) |
| IP do administrador (/32) | TCP | 22 (SSH; veja o IP liberado no painel) |

Se o IP de quem administra mudar, atualize a regra da porta 22 no painel: **Rede → Endereços IP públicos → 191.252.231.176 → Firewall**. Dentro da VM, o `ufw` libera 22 de qualquer origem, porque quem restringe é o painel.

## Encaminhamento de portas (191.252.231.176 → 10.1.1.103)

TCP 22, 80, 443, TCP 21115–21117 e UDP 21116, sempre na mesma porta.

## Acesso pelo navegador

`smt/server/web.sh` instala o nginx com certificado Let's Encrypt de `acesso.smtsystems.com.br`, renovado sozinho pelo `certbot.timer`. Ele publica `wss://acesso.smtsystems.com.br/ws/id` (hbbs 21118) e `/ws/relay` (hbbr 21119). As portas 21118 e 21119 continuam fechadas no `ufw`.

## Backup

- Na VM: `bash /root/smt-server/backup.sh` grava em `/var/backups/rustdesk-server/`.
- Cópia fora da VM: `~/Documents/smt-acesso-remoto-backup/` no Mac do Darlan. Ela contém a **chave privada**: guarde em local seguro e não versione.
- Sem a chave privada, todos os clientes compilados com a chave acima deixam de conectar. Para restaurar numa VM nova, use `smt/server/restore.sh`.
