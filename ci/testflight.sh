#!/bin/bash
# Uygulamayı App Store Connect API anahtarıyla imzalar ve TestFlight'a yükler.
# Gerekli depo gizli değerleri: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (.p8 dosyasının içeriği), TEAM_ID.
set -eu
for d in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 TEAM_ID; do
  if [ -z "${!d:-}" ]; then echo "Eksik gizli deger: $d"; exit 1; fi
done
ANAHTAR="$RUNNER_TEMP/AuthKey_${ASC_KEY_ID}.p8"
printf '%s\n' "$ASC_KEY_P8" > "$ANAHTAR"
trap 'rm -f "$ANAHTAR"' EXIT
YETKI=(-allowProvisioningUpdates -authenticationKeyPath "$ANAHTAR" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")

which xcodegen >/dev/null 2>&1 || brew install xcodegen >/dev/null 2>&1
xcodegen generate
SAYI=$((100 + GITHUB_RUN_NUMBER))

# Arşiv geçici (ad-hoc) imzayla alınır: geliştirme profili kayıtlı cihaz ister, hesapta cihaz yok.
# Yetkiler (uygulama grubu) arşive işlenir; asıl dağıtım imzası dışa aktarmada atılır.
xcodebuild -project NamazVaktim.xcodeproj -scheme NamazVaktim -configuration Release \
  -destination "generic/platform=iOS" -archivePath cikti/NamazVaktim.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- PROVISIONING_PROFILE_SPECIFIER= \
  AD_HOC_CODE_SIGNING_ALLOWED=YES CURRENT_PROJECT_VERSION="$SAYI" \
  archive > arsiv.log 2>&1 || { grep -E "error:" arsiv.log | sort -u | head -40; tail -25 arsiv.log; exit 1; }

cat > "$RUNNER_TEMP/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>${TEAM_ID}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict></plist>
PLIST

xcodebuild -exportArchive -archivePath cikti/NamazVaktim.xcarchive -exportOptionsPlist "$RUNNER_TEMP/export.plist" \
  -exportPath cikti/yukleme "${YETKI[@]}" > yukleme.log 2>&1 || { grep -E "error|Error" yukleme.log | sort -u | head -40; tail -25 yukleme.log; exit 1; }
tail -5 yukleme.log
echo "TestFlight'a yuklendi: surum 1.6 ($SAYI)"
