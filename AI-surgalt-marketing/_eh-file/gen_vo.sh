#!/usr/bin/env bash
# Generates the 7 Mongolian voice-over lines with VoiceStudio (OmniVoice) on the local backend.
# Usage: gen_vo.sh <outdir> "<instruct>" <seed> [line numbers...]
set -euo pipefail
OUT=$1; INSTRUCT=$2; SEED=$3; shift 3
mkdir -p "$OUT"
LINES=(
  ""
  "Хүүхэд тань эй айг юунд ашигладаг вэ?"
  "Даалгавраа хуулахад уу?"
  "Эсвэл өөрөө ямар нэг зүйл бүтээхэд үү?"
  "Судалгаагаар өсвөр насны арван хүүхэд тутмын долоо нь хичээлдээ эй ай ашигладаг. Харин зөв хэрэглэхийг цөөхөн нь л заалгасан."
  "Бид долоо хоногт хүүхдийг тань постер, видео, вэб сайт, апп бүтээж, эй айг зөв, ёс зүйтэй хэрэглэхэд сургана."
  "Нэг ээлжид ердөө арван тав сурагч. Сүүлийн өдөр хүүхэд тань бүтээлээ танд үзүүлнэ."
  "Бүртгэл явагдаж байна. Элсэлтийн шалгалт өгөх бол хоёрдугаар ээлжид бүртгүүлээрэй."
)
IDS=("$@"); [ ${#IDS[@]} -eq 0 ] && IDS=(1 2 3 4 5 6 7)
for i in "${IDS[@]}"; do
  f="$OUT/vo$i.wav"
  code=$(curl -sS -m 1700 -o "$f" -w '%{http_code}' -X POST http://127.0.0.1:3900/generate \
    --form-string "text=${LINES[$i]}" --form-string language=mn --form-string "instruct=$INSTRUCT" \
    --form-string seed="$SEED" --form-string num_step=32 ${DUR:+--form-string duration=$DUR})
  if [ "$code" != 200 ]; then echo "line $i: HTTP $code $(head -c 400 "$f")"; rm -f "$f"; continue; fi
  d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null || echo bad)
  echo "line $i: $d s"
done
