#!/bin/zsh
# Builds the app and packs it into dist/Singing-Bowl-<version>.dmg.
set -e
cd "${0:a:h}"
./build.sh
V=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' ../dist/颂钵.app/Contents/Info.plist)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp -R ../dist/颂钵.app "$T/"
ln -s /Applications "$T/Applications"
hdiutil create -quiet -volname "颂钵 Singing Bowl" -srcfolder "$T" -fs HFS+ -format UDZO -ov "../dist/Singing-Bowl-$V.dmg"
echo "built dist/Singing-Bowl-$V.dmg"
