#!/usr/bin/env bash
set -euo pipefail
[[ $EUID == 0 ]] || { echo "Execute como root." >&2; exit 1; }
umask 077
exec 9>/run/lock/smt-rustdesk.lock
flock -n 9 || { echo "Outra operação está em andamento." >&2; exit 1; }
data=/var/lib/rustdesk-server
dest=${1:-/var/backups/rustdesk-server}
mkdir -p -- "$dest"
work=$(mktemp -d -- "$dest/.backup.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cp -- "$data"/id_ed25519{,.pub} "$work/"
# SQLite inclui transações confirmadas no WAL e coordena os leitores via SHM.
(cd "$work" && sqlite3 -readonly "$data/db_v2.sqlite3" -cmd '.timeout 10000' '.backup db_v2.sqlite3')
[[ $(sqlite3 -readonly "$work/db_v2.sqlite3" 'PRAGMA quick_check;') == ok ]]
tar -C "$work" -czf "$work/archive" id_ed25519 id_ed25519.pub db_v2.sqlite3
archive="$dest/rustdesk-$(date -u +%Y%m%dT%H%M%SZ)-${work##*.}.tar.gz"
mv -- "$work/archive" "$archive"
echo "$archive"
