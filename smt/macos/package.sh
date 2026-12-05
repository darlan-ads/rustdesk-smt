#!/usr/bin/env bash
set -euo pipefail

arch=${1:?expected aarch64 or x86_64}
case "$arch" in
  aarch64) slice=arm64 ;;
  x86_64) slice=x86_64 ;;
  *) exit 2 ;;
esac

name=SMTAcessoRemoto
display='SMT Acesso Remoto'
bundle_id=br.com.smtsystems.acessoremoto
dmg="SMT-Acesso-Remoto-$arch.dmg"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app="$stage/$name.app"
ditto flutter/build/macos/Build/Products/Release/RustDesk.app "$app"
mv "$app/Contents/MacOS/RustDesk" "$app/Contents/MacOS/$name"
plist="$app/Contents/Info.plist"
plutil -replace CFBundleExecutable -string "$name" "$plist"
plutil -replace CFBundleName -string "$name" "$plist"
plutil -replace CFBundleDisplayName -string "$display" "$plist"
plutil -replace CFBundleIdentifier -string "$bundle_id" "$plist"
plutil -replace CFBundleURLTypes.0.CFBundleURLName -string "$bundle_id" "$plist"
plutil -replace CFBundleURLTypes.0.CFBundleURLSchemes.0 -string smtacessoremoto "$plist"

for executable in "$name" service; do
  test -x "$app/Contents/MacOS/$executable"
  lipo "$app/Contents/MacOS/$executable" -verify_arch "$slice"
done
cmp flutter/macos/Runner/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
entitlements=flutter/macos/Runner/Release.entitlements
if [[ -n ${MACOS_P12_BASE64:-} ]]; then
  bash .github/scripts/sign-macos-app.sh "$app" "${MACOS_CODESIGN_IDENTITY:?Missing Developer ID identity}" "$entitlements"
else
  codesign --force --sign - "$app/Contents/MacOS/service"
  codesign --force --deep --sign - "$app"
  codesign --force --sign - --entitlements "$entitlements" "$app"
  codesign --verify --deep --strict --verbose=2 "$app"
fi
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
test "$("$app/Contents/MacOS/$name" --version)" = "$version"

ln -s /Applications "$stage/Applications"
hdiutil create -volname "$display" -srcfolder "$stage" -fs HFS+ -format UDZO "$dmg"
if [[ -n ${MACOS_P12_BASE64:-} ]]; then
  codesign --force --timestamp --sign "$MACOS_CODESIGN_IDENTITY" "$dmg"
  codesign --verify --strict "$dmg"
fi
hdiutil verify "$dmg"
