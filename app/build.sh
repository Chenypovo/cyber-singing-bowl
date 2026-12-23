#!/bin/zsh
# Builds dist/颂钵.app for Apple silicon and Intel. Extra arguments go to swiftc.
set -e
cd "${0:a:h}"
python3 make_page.py
OUT="${OUT:-../dist/颂钵.app}"
rm -rf "$OUT"; mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp -R web "$OUT/Contents/Resources/web"
cp icon.icns "$OUT/Contents/Resources/icon.icns"
cp ../LICENSE ../THIRD-PARTY.md "$OUT/Contents/Resources/"
for l in "en:Singing Bowl" "zh-Hans:颂钵"; do # the name Finder and the Dock show, by system language
  mkdir "$OUT/Contents/Resources/${l%%:*}.lproj"
  echo "\"CFBundleDisplayName\" = \"${l#*:}\"; \"CFBundleName\" = \"${l#*:}\";" > "$OUT/Contents/Resources/${l%%:*}.lproj/InfoPlist.strings"
done
cat > "$OUT/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>颂钵</string>
<key>CFBundleDisplayName</key><string>颂钵</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>LSHasLocalizedDisplayName</key><true/>
<key>CFBundleIdentifier</key><string>local.singing-bowl</string>
<key>CFBundleExecutable</key><string>SingingBowl</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for a in arm64 x86_64; do
  swiftc -O -target $a-apple-macosx14.0 -o "$T/$a" main.swift settings.swift "$@" &
  pids+=($!)
done
for p in $pids; do wait $p; done
lipo -create "$T/arm64" "$T/x86_64" -output "$OUT/Contents/MacOS/SingingBowl"
codesign --force --sign - "$OUT" 2>/dev/null
echo "built $OUT"
