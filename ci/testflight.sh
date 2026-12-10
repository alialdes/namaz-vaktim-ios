#!/bin/bash
# Uygulamayı App Store dağıtım imzasıyla derler ve TestFlight'a yükler.
# Gerekli depo gizli değerleri: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (.p8 dosyasının içeriği), TEAM_ID.
# Anahtarın yetkisi Admin olmalıdır (sertifika ve profil oluşturabilmek için).
set -eu
for d in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 TEAM_ID; do
  if [ -z "${!d:-}" ]; then echo "Eksik gizli deger: $d"; exit 1; fi
done

# App Store yüklemesi iOS 26 SDK'sını ister: kurulu en yeni Xcode 26 seçilir.
XCODE=$(ls -d /Applications/Xcode_26*.app 2>/dev/null | sort -V | tail -1 || true)
if [ -z "$XCODE" ]; then echo "Xcode 26 bulunamadi:"; ls /Applications | grep -i xcode; exit 1; fi
sudo xcode-select -s "$XCODE"
xcodebuild -version | tr '\n' ' '; echo

GECICI="$RUNNER_TEMP/imza"
mkdir -p "$GECICI"
ANAHTAR="$RUNNER_TEMP/AuthKey_${ASC_KEY_ID}.p8"
printf '%s\n' "$ASC_KEY_P8" > "$ANAHTAR"
ZINCIR="$RUNNER_TEMP/derleme.keychain-db"
PY="$RUNNER_TEMP/ortam/bin/python"

temizlik() {
  "$PY" ci/imza.py temizle "$GECICI" || true
  security delete-keychain "$ZINCIR" 2>/dev/null || true
  rm -rf "$ANAHTAR" "$GECICI"
}
trap temizlik EXIT

python3 -m venv "$RUNNER_TEMP/ortam" && "$RUNNER_TEMP/ortam/bin/pip" -q install "pyjwt[crypto]"

# Geçici dağıtım sertifikası ve profiller
/usr/bin/openssl genrsa -out "$GECICI/anahtar.pem" 2048 2>/dev/null
/usr/bin/openssl req -new -key "$GECICI/anahtar.pem" -out "$GECICI/istek.csr" -subj "/CN=NamazVaktim CI/C=TR"
SAYI=$((100 + GITHUB_RUN_NUMBER))
"$PY" ci/imza.py hazirla "$GECICI/istek.csr" "$GECICI" "$SAYI"
/usr/bin/openssl x509 -inform DER -in "$GECICI/sertifika.cer" -out "$GECICI/sertifika.pem"
PAROLA=$(/usr/bin/openssl rand -hex 12)
/usr/bin/openssl pkcs12 -export -inkey "$GECICI/anahtar.pem" -in "$GECICI/sertifika.pem" -out "$GECICI/sertifika.p12" -passout "pass:$PAROLA"

security create-keychain -p "$PAROLA" "$ZINCIR"
security set-keychain-settings -lut 21600 "$ZINCIR"
security unlock-keychain -p "$PAROLA" "$ZINCIR"
security import "$GECICI/sertifika.p12" -k "$ZINCIR" -P "$PAROLA" -A -t cert -f pkcs12 > /dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$PAROLA" "$ZINCIR" > /dev/null
security list-keychains -d user -s "$ZINCIR" $(security list-keychains -d user | tr -d '"')
security find-identity -v -p codesigning "$ZINCIR" | tail -2 | sed 's/[0-9A-F]\{40\}/***/'

for ad in uygulama widget; do
  UUID=$(cat "$GECICI/$ad.uuid")
  for hedef in "$HOME/Library/MobileDevice/Provisioning Profiles" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"; do
    mkdir -p "$hedef"; cp "$GECICI/$ad.mobileprovision" "$hedef/$UUID.mobileprovision"
  done
done
PROFIL_UYG=$(cat "$GECICI/uygulama.ad")
PROFIL_WID=$(cat "$GECICI/widget.ad")

# Profil adları hedeflere yazılır (yalnızca bu derleme için).
"$PY" - "$PROFIL_UYG" "$PROFIL_WID" <<'PYEOF'
import io, sys
m = io.open("project.yml", encoding="utf-8").read()
a = "        PRODUCT_BUNDLE_IDENTIFIER: com.huzur.namazvakitleri\n"
b = "        PRODUCT_BUNDLE_IDENTIFIER: com.huzur.namazvakitleri.widget\n"
assert m.count(a) == 1 and m.count(b) == 1
m = m.replace(a, a + '        PROVISIONING_PROFILE_SPECIFIER: "%s"\n' % sys.argv[1])
m = m.replace(b, b + '        PROVISIONING_PROFILE_SPECIFIER: "%s"\n' % sys.argv[2])
io.open("project.yml", "w", encoding="utf-8").write(m)
PYEOF

which xcodegen >/dev/null 2>&1 || brew install xcodegen >/dev/null 2>&1
xcodegen generate > /dev/null

xcodebuild -project NamazVaktim.xcodeproj -scheme NamazVaktim -configuration Release \
  -destination "generic/platform=iOS" -archivePath cikti/NamazVaktim.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Distribution" \
  OTHER_CODE_SIGN_FLAGS="--keychain $ZINCIR" CURRENT_PROJECT_VERSION="$SAYI" \
  archive > arsiv.log 2>&1 || { grep -E "error:" arsiv.log | sort -u | head -40; tail -25 arsiv.log; exit 1; }
echo "Arsiv tamam"

cat > "$RUNNER_TEMP/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>${TEAM_ID}</string>
  <key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Apple Distribution</string>
  <key>provisioningProfiles</key><dict>
    <key>com.huzur.namazvakitleri</key><string>${PROFIL_UYG}</string>
    <key>com.huzur.namazvakitleri.widget</key><string>${PROFIL_WID}</string>
  </dict>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict></plist>
PLIST

xcodebuild -exportArchive -archivePath cikti/NamazVaktim.xcarchive -exportOptionsPlist "$RUNNER_TEMP/export.plist" \
  -exportPath cikti/yukleme -authenticationKeyPath "$ANAHTAR" -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID" > yukleme.log 2>&1 || { grep -E "error|Error|failed" yukleme.log | sort -u | cut -c1-600 | head -30; exit 1; }
grep -E "Upload succeeded|EXPORT SUCCEEDED|Uploaded" yukleme.log | head -5
echo "TestFlight'a yuklendi: surum 1.6 ($SAYI)"
