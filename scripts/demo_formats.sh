#!/bin/zsh
# Saves one sound in every format afconvert can write. Usage: demo_formats.sh <reference.wav> <output folder>
mkdir -p "$2"; cp "$1" "$2/Reference.wav"; cd "$2"
make() { afconvert Reference.wav "$1" "${@:2}" 2>/dev/null || { rm -f "$1"; echo "cannot make $1 on this Mac"; } }
make "AAC.m4a" -f m4af -d aac;            make "Lossless.m4a" -f m4af -d alac
make "Book.m4b" -f m4bf -d aac;           make "Ringtone.m4r" -f m4af -d aac
make "Raw.aac" -f adts -d aac;            make "Stream.loas" -f loas -d aac
make "Core.caf" -f caff -d LEI24;         make "Core Opus.caf" -f caff -d opus@48000
make "Free.flac" -f flac -d flac;         make "Web.opus" -f Oggf -d opus@48000
make "Apple.aiff" -f AIFF -d BEI24;       make "Apple.aifc" -f AIFC -d ima4
make "Unix.au" -f NeXT -d BEI16;          make "Unix.snd" -f NeXT -d BEF32
make "Long.w64" -f W64f -d LEI24;         make "Long.rf64" -f RF64 -d LEI16
make "Broadcast.wav" -f BW64 -d LEI24;    make "Old.sd2" -f Sd2f -d BEI16
make "Film.ac3" -f ac-3 -d ac-3;          make "Film.ec3" -f ec-3 -d ec-3
make "Phone.amr" -f amrf -d samr@8000 -c 1
make "Layer.mp3" -f MPG3 -d .mp3;         make "Layer.mp2" -f MPG2 -d .mp2
make "Twin.m4a" -f m4af -d aac;           make "Twin.caf" -f caff -d LEI16
make "Twin.flac" -f flac -d flac
exit 0
