#!/usr/bin/env bash
# Mixes 7 voice-over lines onto the rough cut: each line placed at its start time,
# the reel's ambient sound ducked under the voice, final loudness about -14 LUFS.
# Usage: mix_vo.sh <reel.mp4> <vo_dir> <out.mp4> <start1> ... <start7>
set -euo pipefail
REEL=$1; VO=$2; OUT=$3; shift 3
STARTS=("$@")
IN=(-i "$REEL"); FC=""; LABELS=""
for i in 1 2 3 4 5 6 7; do
  IN+=(-i "$VO/vo$i.wav")
  ms=$(python3 -c "print(int(round(${STARTS[$((i-1))]}*1000)))")
  FC+="[$i:a]aresample=48000,aformat=channel_layouts=stereo,highpass=f=80,loudnorm=I=-16:TP=-1.5:LRA=7,aresample=48000,adelay=${ms}|${ms}[v$i];"
  LABELS+="[v$i]"
done
FC+="${LABELS}amix=inputs=7:normalize=0:duration=longest,apad,atrim=0:35.02[vo];"
FC+="[vo]asplit=2[vo1][vo2];"
FC+="[0:a]volume=0.55[amb];[amb][vo1]sidechaincompress=threshold=0.03:ratio=6:attack=20:release=350[duck];"
FC+="[duck][vo2]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.0:LRA=9,aresample=48000[a]"
ffmpeg -v error -y "${IN[@]}" -filter_complex "$FC" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -ar 48000 -movflags +faststart -t 35.02 "$OUT"
ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT"
