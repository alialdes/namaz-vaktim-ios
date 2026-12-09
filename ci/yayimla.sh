#!/bin/bash
# Derleme sonuçlarını (hatalar, ekran görüntüleri) "ciktilar" dalına yazar.
set -u
[ -d sonuc ] || mkdir sonuc
[ -f sonuc/durum.txt ] || echo "yarim kaldi" > sonuc/durum.txt
echo "$GITHUB_SHA" > sonuc/surum.txt
cd sonuc
git init -q -b ciktilar
git config user.name "derleme"
git config user.email "derleme@users.noreply.github.com"
git add -A
git commit -q -m "Derleme sonucu $GITHUB_SHA"
git push -q -f "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" ciktilar
