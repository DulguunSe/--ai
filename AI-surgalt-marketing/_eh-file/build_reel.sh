#!/usr/bin/env bash
# Builds 7 reel segments with text overlays and joins them into a 35 s rough cut.
set -euo pipefail
D=/tmp/claude-0/s/538629410415/scratchpad/dl
B=/tmp/claude-0/s/538629410415/scratchpad/build
cd "$B"
ENC=(-r 24 -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k -ar 48000 -ac 2 -movflags +faststart)
FIN="fade=in:st=0:d=0.25:alpha=1"

# 1. Hook: clip A 0-3 s + caption
ffmpeg -v error -y -i $D/clipA.mp4 -framerate 24 -loop 1 -t 3 -i ov_s1.png -filter_complex \
 "[0:v]trim=0:3,setpts=PTS-STARTPTS[v0];[1:v]format=rgba,$FIN[o];[v0][o]overlay=0:0:shortest=1[v];[0:a]atrim=0:3,asetpts=PTS-STARTPTS,volume=0.6[a]" \
 -map "[v]" -map "[a]" -t 3 "${ENC[@]}" seg1.mp4

# 2. Problem: clip B 4 s
ffmpeg -v error -y -i $D/clipB.mp4 -framerate 24 -loop 1 -t 4 -i ov_s2.png -filter_complex \
 "[0:v]trim=0:4,setpts=PTS-STARTPTS[v0];[1:v]format=rgba,$FIN[o];[v0][o]overlay=0:0:shortest=1[v];[0:a]atrim=0:4,asetpts=PTS-STARTPTS,volume=0.6[a]" \
 -map "[v]" -map "[a]" -t 4 "${ENC[@]}" seg2.mp4

# 3. Turn: clip C 0-3 s + two AI-made posters 1.5 s each, caption over all 6 s
for p in student parent; do
  ffmpeg -v error -y -f lavfi -i color=c=0x0B1020:s=1080x1920 -i poster_$p.png -filter_complex \
   "[1:v]scale=820:-1[p];[0:v][p]overlay=(W-w)/2:120" -frames:v 1 comp_$p.png
  ffmpeg -v error -y -loop 1 -i comp_$p.png -vf \
   "zoompan=z='min(zoom+0.0012,1.05)':d=36:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1080x1920:fps=24,format=yuv420p" \
   -frames:v 36 -r 24 -c:v libx264 -crf 18 -pix_fmt yuv420p zoom_$p.mp4
done
ffmpeg -v error -y -i $D/clipC.mp4 -i zoom_student.mp4 -i zoom_parent.mp4 -framerate 24 -loop 1 -t 6 -i ov_s3.png \
 -f lavfi -t 3 -i anullsrc=r=48000:cl=stereo -filter_complex \
 "[0:v]trim=0:3,setpts=PTS-STARTPTS,fps=24,format=yuv420p[c];[1:v]setpts=PTS-STARTPTS,fps=24,format=yuv420p[p1];[2:v]setpts=PTS-STARTPTS,fps=24,format=yuv420p[p2];\
[c][p1][p2]concat=n=3:v=1:a=0[mv];[3:v]format=rgba,$FIN[o];[mv][o]overlay=0:0:shortest=1[v];\
[0:a]atrim=0:3,asetpts=PTS-STARTPTS,volume=0.6,aformat=sample_rates=48000:channel_layouts=stereo[ca];[ca][4:a]concat=n=2:v=0:a=1[a]" \
 -map "[v]" -map "[a]" -t 6 "${ENC[@]}" seg3.mp4

# 4. Proof: clip D slowed to 6 s, 7/10 then 27%
ffmpeg -v error -y -i $D/clipD.mp4 -framerate 24 -loop 1 -t 6 -i ov_s4a.png -framerate 24 -loop 1 -t 6 -i ov_s4b.png -filter_complex \
 "[0:v]setpts=1.2*PTS,fps=24[v0];[1:v]format=rgba,$FIN[o1];[2:v]format=rgba,fade=in:st=3:d=0.25:alpha=1[o2];\
[v0][o1]overlay=0:0:enable='between(t,0,3)'[v1];[v1][o2]overlay=0:0:enable='gte(t,3)'[v];[0:a]atempo=0.8333,volume=0.5[a]" \
 -map "[v]" -map "[a]" -t 6 "${ENC[@]}" seg4.mp4

# 5. Offer: clip F 7 s
ffmpeg -v error -y -i $D/clipF.mp4 -framerate 24 -loop 1 -t 7 -i ov_s5.png -filter_complex \
 "[0:v]trim=0:7,setpts=PTS-STARTPTS[v0];[1:v]format=rgba,$FIN[o];[v0][o]overlay=0:0:shortest=1[v];[0:a]atrim=0:7,asetpts=PTS-STARTPTS,volume=0.6[a]" \
 -map "[v]" -map "[a]" -t 7 "${ENC[@]}" seg5.mp4

# 6. Trust: clip E 4 s
ffmpeg -v error -y -i $D/clipE.mp4 -framerate 24 -loop 1 -t 4 -i ov_s6.png -filter_complex \
 "[0:v]trim=0:4,setpts=PTS-STARTPTS[v0];[1:v]format=rgba,$FIN[o];[v0][o]overlay=0:0:shortest=1[v];[0:a]atrim=0:4,asetpts=PTS-STARTPTS,volume=0.6[a]" \
 -map "[v]" -map "[a]" -t 4 "${ENC[@]}" seg6.mp4

# 7. Call to action: clip D background 5 s + end card, fade out audio
ffmpeg -v error -y -i $D/clipD.mp4 -framerate 24 -loop 1 -t 5 -i ov_s7.png -filter_complex \
 "[0:v]trim=0:5,setpts=PTS-STARTPTS[v0];[1:v]format=rgba,fade=in:st=0:d=0.35:alpha=1[o];[v0][o]overlay=0:0:shortest=1[v];[0:a]atrim=0:5,asetpts=PTS-STARTPTS,volume=0.5,afade=t=out:st=4:d=1[a]" \
 -map "[v]" -map "[a]" -t 5 "${ENC[@]}" seg7.mp4

printf "file '%s'\n" seg1.mp4 seg2.mp4 seg3.mp4 seg4.mp4 seg5.mp4 seg6.mp4 seg7.mp4 > list.txt
ffmpeg -v error -y -f concat -safe 0 -i list.txt -c copy -movflags +faststart rough.mp4
for f in seg*.mp4 rough.mp4; do printf "%s %s\n" "$f" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 $f)"; done
