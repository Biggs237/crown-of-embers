#!/usr/bin/env python3
"""Original chiptune score and sound effects for Crown of Embers.

Everything here is composed and synthesized in this file (two pulse channels,
a triangle bass, and a noise channel), so there is no third-party audio.
Writes OGG files to assets/audio/. Requires numpy and ffmpeg.
Run from the project folder: python3 tools/gen_music.py
"""
import subprocess
import wave
from pathlib import Path
import numpy as np

SR = 22050
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio"
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}

def freq(name):
    n, o = name[:-1], int(name[-1])
    midi = 12 * (o + 1) + NOTE[n]
    return 440.0 * 2 ** ((midi - 69) / 12)

def parse(seq):
    out = []
    for tok in seq.split():
        n, d = tok.split(".")
        out.append((None if n == "r" else n, float(d)))
    return out

CHORDS = {
    "C": ["C", "E", "G"], "G": ["G", "B", "D"], "F": ["F", "A", "C"], "Dm": ["D", "F", "A"],
    "Am": ["A", "C", "E"], "Em": ["E", "G", "B"], "D": ["D", "F#", "A"], "E": ["E", "G#", "B"],
    "B": ["B", "D#", "F#"], "Bb": ["Bb", "D", "F"], "A": ["A", "C#", "E"], "Gm": ["G", "Bb", "D"],
}

def pulse(f, n, duty):
    t = np.arange(n) / SR
    ph = (t * f) % 1.0
    return np.where(ph < duty, 1.0, -1.0)

def tri(f, n):
    t = np.arange(n) / SR
    ph = (t * f) % 1.0
    w = 4 * np.abs(ph - 0.5) - 1
    return np.round(w * 7) / 7  # 4-bit-ish steps like the NES triangle

_noise_cache = {}
def noise(n, short=False):
    key = (n, short)
    if key not in _noise_cache:
        reg = 1; out = np.empty(n)
        tap = 6 if short else 1
        step = 0
        val = 1.0
        rate = 8
        for i in range(n):
            if i % rate == 0:
                bit = (reg ^ (reg >> tap)) & 1
                reg = (reg >> 1) | (bit << 14)
                val = 1.0 if reg & 1 else -1.0
            out[i] = val
        _noise_cache[key] = out
    return _noise_cache[key]

def env(n, attack=0.004, decay=0.0, sustain=1.0, release=0.03):
    e = np.ones(n) * sustain
    a = max(1, int(attack * SR)); r = max(1, int(release * SR))
    e[:a] = np.linspace(0, 1, a)[:n] if a <= n else np.linspace(0, 1, n)
    if decay > 0:
        dn = min(n, int(decay * SR))
        if dn > a:
            e[a:dn] = np.linspace(1, sustain, dn - a)
    if r < n:
        e[-r:] *= np.linspace(1, 0, r)
    return e

def render_voice(notes, eighth, kind, duty=0.5, vol=0.25, octave_shift=0, staccato=1.0, decay=0.08, sustain=0.6):
    total = int(sum(d for _, d in notes) * eighth * SR)
    buf = np.zeros(total)
    pos = 0
    for n, d in notes:
        length = int(d * eighth * SR)
        if n:
            nm = n[:-1] + str(int(n[-1]) + octave_shift)
            f = freq(nm)
            play = max(1, int(length * staccato))
            if kind == "pulse":
                w = pulse(f, play, duty)
            else:
                w = tri(f, play)
            buf[pos:pos + play] += w * env(play, decay=decay, sustain=sustain) * vol
        pos += length
    return buf

def drums(bars, beats_per_bar, eighth, pattern, vol=0.12):
    """pattern: string per bar in eighths, k=kick, s=snare, h=hat, .=rest"""
    n_e = beats_per_bar
    total = int(bars * n_e * eighth * SR)
    buf = np.zeros(total)
    for b in range(bars):
        for i, ch in enumerate(pattern):
            start = int((b * n_e + i) * eighth * SR)
            if ch == "k":
                ln = int(0.09 * SR); t = np.arange(ln) / SR
                f = 120 * np.exp(-t * 30) + 45
                w = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
                buf[start:start + ln] += w[: total - start] * np.linspace(1, 0, ln)[: total - start] * vol * 1.2
            elif ch == "s":
                ln = int(0.11 * SR)
                w = noise(ln)
                buf[start:start + ln] += w[: total - start] * np.linspace(1, 0, ln)[: total - start] ** 2 * vol
            elif ch == "h":
                ln = int(0.03 * SR)
                w = noise(ln, True)
                buf[start:start + ln] += w[: total - start] * np.linspace(1, 0, ln)[: total - start] * vol * 0.5
    return buf

