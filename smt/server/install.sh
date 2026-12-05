#!/usr/bin/env bash
set -euo pipefail

die() { echo "$*" >&2; exit 1; }
[[ $EUID == 0 ]] || die "Execute como root."
[[ $(dpkg --print-architecture) == amd64 && -d /run/systemd/system ]] || die "Requer Debian/Ubuntu amd64 com systemd."
exec 9>/run/lock/smt-rustdesk.lock
flock -n 9 || die "Outra operação está em andamento."

domain=${DOMAIN:-acesso.smtsystems.com.br}
version=${VERSION:-1.1.16}
updates=${AUTO_UPDATES:-1}
source_net=${SSH_SOURCE:-any}
read -r peer _ _ session_port <<< "${SSH_CONNECTION:-}"
port=${SSH_PORT:-${session_port:-22}}
[[ $domain =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?)+$ ]] || die "Domínio inválido."
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && $updates =~ ^[01]$ ]] || die "VERSION ou AUTO_UPDATES inválido."
[[ $port =~ ^[1-9][0-9]{0,4}$ && $port -le 65535 ]] || die "Porta SSH inválida."
[[ -z $session_port || $session_port == "$port" ]] || die "SSH_PORT difere da porta desta sessão."
data=/var/lib/rustdesk-server
user=rustdesk-server
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl procps ufw sqlite3 python3
if [[ $source_net != any ]]; then
    source_net=$(python3 - "$source_net" "$peer" <<'PY'
import ipaddress, sys
net = ipaddress.ip_network(sys.argv[1], strict=False)
if sys.argv[2] and ipaddress.ip_address(sys.argv[2]) not in net:
    sys.exit("A origem desta sessão SSH está fora da rede permitida.")
print(net)
PY
)
fi

if [[ $version == 1.1.16 ]]; then
    sums=(7d007f6cc9392b94d3b2d545b288299c1cabced9aeee20e1319cf703fc4a2904
          e829f6ed12a5c3d2cede949bffff1821593f7da4df4f32fb483ea4c7440ed360
          ac4d76c44abe7dd699a7337e6335031b0a835751a33a436ed561b95a14d02f54)
else
    sums=("${HBBS_SHA256:?}" "${HBBR_SHA256:?}" "${UTILS_SHA256:?}")
