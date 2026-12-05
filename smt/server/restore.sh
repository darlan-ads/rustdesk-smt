#!/usr/bin/env bash
set -euo pipefail
[[ $EUID == 0 && $# == 1 ]] || { echo "Uso como root: restore.sh BACKUP.tar.gz" >&2; exit 1; }
umask 077
exec 9>/run/lock/smt-rustdesk.lock
flock -n 9 || { echo "Outra operação está em andamento." >&2; exit 1; }
data=/var/lib/rustdesk-server
work=$(mktemp -d /var/lib/.rustdesk-restore.XXXXXXXX)
mkdir "$work/new"
cleanup() {
    # Nunca apague o estado anterior, inclusive após falha durante a troca.
    if [[ -d $work/previous ]]; then echo "Dados anteriores em $work/previous" >&2
    else rm -rf -- "$work"; fi
}
trap cleanup EXIT
python3 - "$1" "$work/new" <<'PY'
import base64, pathlib, shutil, sys, tarfile
dest = pathlib.Path(sys.argv[2])
expected = {"id_ed25519", "id_ed25519.pub", "db_v2.sqlite3"}
with tarfile.open(sys.argv[1], "r:gz") as archive:
    for member in archive:
        if not member.isfile() or member.name not in expected or member.size == 0:
            sys.exit("Conteúdo inesperado no backup.")
        expected.remove(member.name)
        with (dest / member.name).open("xb") as out:
            shutil.copyfileobj(archive.extractfile(member), out)
if expected:
    sys.exit("Backup incompleto.")
def key(name):
    return base64.b64decode((dest / name).read_bytes().strip(), validate=True)
secret = key("id_ed25519")
if len(secret) != 64 or secret[32:] != key("id_ed25519.pub"):
    sys.exit("Chaves incompatíveis.")
PY
[[ $(sqlite3 -readonly "$work/new/db_v2.sqlite3" 'PRAGMA integrity_check;') == ok ]]
chown -R rustdesk-server:rustdesk-server "$work/new"
units=(rustdesk-hbbs rustdesk-hbbr)
systemctl stop "${units[@]}"
if ! mv -T "$data" "$work/previous"; then
    systemctl start "${units[@]}"
    exit 1
fi
if mv -T "$work/new" "$data" && systemctl start "${units[@]}" && \
    systemctl is-active --quiet rustdesk-hbbs && systemctl is-active --quiet rustdesk-hbbr; then
    printf 'Key restaurada: %s\n' "$(cat "$data/id_ed25519.pub")"
else
    systemctl stop "${units[@]}"
    if [[ -d $data ]]; then mv -T "$data" "$work/failed"; fi
    mv -T "$work/previous" "$data"
    systemctl start "${units[@]}"
    echo "Restauração falhou. Diretório original recolocado." >&2
    exit 1
fi