def accompaniment(chords, bar_eighths, style):
    bass, harm = [], []
    for c in chords:
        root, third, fifth = CHORDS[c]
        if style == "waltz":
            bass += [(root + "3", 2), (fifth + "3", 2), (fifth + "3", 2)]
            harm += [(None, 2), (third + "4", 2), (third + "4", 2)]
        elif style == "march":
            bass += [(root + "3", 1), (root + "3", 1), (fifth + "3", 1), (root + "3", 1)] * 2
            harm += [(None, 1), (third + "4", 1), (None, 1), (fifth + "4", 1)] * 2
        elif style == "drive":
            bass += [(root + "2", 1), (root + "3", 1)] * 4
            harm += [(third + "4", 2), (fifth + "4", 2), (third + "4", 2), (fifth + "4", 2)]
        elif style == "sparse":
            bass += [(root + "2", 8)]
            harm += [(root + "4", 2), (third + "4", 2), (fifth + "4", 2), (third + "4", 2)]
        elif style == "hymn":
            bass += [(root + "3", 4), (fifth + "3", 4)]
            harm += [(third + "4", 4), (fifth + "4", 4)]
    return bass, harm

TRACKS = {
    "town": dict(tempo=108, bar=6, style="waltz", drums=None, duty=0.25, chords="C G F C Dm C Dm G C G F C Dm G G C", mel="""
        E5.2 G5.2 C6.2 B5.3 A5.1 G5.2 F5.2 A5.2 F5.2 E5.6
        D5.2 F5.2 A5.2 G5.3 F5.1 E5.2 D5.2 E5.2 F5.2 G5.6
        E5.2 G5.2 C6.2 D6.3 C6.1 B5.2 A5.2 C6.2 A5.2 G5.4 E5.2
        F5.2 E5.2 D5.2 G5.3 F5.1 D5.2 C5.2 D5.2 B4.2 C5.6"""),
    "overworld": dict(tempo=128, bar=8, style="march", drums="k.h.s.h.", duty=0.5, chords="G D C G Am D G Em C Em Am D Em Am D G", mel="""
        G4.2 B4.2 D5.3 G5.1 F#5.2 E5.2 D5.4
        C5.2 E5.2 G5.3 E5.1 D5.6 B4.2
        A4.2 C5.2 E5.3 D5.1 C5.2 B4.2 A4.4
        B4.2 D5.2 G5.2 A5.2 B5.6 r.2
        C6.3 B5.1 A5.2 G5.2 B5.3 A5.1 G5.2 E5.2
        A5.3 G5.1 F#5.2 E5.2 D5.6 r.2
        G5.2 F#5.2 E5.2 D5.2 C5.2 E5.2 A5.4
        G5.2 D5.2 B4.2 A4.2 G4.8"""),
    "battle": dict(tempo=152, bar=8, style="drive", drums="k.s.k.s.", duty=0.25, chords="Am Em F E Am G Dm E", mel="""
        A5.1 A5.1 r.1 A5.1 G5.1 A5.1 C6.2 B5.1 A5.1 G5.1 E5.1 r.2 E5.2
        F5.1 F5.1 r.1 F5.1 E5.1 F5.1 A5.2 G#5.2 E5.2 B5.4
        A5.1 A5.1 r.1 A5.1 G5.1 A5.1 C6.2 D6.1 C6.1 B5.1 A5.1 r.2 G5.2
        F5.2 A5.2 D6.2 C6.1 B5.1 B5.2 G#5.2 A5.4"""),
    "boss": dict(tempo=168, bar=8, style="drive", drums="kkshkksh", duty=0.125, chords="Dm Dm Bb A Bb Dm Gm A", mel="""
        D5.1 r.1 D5.1 F5.1 E5.1 D5.1 C#5.2 D5.1 r.1 D5.1 A5.1 G#5.1 A5.1 r.2
        Bb5.2 A5.1 G5.1 F5.2 E5.2 F5.2 E5.1 D5.1 C#5.4
        D6.1 r.1 D6.1 C6.1 Bb5.1 A5.1 G5.2 A5.1 r.1 A5.1 G5.1 F5.1 E5.1 D5.2
        Bb5.2 G5.2 E5.2 C#5.2 D5.4 A4.4"""),
    "dungeon": dict(tempo=84, bar=8, style="sparse", drums="k.......", duty=0.5, chords="Em Em C B Em Em B Em", mel="""
        E5.4 G5.2 F#5.2 E5.6 B4.2 C5.4 D5.2 E5.2 B4.8
        E5.4 G5.2 A5.2 B5.4 A5.2 G5.2 F#5.4 D#5.2 F#5.2 E5.8"""),
    "ending": dict(tempo=92, bar=8, style="hymn", drums=None, duty=0.25, chords="F C Gm F F Dm C F", mel="""
        C5.2 F5.2 A5.2 G5.1 F5.1 G5.4 C5.4 D5.2 G5.2 Bb5.2 A5.1 G5.1 A5.6 r.2
        F5.2 A5.2 C6.3 Bb5.1 A5.2 G5.2 F5.2 D5.2 C5.2 F5.2 G5.2 E5.2 F5.8"""),
}

