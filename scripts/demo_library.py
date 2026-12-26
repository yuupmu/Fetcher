#!/usr/bin/env python3
"""Builds a small library of synthesized samples for screenshots and checks.

Every sound is generated here and every pack name is made up.
Usage: scripts/demo_library.py <output folder>
"""
import array, math, random, sys, wave
from pathlib import Path

RATE = 44100
NOTES = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def write(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    top = max(1e-9, max(abs(x) for x in samples))
    pcm = array.array("h", (int(x / top * 29000) for x in samples))
    if sys.byteorder == "big":
        pcm.byteswap()
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def hz(note, octave):
    return 440 * 2 ** ((NOTES[note] - 9) / 12 + octave - 4)


def drum(r, start, end, noise, decay, seconds):
    phase, out = 0.0, []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += 2 * math.pi * (end + (start - end) * math.exp(-t * 32)) / RATE
        out.append((math.sin(phase) * (1 - noise) + r.uniform(-1, 1) * noise) * math.exp(-t * decay))
    return out


def tone(freq, seconds, harmonics, attack, decay):
    out = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        x = sum(math.sin(2 * math.pi * freq * h * t) / h for h in range(1, harmonics + 1))
        out.append(x * min(1, t / attack) * math.exp(-t * decay))
    return out


def loop(bpm, beats, hits):
    """hits: (beat, sound) pairs mixed into a loop of exactly `beats` beats."""
    n = round(beats * 60 / bpm * RATE)
    out = [0.0] * n
    for beat, sound in hits:
        at = int(beat * 60 / bpm * RATE)
        for i, x in enumerate(sound[: n - at]):
            out[at + i] += x
    return out


def main(root):
    r = random.Random(7)
    kick = lambda: drum(r, r.uniform(140, 220), r.uniform(42, 58), 0.02, r.uniform(9, 16), 0.4)
    snare = lambda: drum(r, 260, r.uniform(170, 210), 0.65, r.uniform(16, 24), 0.3)
    closed = lambda: drum(r, 8000, 7000, 0.95, r.uniform(60, 90), 0.12)
    opened = lambda: drum(r, 8000, 7000, 0.95, r.uniform(9, 14), 0.5)
    shaker = lambda: drum(r, 5000, 5000, 1.0, 38, 0.16)

    dnb = root / "Splice/sounds/packs/Night Circuit DnB/Demo_-_Night_Circuit_DnB"
    for name, key, octave in [("anthem", "F", 1), ("rolling", "G", 1), ("wobble", "D#", 1), ("reese_dark", "F#", 1), ("reese_wide", "A", 1), ("tunnel", "C", 2), ("glide", "E", 1)]:
        bass = [(b, tone(hz(key, octave), 0.3, 9, 0.004, r.uniform(3, 7))) for b in sorted(r.sample([x / 2 for x in range(16)], 9))]
        write(dnb / f"loops/bass_loops/NC_174_bass_loop_{name}_{key}min.wav", loop(174, 8, bass))
    for name in ["steppers", "halftime"]:
        beat = [(b, kick()) for b in (0, 2.5, 4, 6.5)] + [(b, snare()) for b in (1, 3, 5, 7)] + [(b / 2, closed()) for b in range(16)]
        write(dnb / f"loops/drum_loops/NC_174_drum_loop_{name}.wav", loop(174, 8, beat))
    write(dnb / "loops/snare_loops/NC_174_snare_loop_ghost.wav", loop(174, 4, [(b, snare()) for b in (1, 1.75, 3, 3.5)]))

    lofi = root / "Splice/sounds/packs/Soft Static Lo-Fi/Demo_-_Soft_Static_Lo-Fi"
    for name, key in [("porch", "C"), ("rainy", "A"), ("slow_tape", "D")]:
        chords = [(b, [sum(v) for v in zip(*(tone(hz(key, 3) * 2 ** (s / 12), 1.4, 4, 0.02, 2) for s in (0, 3, 7, 10)))]) for b in (0, 2)]
        write(lofi / f"loops/keys/SS_82_keys_chords_{name}_{key}min.wav", loop(82, 4, chords))
    for name in ["dust", "crackle"]:
        write(lofi / f"one_shots/fx/SS_vinyl_noise_{name}.wav", [r.uniform(-1, 1) * (1 if r.random() < 0.02 else 0.08) for _ in range(RATE)])

    drums = root / "My Samples/Concrete Drums Vol. 1"
    for i in range(1, 9):
        write(drums / f"Kicks/Concrete Kick {i:02}.wav", kick())
        write(drums / f"Snares/Concrete Snare {i:02}.wav", snare())
        write(drums / f"Closed Hats/Concrete Closed Hat {i:02}.wav", closed())
    for i in range(1, 5):
        write(drums / f"Open Hats/Concrete Open Hat {i:02}.wav", opened())
        write(drums / f"Percussion/Concrete Shaker {i:02}.wav", shaker())

    house = root / "My Samples/Paper Lantern House"
    for name, key in [("Morning", "F#"), ("Terrace", "A#"), ("Violet", "D")]:
        write(house / f"Synth Loops/Paper Lantern - Pluck Loop {name} - 124bpm - {key}m.wav", loop(124, 8, [(b, tone(hz(key, 4) * 2 ** (r.choice([0, 3, 7, 12]) / 12), 0.35, 5, 0.003, 9)) for b in [x / 2 for x in range(0, 16)]]))
        write(house / f"Pads/Paper Lantern - Pad {name} - {key}m.wav", tone(hz(key, 3), 2.5, 6, 0.6, 0.4))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(Path(sys.argv[1]))
