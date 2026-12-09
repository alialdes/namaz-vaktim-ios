#!/bin/bash
# Uygulamayı yalnızca kayıtlı telefon(lar) için imzalar ve kablosuz kurulum bağlantısı üretir.
# App Store'a ya da TestFlight'a hiçbir şey yüklenmez.
# Gerekli gizli değerler: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8, TEAM_ID, CIHAZ_UDID.
set -eu
for d in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 TEAM_ID CIHAZ_UDID; do
  if [ -z "${!d:-}" ]; then echo "Eksik gizli deger: $d"; exit 1; fi
done
python3 -m venv "$RUNNER_TEMP/ortam" && "$RUNNER_TEMP/ortam/bin/pip" -q install "pyjwt[crypto]"
"$RUNNER_TEMP/ortam/bin/python" ci/cihaz_kaydet.py

ANAHTAR="$RUNNER_TEMP/AuthKey_${ASC_KEY_ID}.p8"
printf '%s\n' "$ASC_KEY_P8" > "$ANAHTAR"
trap 'rm -f "$ANAHTAR"' EXIT
YETKI=(-allowProvisioningUpdates -allowProvisioningDeviceRegistration -authenticationKeyPath "$ANAHTAR" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")

which xcodegen >/dev/null 2>&1 || brew install xcodegen >/dev/null 2>&1
xcodegen generate
SAYI=$((100 + GITHUB_RUN_NUMBER))

xcodebuild -project NamazVaktim.xcodeproj -scheme NamazVaktim -configuration Release \
  -destination "generic/platform=iOS" -archivePath cikti/NamazVaktim.xcarchive \
  "${YETKI[@]}" DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION="$SAYI" \
  archive > arsiv.log 2>&1 || { grep -E "error:" arsiv.log | sort -u | head -40; tail -25 arsiv.log; exit 1; }

cat > "$RUNNER_TEMP/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>release-testing</string>
  <key>teamID</key><string>${TEAM_ID}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>compileBitcode</key><false/>
  <key>thinning</key><string>&lt;none&gt;</string>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath cikti/NamazVaktim.xcarchive -exportOptionsPlist "$RUNNER_TEMP/export.plist" \
  -exportPath cikti/cihaz "${YETKI[@]}" > disa.log 2>&1 || { grep -E "error|Error" disa.log | sort -u | head -40; tail -25 disa.log; exit 1; }
IPA=$(find cikti/cihaz -name "*.ipa" | head -1)
cp "$IPA" NamazVaktim-cihaz.ipa

gh release delete ios-cihaz -y --cleanup-tag || true
sleep 5
gh release create ios-cihaz NamazVaktim-cihaz.ipa --target "$GITHUB_SHA" --title "Namaz Vaktim iOS (kayitli telefon icin)" \
  --notes "Yalnizca gelistirici hesabina kayitli telefonlara kurulur."

# Kablosuz kurulum için bildirim dosyası "kurulum" dalına yazılır.
mkdir -p kurulum && cd kurulum
cat > manifest.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>items</key><array><dict>
  <key>assets</key><array><dict>
    <key>kind</key><string>software-package</string>
    <key>url</key><string>https://github.com/${GITHUB_REPOSITORY}/releases/download/ios-cihaz/NamazVaktim-cihaz.ipa</string>
  </dict></array>
  <key>metadata</key><dict>
    <key>bundle-identifier</key><string>com.huzur.namazvakitleri</string>
    <key>bundle-version</key><string>1.5</string>
    <key>kind</key><string>software</string>
    <key>title</key><string>Namaz Vaktim</string>
  </dict>
</dict></array></dict></plist>
PLIST
echo "$SAYI" > surum.txt
git init -q -b kurulum
git config user.name "derleme"; git config user.email "derleme@users.noreply.github.com"
git add -A && git commit -q -m "Kurulum $SAYI"
git push -q -f "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" kurulum
echo "Hazir: surum 1.5 ($SAYI)"
