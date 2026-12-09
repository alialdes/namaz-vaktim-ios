#!/bin/bash
# Gerçek cihaz için imzasız IPA üretir (kurulurken kullanıcının Apple hesabıyla imzalanır).
set -eu
which xcodegen >/dev/null 2>&1 || brew install xcodegen >/dev/null 2>&1
xcodegen generate
xcodebuild -project NamazVaktim.xcodeproj -scheme NamazVaktim -configuration Release -sdk iphoneos \
  -destination "generic/platform=iOS" -derivedDataPath cikti-ipa \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= build > ipa.log 2>&1 || { grep -E "error:" ipa.log | head -50; tail -30 ipa.log; exit 1; }
APP=$(find cikti-ipa/Build/Products/Release-iphoneos -name "NamazVaktim.app" -maxdepth 1 | head -1)
rm -rf Payload && mkdir Payload && cp -R "$APP" Payload/
zip -qry NamazVaktim.ipa Payload
ls -la NamazVaktim.ipa
