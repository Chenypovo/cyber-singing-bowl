#!/bin/zsh
# Redraws icon.icns. Only needed after changing the bowl or icon.template.html.
set -e
cd "${0:a:h}"
T=$(mktemp -d); trap 'rm -rf "$T" icon.html' EXIT
python3 - <<'P'
import pathlib
s=pathlib.Path('../index.html').read_text()
core=s[s.index('const rng='):s.index('/* ---------- pixel bowl')]
pathlib.Path('icon.html').write_text(pathlib.Path('icon.template.html').read_text().replace('/*CORE*/',core))
P
swiftc -target "$(uname -m)-apple-macosx14.0" -o "$T/render" make_icon.swift
"$T/render" "$PWD/icon.html" "$T/1024.png"
mkdir "$T/icon.iconset"
# No 16 or 32 px versions: macOS puts those on a grey plate, but scales the large ones down cleanly.
for s in 128 256 512; do
  sips -z $s $s "$T/1024.png" --out "$T/icon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$T/1024.png" --out "$T/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$T/icon.iconset" -o icon.icns
echo "wrote icon.icns"
