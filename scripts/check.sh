#!/bin/zsh
# Runs every check without opening an audio device, against a generated demo library.
# Your own samples, app data and speakers are not touched.
set -e; cd "$(dirname "$0")/.."; swift build -c release
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 scripts/demo_library.py "$W/demo"
B=.build/release/Fetcher; P="Splice/sounds/packs/Night Circuit DnB/Demo_-_Night_Circuit_DnB/loops/bass_loops"
run() {  # name, part, watch seconds
  mkdir -p "$W/$1/home"; cp -R "$W/demo" "$W/$1/lib"
  print -r -- '{"likes":[],"collections":[],"hidden":[],"volume":0.8,"muted":true,"loop":false,"folders":[{"id":"demo","name":"My Samples","kind":"folder","path":"'"$W/$1/lib/My Samples"'"}]}' > "$W/$1/home/user.json"
  env FETCHER_SILENT=1 FETCHER_HOME="$W/$1/home" FETCHER_SPLICE="$W/$1/lib/Splice/sounds" FETCHER_ONLY_SPLICE=1 ${2:+FETCHER_PART=$2} ${3:+FETCHER_WATCH_SECONDS=$3} \
    perl -e 'alarm 90; exec @ARGV' $B --check "$W/$1/shots" > "$W/$1.log" 2>&1 || true
}
features() { for n in 1 2 3; do rm -rf "$W/feature"; run feature feature; grep -q '^DISTURBED' "$W/feature.log" || break; done }  # again if the real mouse got in the way
formats() {
  mkdir -p "$W/formats/home"; scripts/demo_formats.sh "$(find "$W/demo" -name '*drum_loop_steppers.wav')" "$W/formats/lib" > /dev/null
  print -r -- '{"likes":[],"collections":[],"hidden":[],"volume":0.8,"muted":true,"loop":false,"folders":[{"id":"f","name":"Formats","kind":"folder","path":"'"$W/formats/lib"'"}]}' > "$W/formats/home/user.json"
  env FETCHER_SILENT=1 FETCHER_PART=formats FETCHER_HOME="$W/formats/home" FETCHER_SPLICE="$W/none" FETCHER_ONLY_SPLICE=1 perl -e 'alarm 60; exec @ARGV' $B --check "$W/formats/shots" > "$W/formats.log" 2>&1 || true
}
run wave wave & features & formats & run main "" 20 &
# A new Splice download that arrives in two pieces
for i in {1..600}; do grep -q '^watching' "$W/main.log" 2>/dev/null && break; sleep 0.1; done
S="$W/demo/$P/NC_174_bass_loop_anthem_Fmin.wav"; T="$W/main/lib/$P/NC_174_bass_loop_fresh_Fmin.wav"
head -c 100000 "$S" > "$T"; sleep 1; cat "$S" > "$T"; wait
ok=1; need() { if grep -q -- "$2" "$W/$1.log"; then echo "ok    $3"; else echo "FAIL  $3"; tail -25 "$W/$1.log"; ok=0; fi }
need wave 'WAVE ALL OK' 'waveform clicks play from the clicked position'
need feature 'FEATURES ALL OK' 'search, tags, editing, BPM ranges, languages'
need formats 'FORMATS ALL OK' 'every file format is listed, sounds the same and drags out as WAV, AIFF or MP3'
need main 'muted peak 0.0 playing true' 'muted preview is silent'
need main 'drag row .* not treated as click true' 'dragging a row does not play it'
need main 'analyzed new: .*5.5.*174 Fm' 'a new download shows up and is analyzed'
[ -n "$1" ] && { mkdir -p "$1"; for x in wave feature main; do cp "$W/$x.log" "$1/"; [ -d "$W/$x/shots" ] && cp -R "$W/$x/shots" "$1/$x"; done }
[ $ok = 1 ]
