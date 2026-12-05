#!/usr/bin/env bash
# Run inside a package tree extracted with dpkg-deb -R.
set -euo pipefail

app=smtacessoremoto
share=usr/share
bundle=$share/$app
unit=$bundle/files/systemd
assets="$(cd "$(dirname "$0")/../../res" && pwd)"

mv "$share/rustdesk" "$bundle"
mv "$bundle/rustdesk" "$bundle/$app"
mv "$unit/rustdesk.service" "$unit/$app.service"
sed -i "s/rustdesk/$app/g; s/^Description=RustDesk$/Description=SMT Acesso Remoto/" "$unit/$app.service"
for script in preinst postinst prerm postrm; do
    sed -i "s/rustdesk/$app/g" "DEBIAN/$script"
done
# The official package's legacy system-wide Sciter cleanup does not apply here.
sed -i '/rm -rf \/usr\/bin\/libsciter-gtk.so/d' DEBIAN/preinst

for suffix in '' '-link'; do
    desktop="$share/applications/$app$suffix.desktop"
    mv "$share/applications/rustdesk$suffix.desktop" "$desktop"
    # GTK loads the icon named rustdesk from hicolor.
    sed -i "/^Icon=/!s/rustdesk/$app/g; s/^Name=RustDesk$/Name=SMT Acesso Remoto/" "$desktop"
done
for size in 32 64 128; do
    mkdir -p "$share/icons/hicolor/${size}x${size}/apps"
    install -m644 "$assets/${size}x${size}.png" "$share/icons/hicolor/${size}x${size}/apps/rustdesk.png"
done

# The DRM loader requires /usr/lib/rustdesk/libdrmtap.so.0.
test -f usr/lib/rustdesk/libdrmtap.so.0
test -x "$bundle/$app"
test -f "$bundle/lib/librustdesk.so"
sed -i "s/^Package: rustdesk$/Package: $app/; s/^Conflicts: /Conflicts: rustdesk, /; s/^Description: .*/Description: SMT Acesso Remoto/" DEBIAN/control
find . -type f ! -path './DEBIAN/*' -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums
