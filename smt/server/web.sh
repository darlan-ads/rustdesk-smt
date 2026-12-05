#!/usr/bin/env bash
# Acesso pelo navegador (RustDesk Web Client): nginx com TLS do Let's Encrypt
# na frente das portas WebSocket do hbbs (21118) e do hbbr (21119).
#
# Pré-requisitos: install.sh já executado; DNS do domínio apontando para o IP
# público; TCP 80 e 443 liberados e encaminhados para a VM no painel.
# As portas 21118/21119 continuam fechadas no ufw: só o nginx local as usa.
set -euo pipefail

die() { echo "$*" >&2; exit 1; }
[[ $EUID == 0 ]] || die "Execute como root."
domain=${DOMAIN:-acesso.smtsystems.com.br}
email=${CERTBOT_EMAIL:-}
[[ $domain =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?)+$ ]] || die "Domínio inválido."

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y nginx certbot python3-certbot-nginx

ufw allow 80/tcp
ufw allow 443/tcp

site=/etc/nginx/sites-available/smt-acesso-remoto
# Só escreve a configuração base na primeira vez: depois o certbot a completa
# com o bloco 443, e reescrevê-la apagaria o TLS.
if [[ ! -f $site ]]; then
    cat > "$site" <<EOF
map \$http_upgrade \$smt_connection_upgrade {
    default upgrade;
    ''      close;
}

server {
    listen 80;
    listen [::]:80;
    server_name $domain;
    server_tokens off;

    location = /ws/id {
        proxy_pass http://127.0.0.1:21118;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$smt_connection_upgrade;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_read_timeout 1h;
        proxy_send_timeout 1h;
    }

    location = /ws/relay {
        proxy_pass http://127.0.0.1:21119;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$smt_connection_upgrade;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_read_timeout 1h;
        proxy_send_timeout 1h;
    }

    # Sem servidor de API (sem Server Pro): o cliente com WebSocket deriva
    # https://<domínio>/api e faz heartbeat; 404 diz que não há API.
    location /api/ {
        return 404;
    }

    location / {
        default_type text/plain;
        return 200 "SMT Acesso Remoto\n";
    }
}
EOF
fi
ln -sf "$site" /etc/nginx/sites-enabled/smt-acesso-remoto
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable --now nginx
systemctl reload nginx

if [[ ! -d /etc/letsencrypt/live/$domain ]]; then
    if [[ -n $email ]]; then
        reg=(--email "$email")
    else
        # Sem e-mail não há aviso de expiração; a renovação é automática
        # (certbot.timer) e o teste abaixo confirma que ela funciona.
        reg=(--register-unsafely-without-email)
    fi
    certbot --nginx -d "$domain" --non-interactive --agree-tos "${reg[@]}" --redirect
fi
systemctl enable --now certbot.timer
certbot renew --dry-run
nginx -t
systemctl reload nginx
echo "Web pronto: wss://$domain/ws/id e wss://$domain/ws/relay"
