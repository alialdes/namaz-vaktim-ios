#!/bin/bash
# Projeyi üretir, simülatör için derler, uygulamayı çalıştırıp ekran görüntüleri alır.
set -u
mkdir -p sonuc
xcodebuild -version > sonuc/ortam.txt 2>&1
which xcodegen >/dev/null 2>&1 || brew install xcodegen >/dev/null 2>&1
xcodegen generate > sonuc/xcodegen.txt 2>&1 || { echo "xcodegen basarisiz" > sonuc/durum.txt; exit 1; }

UDID=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9]( |$|\()" | grep -v -E "Pro|Plus|Max|e \(" | head -1 | grep -oE "[0-9A-F-]{36}")
[ -z "$UDID" ] && UDID=$(xcrun simctl list devices available | grep "iPhone" | head -1 | grep -oE "[0-9A-F-]{36}")
xcrun simctl list devices available | grep "$UDID" >> sonuc/ortam.txt

xcodebuild -project NamazVaktim.xcodeproj -scheme NamazVaktim -configuration Debug -sdk iphonesimulator \
  -destination "id=$UDID" -derivedDataPath cikti CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM= build > derleme.log 2>&1
KOD=$?
grep -E "error:|warning: (var|imm|unused|unre)" derleme.log | sed "s#$PWD/##" | sort -u | head -300 > sonuc/hatalar.txt
tail -40 derleme.log > sonuc/derleme-sonu.txt
if [ $KOD -ne 0 ]; then echo "derleme basarisiz" > sonuc/durum.txt; exit 1; fi

APP=$(find cikti/Build/Products -name "NamazVaktim.app" -maxdepth 3 | head -1)
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b > /dev/null 2>&1
xcrun simctl install "$UDID" "$APP"
xcrun simctl status_bar "$UDID" override --time "09:41" --batteryState charged --batteryLevel 100 --cellularBars 4 || true

BID=com.huzur.namazvakitleri
ORTAK="-secildi YES -ulkeId 2 -sehirId 539 -sehir İstanbul -ilceId 9541 -ilce İstanbul"
# ci/ekranlar.txt: her satır "ad|bekleme|ek argümanlar"
while IFS='|' read -r AD BEKLE EK; do
  [ -z "$AD" ] && continue
  xcrun simctl terminate "$UDID" $BID > /dev/null 2>&1
  if [ "$EK" = "KURULUM" ]; then xcrun simctl launch "$UDID" $BID -dil tr > /dev/null
  else
    DIL="-dil tr"; case "$EK" in *-dil*) DIL="";; esac
    xcrun simctl launch "$UDID" $BID $ORTAK $DIL $EK > /dev/null
  fi
  sleep "$BEKLE"
  xcrun simctl io "$UDID" screenshot "sonuc/$AD.png" > /dev/null 2>&1
  sips -s format jpeg -s formatOptions 70 -Z 1400 "sonuc/$AD.png" --out "sonuc/$AD.jpg" > /dev/null 2>&1 && rm "sonuc/$AD.png"
done < ci/ekranlar.txt

# Çökme kayıtları
ls ~/Library/Logs/DiagnosticReports/ 2>/dev/null | grep -i namaz > sonuc/cokmeler.txt
for f in ~/Library/Logs/DiagnosticReports/NamazVaktim*; do [ -f "$f" ] && head -c 6000 "$f" > "sonuc/cokme-$(basename "$f").txt"; done
echo "tamam" > sonuc/durum.txt