JINGLES = {
    "victory": (150, "C5.1 E5.1 G5.1 C6.3 G5.1 C6.4", "C3.4 G3.2 C3.4"),
    "levelup": (150, "G5.1 A5.1 B5.1 D6.2 B5.1 D6.1 G6.4", "G3.3 D3.2 G3.4"),
    "inn": (70, "C5.2 E5.2 G5.2 E5.2 C5.6", "C3.8 C3.6"),
    "item": (160, "E5.1 G5.1 B5.1 E6.4", "E3.7"),
    "save": (90, "G4.1 B4.1 D5.1 G5.5", "G3.8"),
    "death": (80, "A4.2 G#4.2 G4.2 F#4.6", "D3.6 C#3.6"),
}

def mix_to(buf, name, normal=0.8):
    peak = np.max(np.abs(buf)) or 1.0
    buf = buf / peak * normal
    pcm = (buf * 32767).astype(np.int16)
    wav = OUT / f"_{name}.wav"
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    return wav

def to_ogg(wav, dest):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", str(dest)], check=True)
    wav.unlink()

def build_track(name, t):
    eighth = 60.0 / t["tempo"] / 2
    mel = parse(" ".join(t["mel"].split()))
    chords = t["chords"].split()
    total_e = sum(d for _, d in mel)
    assert abs(total_e - len(chords) * t["bar"]) < 1e-6, (name, total_e, len(chords) * t["bar"])
    bass, harm = accompaniment(chords, t["bar"], t["style"])
    a = render_voice(mel, eighth, "pulse", duty=t["duty"], vol=0.30, staccato=0.92)
    b = render_voice(bass, eighth, "tri", vol=0.38, staccato=0.9, decay=0.0, sustain=1.0)
    h = render_voice(harm, eighth, "pulse", duty=0.125, vol=0.12, staccato=0.6)
    n = max(len(a), len(b), len(h))
    buf = np.zeros(n)
    for v in (a, b, h):
        buf[: len(v)] += v
    if t["drums"]:
        d = drums(len(chords), t["bar"], eighth, t["drums"])
        buf[: len(d)] += d[:n]
    # play the loop twice so each file is a comfortable length; Godot loops it seamlessly
    buf = np.concatenate([buf, buf])
    to_ogg(mix_to(buf, name), OUT / f"music/{name}.ogg")
    return len(buf) / SR

def build_jingle(name, j):
    tempo, mel, bass = j
    eighth = 60.0 / tempo / 2
    a = render_voice(parse(mel), eighth, "pulse", duty=0.25, vol=0.32, staccato=0.95)
    b = render_voice(parse(bass), eighth, "tri", vol=0.35, decay=0.0, sustain=1.0)
    n = max(len(a), len(b)) + int(0.25 * SR)
    buf = np.zeros(n); buf[: len(a)] += a; buf[: len(b)] += b
    to_ogg(mix_to(buf, name), OUT / f"music/jingle_{name}.ogg")

