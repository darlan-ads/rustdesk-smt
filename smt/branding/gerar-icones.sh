#!/usr/bin/env bash
# Gera logos e ícones do "SMT Acesso Remoto" a partir dos SVGs em smt/branding/src.
#
# Uso (da raiz do repositório):  smt/branding/gerar-icones.sh
# Requisitos: python3, rsvg-convert (librsvg) e magick (ImageMagick 7):
#   brew install librsvg imagemagick
# O AppIcon.icns do macOS usa `iconutil`, que só existe no macOS; em outro
# sistema esse passo é pulado com aviso.
#
# Substitui res/gen_icon.sh do upstream, que não serve aqui: ele gera
# app_icon_<n>.png mas monta o .ico a partir de <n>.png (arquivos que ele não
# cria) e parte de um PNG, não do vetor.
set -euo pipefail

raiz="$(cd "$(dirname "$0")/../.." && pwd)"
src="$raiz/smt/branding/src"
res="$raiz/res"
assets="$raiz/flutter/assets"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

for cmd in rsvg-convert magick; do
  command -v "$cmd" >/dev/null || { echo "falta $cmd (brew install librsvg imagemagick)" >&2; exit 1; }
done

png() { # png <svg> <largura> <altura> <saída>
  rsvg-convert -w "$2" -h "$3" "$1" -o "$4"
}

# Ícone do app (emblema com "S" branco, fundo transparente) ─────────────────
png "$src/icone.svg" 1024 1024 "$res/icon.png"
png "$src/icone.svg" 32 32 "$res/32x32.png"
png "$src/icone.svg" 64 64 "$res/64x64.png"
png "$src/icone.svg" 128 128 "$res/128x128.png"
png "$src/icone.svg" 256 256 "$res/128x128@2x.png"
cp "$src/icone.svg" "$res/scalable.svg"
cp "$src/emblema.svg" "$assets/icon.svg"

# .ico do Windows: cada tamanho desenhado do vetor (não reduzido de um PNG
# grande), nos mesmos tamanhos do icon.ico original.
ico=()
for n in 16 20 24 32 40 48 64 96 128 256; do
  png "$src/icone.svg" "$n" "$n" "$tmp/ico-$n.png"
  ico+=("$tmp/ico-$n.png")
done
# Empacotado com PNG em cada entrada (formato aceito desde o Windows Vista):
# o ImageMagick grava BMP sem compressão e o .ico passaria de 400 KB.
python3 -I - "$res/icon.ico" "${ico[@]}" <<'PY'
import struct, sys
saida, pngs = sys.argv[1], sys.argv[2:]
dados = [open(p, "rb").read() for p in pngs]
cab = struct.pack("<HHH", 0, 1, len(dados))
pos = 6 + 16 * len(dados)
entradas = b""
for d in dados:
    w, h = struct.unpack(">II", d[16:24])
    entradas += struct.pack("<BBBBHHII", w % 256, h % 256, 0, 0, 1, 32, len(d), pos)
    pos += len(d)
open(saida, "wb").write(cab + entradas + b"".join(dados))
PY
# Runner.rc (exe do Flutter) lê este; build.rs (Rust) e o MSI leem res/icon.ico.
cp "$res/icon.ico" "$raiz/flutter/windows/runner/resources/app_icon.ico"

# Bandeja do Windows/Linux: src/tray.rs embute res/tray-icon.ico (32x32 como o original).
png "$src/icone.svg" 32 32 "$tmp/tray-32.png"
magick "$tmp/tray-32.png" "$res/tray-icon.ico"

# Bandeja do macOS: imagem "template" (o sistema só usa o alfa). Mesmos
# tamanhos dos originais.
png "$src/tray-mac-preto.svg" 60 60 "$res/mac-tray-dark-x2.png"
png "$src/tray-mac-branco.svg" 48 48 "$res/mac-tray-light-x2.png"

# Ícone do macOS ──────────────────────────────────────────────────────────────
png "$src/icone-mac.svg" 1024 1024 "$res/mac-icon.png"
if command -v iconutil >/dev/null; then
  set_dir="$tmp/AppIcon.iconset"
  mkdir "$set_dir"
  for n in 16 32 128 256 512; do
    png "$src/icone-mac.svg" "$n" "$n" "$set_dir/icon_${n}x${n}.png"
    png "$src/icone-mac.svg" $((n * 2)) $((n * 2)) "$set_dir/icon_${n}x${n}@2x.png"
  done
  iconutil -c icns "$set_dir" -o "$raiz/flutter/macos/Runner/AppIcon.icns"
else
  echo "aviso: iconutil ausente; flutter/macos/Runner/AppIcon.icns não foi regenerado" >&2
fi

# Logo da tela principal (common.dart: loadLogo, caixa máx. 300x60) ─────────
# 900 px de largura: nítida até 3x na largura que a coluna da esquerda dá.
png "$src/logo-claro.svg" 900 288 "$assets/logo_light.png"
png "$src/logo-escuro.svg" 900 288 "$assets/logo_dark.png"
cp "$assets/logo_light.png" "$assets/logo.png"

echo "ok: ícones e logos regenerados"