fi
packages=()
for service in hbbs hbbr utils; do
    asset=rustdesk-server-${service}_${version}_amd64.deb
    digest=${sums[${#packages[@]}]}
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || die "SHA-256 inválido."
    curl -fLsS --retry 3 --proto '=https' "https://github.com/rustdesk/rustdesk-server/releases/download/$version/$asset" -o "$tmp/$asset"
    (cd "$tmp" && printf '%s  %s\n' "$digest" "$asset" | sha256sum -c -)
    packages+=("$tmp/$asset")
done

if ! id "$user" >/dev/null 2>&1; then
    useradd --system --user-group --home-dir "$data" --no-create-home --shell /usr/sbin/nologin "$user"
fi
install -d -o "$user" -g "$user" -m 0700 "$data"
if [[ -e $data/id_ed25519 || -e $data/db_v2.sqlite3 || -e $data/id_ed25519.pub ]]; then
    [[ -s $data/id_ed25519 && -s $data/id_ed25519.pub ]] || die "Identidade incompleta. Restaure um backup."
fi
for service in hbbs hbbr; do
    dir=/etc/systemd/system/rustdesk-$service.service.d
    install -d "$dir"
    args='-k _'
    if [[ $service == hbbs ]]; then args+=" -r $domain:21117"; fi
    cat > "$dir/50-smt.conf" <<EOF
[Unit]
# O hbbs resolve o domínio do relay (-r) só ao iniciar: espera a rede e o DNS.
Wants=network-online.target
After=network-online.target nss-lookup.target
ConditionPathExists=$data/id_ed25519
ConditionPathExists=$data/id_ed25519.pub

[Service]
User=$user
Group=$user
WorkingDirectory=$data
ExecStart=
ExecStartPre=/usr/bin/test -r $data/id_ed25519
ExecStartPre=/usr/bin/test -s $data/id_ed25519
ExecStart=/usr/bin/$service $args
Restart=always
UMask=0077
NoNewPrivileges=yes
PrivateTmp=yes
ProtectHome=yes
ProtectSystem=strict
ReadWritePaths=$data
StandardOutput=journal
StandardError=journal
EOF
done
systemctl daemon-reload
apt-get install -y "${packages[@]}"
if [[ ! -e $data/id_ed25519 ]]; then
    # Restrict access even while the official utility is writing the secret.
    for ((i=0; i<300; i++)); do
        (umask 077 && rustdesk-utils genkeypair > "$tmp/keypair")
        awk '/^Public Key:/ {printf "%s", $3}' "$tmp/keypair" > "$tmp/public"
        # Uma barra na chave impediria usá-la no nome do executável Windows.
        if ! grep -q '/' "$tmp/public"; then break; fi
    done
    awk '/^Secret Key:/ {printf "%s", $3}' "$tmp/keypair" > "$tmp/secret"
    [[ -s $tmp/public && -s $tmp/secret ]] || die "Falha ao gerar identidade."
    for item in 'public id_ed25519.pub' 'secret id_ed25519'; do
        read -r src dest <<< "$item"
        install -o "$user" -g "$user" -m 0600 "$tmp/$src" "$data/$dest"
    done
fi
for file in "$data"/id_ed25519{,.pub} "$data"/db_v2.sqlite3*; do
    [[ -f $file ]] || continue
    chown "$user:$user" "$file"
    chmod 0600 "$file"
done

# Na Locaweb Cloud, o DNS padrão da VM é o roteador virtual da rede (dnsmasq),
# que guarda respostas negativas por até 1 h: um registro A recém-criado fica
# "inexistente" e o hbbs sobe sem relay. Usa os resolvedores públicos da
# Locaweb (DNS_SERVERS, vazio para não mexer).
dns_servers=${DNS_SERVERS-186.202.26.26 186.202.27.27}
if [[ -n $dns_servers && -d /run/systemd/resolve ]]; then
    install -d /etc/systemd/resolved.conf.d
    printf '[Resolve]\nDNS=%s\nFallbackDNS=8.8.8.8 1.1.1.1\nDomains=~.\n' "$dns_servers" > /etc/systemd/resolved.conf.d/50-smt.conf
    systemctl restart systemd-resolved
fi
install -d /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/50-smt.conf <<'EOF'
[Journal]
SystemMaxUse=128M
RuntimeMaxUse=32M
EOF
systemctl restart systemd-journald
if [[ $updates == 1 ]]; then
    apt-get install -y unattended-upgrades
    printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > /etc/apt/apt.conf.d/52smt-security
    systemctl enable --now apt-daily.timer apt-daily-upgrade.timer
else
    rm -f /etc/apt/apt.conf.d/52smt-security
fi

sed -i 's/^IPV6=.*/IPV6=yes/' /etc/default/ufw
grep -qx IPV6=yes /etc/default/ufw || die "Verifique IPV6 em /etc/default/ufw."
ufw allow from "$source_net" to any port "$port" proto tcp
previous=/etc/ufw/smt-ssh-rule
if [[ -f $previous ]]; then
    read -r old_net old_port < "$previous"
    if [[ "$old_net $old_port" != "$source_net $port" ]]; then
        ufw --force delete allow from "$old_net" to any port "$old_port" proto tcp
    fi
fi
echo "$source_net $port" > "$previous"
ufw allow 21115:21117/tcp
ufw allow 21116/udp
ufw default deny incoming
ufw --force enable
ufw status verbose
systemctl enable rustdesk-hbbs rustdesk-hbbr
systemctl restart rustdesk-hbbs rustdesk-hbbr
for unit in rustdesk-hbbs rustdesk-hbbr; do systemctl is-active --quiet "$unit"; done
printf 'RustDesk OSS %s | ID Server %s | Relay %s:21117 | SSH %s/tcp (%s)\nKey: %s\n' \
    "$version" "$domain" "$domain" "$port" "$source_net" "$(cat "$data/id_ed25519.pub")"