def sweep(f0, f1, dur, duty=0.5, vol=0.5, kind="pulse"):
    n = int(dur * SR)
    f = np.linspace(f0, f1, n)
    ph = np.cumsum(f) / SR % 1.0
    if kind == "pulse":
        w = np.where(ph < duty, 1.0, -1.0)
    else:
        w = 4 * np.abs(ph - 0.5) - 1
    return w * np.linspace(1, 0, n) * vol

def noise_burst(dur, vol=0.5, short=False, curve=2.0):
    n = int(dur * SR)
    return noise(n, short) * np.linspace(1, 0, n) ** curve * vol

def seq(*parts):
    return np.concatenate(parts)

SFX = {
    "cursor": lambda: sweep(1400, 1400, 0.03, 0.5, 0.35),
    "confirm": lambda: seq(sweep(900, 900, 0.04), sweep(1350, 1350, 0.06)),
    "cancel": lambda: sweep(700, 400, 0.08),
    "bump": lambda: sweep(120, 80, 0.07, 0.5, 0.6),
    "door": lambda: seq(noise_burst(0.05, 0.4), sweep(300, 200, 0.12, 0.25)),
    "stairs": lambda: seq(*[sweep(f, f, 0.05, 0.25, 0.4) for f in (800, 650, 520, 400, 300)]),
    "hit": lambda: seq(noise_burst(0.12, 0.7, curve=1.5)),
    "crit": lambda: seq(sweep(1800, 600, 0.06, 0.125), noise_burst(0.18, 0.8, curve=1.2)),
    "hurt": lambda: seq(sweep(220, 90, 0.16, 0.5, 0.7), noise_burst(0.05, 0.3)),
    "miss": lambda: noise_burst(0.12, 0.25, short=True, curve=0.8),
    "spell": lambda: seq(*[sweep(f, f, 0.035, 0.25, 0.4) for f in (500, 700, 900, 1100, 1300, 1500)]),
    "heal": lambda: seq(*[sweep(f, f, 0.05, 0.5, 0.35, "tri") for f in (660, 880, 990, 1320, 1760)]),
    "fire": lambda: seq(sweep(1200, 200, 0.15, 0.125, 0.4), noise_burst(0.3, 0.6, curve=1.0)),
    "run": lambda: seq(*[sweep(f, f, 0.03, 0.5, 0.3) for f in (300, 500, 700, 900)]),
    "poison": lambda: seq(sweep(400, 300, 0.08, 0.5, 0.4), sweep(400, 300, 0.08, 0.5, 0.4)),
    "encounter": lambda: seq(*[sweep(f, f, 0.04, 0.5, 0.35) for f in (900, 1200, 900, 1200, 900, 1200)]),
    "shell": lambda: seq(sweep(200, 600, 0.25, 0.25, 0.4), noise_burst(0.1, 0.4)),
    "quake": lambda: seq(noise_burst(0.5, 0.9, curve=0.7), sweep(80, 40, 0.3, 0.5, 0.6)),
    "shatter": lambda: seq(noise_burst(0.06, 0.8, True), noise_burst(0.2, 0.6, True, 0.8)),
    "coin": lambda: seq(sweep(1320, 1320, 0.05), sweep(1760, 1760, 0.12)),
    "text": lambda: sweep(1000, 1000, 0.012, 0.5, 0.15),
}

def build_sfx(name, fn):
    buf = fn()
    to_ogg(mix_to(buf, "sfx_" + name, 0.7), OUT / f"sfx/{name}.ogg")

if __name__ == "__main__":
    (OUT / "music").mkdir(parents=True, exist_ok=True); (OUT / "sfx").mkdir(parents=True, exist_ok=True)
    for n, t in TRACKS.items():
        print(n, round(build_track(n, t), 1), "s")
    for n, j in JINGLES.items():
        build_jingle(n, j)
    for n, f in SFX.items():
        build_sfx(n, f)
    print("ok")
