#!/usr/bin/env bash
# Utilitas emulator untuk verifikasi & screenshot dokumentasi.
#   tool/emu.sh shot <nama>        → docs/screenshots/<nama>.png
#   tool/emu.sh tap <x> <y>        → ketuk koordinat piksel fisik
#   tool/emu.sh find "<teks>"      → cetak pusat elemen (uiautomator) yang memuat teks/desc
#   tool/emu.sh text "<teks>"      → ketik teks (spasi di-escape)
set -euo pipefail
ADB="${ADB:-D:/Android/Sdk/platform-tools/adb.exe}"
cmd="$1"; shift
case "$cmd" in
  shot) mkdir -p docs/screenshots; "$ADB" exec-out screencap -p > "docs/screenshots/$1.png"; echo "docs/screenshots/$1.png" ;;
  tap) "$ADB" shell input tap "$1" "$2" ;;
  key) "$ADB" shell input keyevent "$1" ;;
  text) "$ADB" shell input text "$(printf '%s' "$1" | sed 's/ /%s/g')" ;;
  swipe) "$ADB" shell input swipe "$@" ;;
  find)
    "$ADB" shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
    "$ADB" exec-out cat /sdcard/ui.xml | python -c "
import sys,re
xml=sys.stdin.read(); q=sys.argv[1].lower()
for m in re.finditer(r'<node [^>]*>', xml):
    n=m.group(0)
    t=re.search(r' text=\"([^\"]*)\"',n).group(1); d=re.search(r'content-desc=\"([^\"]*)\"',n).group(1)
    if q in t.lower() or q in d.lower():
        b=list(map(int,re.findall(r'\d+',re.search(r'bounds=\"([^\"]*)\"',n).group(1))))
        print((b[0]+b[2])//2,(b[1]+b[3])//2,'|',(t or d).replace(chr(10),' / ')[:60])
" "$1" ;;
  *) echo "perintah tidak dikenal: $cmd" >&2; exit 1 ;;
esac
