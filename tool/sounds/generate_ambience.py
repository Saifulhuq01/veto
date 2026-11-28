"""Synthesises Veto's ambient soundscapes (assets/sounds/*.mp3).

Everything is generated from scratch, so there are no licences to track and
no downloads. Each clip is built to loop perfectly:

* noise beds are shaped in the frequency domain, which makes them exactly
  periodic over the clip length (no seam at the loop point);
* every event (raindrop, bird, cup clink, drum hit) is placed with
  wrap-around, so anything that starts near the end finishes at the start;
* slow swells use periods that divide the clip length.

Regenerate (needs numpy and ffmpeg with libmp3lame):
    python tool/sounds/generate_ambience.py
"""

import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sounds")
rng = np.random.default_rng(20261128)


# ── building blocks ─────────────────────────────────────────────────────────

def shaped_noise(n, slope=0.0, lo=None, hi=None):
    """Periodic noise with power ∝ f^-slope (0 white, 1 pink, 2 brown),
    optionally band-limited with gentle shoulders."""
    spec = rng.normal(size=n // 2 + 1) + 1j * rng.normal(size=n // 2 + 1)
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1]
    gain = f ** (-slope / 2)
    if lo:
        gain *= 1 / np.sqrt(1 + (lo / f) ** 4)
    if hi:
        gain *= 1 / np.sqrt(1 + (f / hi) ** 4)
    gain[0] = 0
    x = np.fft.irfft(spec * gain, n)
    return x / np.max(np.abs(x))


def periodic_lfo(n, cycles, phase=0.0):
    t = np.arange(n) / n
    return 0.5 + 0.5 * np.sin(2 * np.pi * cycles * t + phase)


def place(buf, event, at):
    """Add `event` into `buf` starting at sample `at`, wrapping around."""
    n = len(buf)
    idx = (np.arange(len(event)) + at) % n
    np.add.at(buf, idx, event)


def env(n, attack, decay):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)


def lowpass(x, cutoff):
    """Zero-phase, periodic low-pass (FFT domain) — keeps loops seamless."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(X, len(x))


def normalise(x, rms_db=-20.0, peak=0.89):
    rms = np.sqrt(np.mean(x ** 2)) + 1e-12
    x = x * (10 ** (rms_db / 20) / rms)
    p = np.max(np.abs(x))
    if p > peak:  # soft-clip the rare peaks instead of dropping the level
        x = np.tanh(x / peak) * peak
    return x


# ── soundscapes ─────────────────────────────────────────────────────────────

def rain(seconds=60):
    n = SR * seconds
    bed = shaped_noise(n, 1.0, lo=400, hi=9000) * (0.75 + 0.25 * periodic_lfo(n, 3))
    rumble = shaped_noise(n, 2.0, hi=300) * 0.5
    drops = np.zeros(n)
    for _ in range(seconds * 55):
        length = int(SR * rng.uniform(0.01, 0.04))
        tone = np.sin(2 * np.pi * rng.uniform(1800, 5200) * np.arange(length) / SR)
        burst = (tone * 0.4 + rng.normal(size=length)) * env(length, 0.0005, rng.uniform(0.004, 0.012))
        place(drops, burst * rng.uniform(0.05, 0.35), rng.integers(n))
    return normalise(bed * 0.8 + rumble + lowpass(drops, 7000) * 0.6)


def ocean(seconds=60):
    n = SR * seconds
    swell = (periodic_lfo(n, 6) ** 2) * 0.7 + (periodic_lfo(n, 5, 1.3) ** 3) * 0.3
    body = shaped_noise(n, 2.0, hi=900) * (0.35 + 0.65 * swell)
    foam = shaped_noise(n, 1.0, lo=1500, hi=8000) * (swell ** 3)
    return normalise(body + foam * 0.45)


def forest(seconds=60):
    n = SR * seconds
    wind = shaped_noise(n, 2.0, lo=80, hi=1200) * (0.5 + 0.5 * periodic_lfo(n, 4, 0.7))
    leaves = shaped_noise(n, 1.0, lo=2500, hi=9000) * (periodic_lfo(n, 4, 0.7) ** 2) * 0.25
    birds = np.zeros(n)
    for _ in range(seconds // 3):
        call = np.zeros(0)
        base = rng.uniform(2600, 4400)
        for _ in range(rng.integers(2, 6)):  # a short phrase of chirps
            length = int(SR * rng.uniform(0.05, 0.14))
            t = np.arange(length) / SR
            sweep = base * (1 + rng.uniform(-0.25, 0.35) * t / t[-1])
            chirp = np.sin(2 * np.pi * np.cumsum(sweep) / SR)
            chirp *= np.sin(np.pi * t / t[-1]) ** 2
            gap = np.zeros(int(SR * rng.uniform(0.03, 0.09)))
            call = np.concatenate([call, chirp, gap])
        place(birds, call * rng.uniform(0.08, 0.22), rng.integers(n))
    return normalise(wind + leaves + birds)


def cafe(seconds=60):
    n = SR * seconds
    voices = np.zeros(n)
    for v in range(7):  # overlapping murmuring voices, each with syllable rhythm
        band = shaped_noise(n, 1.0, lo=rng.uniform(200, 350), hi=rng.uniform(1800, 2800))
        syl = lowpass(np.abs(rng.normal(size=n)), rng.uniform(3.0, 5.5))
        syl = np.clip(syl / np.max(syl) * 1.6, 0, 1) ** 1.5
        talk = periodic_lfo(n, rng.integers(2, 6), rng.uniform(0, 6)) ** 2
        voices += band * syl * (0.3 + 0.7 * talk)
    room = shaped_noise(n, 2.0, hi=500) * 0.3
    clinks = np.zeros(n)
    for _ in range(seconds // 4):
        length = int(SR * 0.6)
        t = np.arange(length) / SR
        f0 = rng.uniform(2200, 3600)
        tone = sum(np.sin(2 * np.pi * f0 * r * t) / (i + 1) for i, r in enumerate([1, 2.76, 5.4]))
        place(clinks, tone * env(length, 0.0003, 0.09) * rng.uniform(0.04, 0.12), rng.integers(n))
    return normalise(lowpass(voices, 3000) * 0.9 + room + clinks)


def white_noise(seconds=60):
    # "White noise" in the app is a soft, sleep-friendly pink/brown blend —
    # pure white noise is harsh on headphones.
    n = SR * seconds
    return normalise(shaped_noise(n, 1.0, hi=10000) * 0.6 + shaped_noise(n, 2.0) * 0.5)


def lofi(bpm=80, bars=16):
    beat = 60 / bpm
    n = int(SR * beat * 4 * bars)
    out = np.zeros(n)

    def note_hz(midi):
        return 440 * 2 ** ((midi - 69) / 12)

    def epiano(freq, dur, vel):
        length = int(SR * dur)
        t = np.arange(length) / SR
        tone = (np.sin(2 * np.pi * freq * t)
                + 0.35 * np.sin(2 * np.pi * 2 * freq * t) * np.exp(-t / 0.4)
                + 0.12 * np.sin(2 * np.pi * 3.01 * freq * t) * np.exp(-t / 0.15))
        trem = 1 + 0.08 * np.sin(2 * np.pi * 4.2 * t)
        return tone * trem * env(length, 0.006, 1.3) * vel

    # Fmaj7 – Em7 – Dm7 – Cmaj7, two bars each, voiced around middle C
    chords = [[53, 57, 60, 64], [52, 55, 59, 62], [50, 53, 57, 60], [48, 52, 55, 59]]
    for bar in range(bars):
        chord = chords[(bar // 2) % 4]
        start = int(SR * bar * 4 * beat)
        for hit, (b, vel) in enumerate([(0, 0.5), (2.5, 0.32)]):
            for k, m in enumerate(chord):
                strum = int(SR * 0.012 * k)
                place(out, epiano(note_hz(m), beat * 3.2, vel * 0.25), start + int(SR * b * beat) + strum)
        bassline = chord[0] - 12
        place(out, epiano(note_hz(bassline), beat * 1.8, 0.35), start)
        place(out, epiano(note_hz(bassline + 7), beat * 1.6, 0.22), start + int(SR * 2 * beat))

    drums = np.zeros(n)
    kick_len = int(SR * 0.35)
    kt = np.arange(kick_len) / SR
    kick = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-kt / 0.03)) / SR) * env(kick_len, 0.002, 0.12)
    snare_len = int(SR * 0.25)
    snare = lowpass(rng.normal(size=snare_len), 3500)[:snare_len] * env(snare_len, 0.001, 0.07)
    hat_len = int(SR * 0.05)
    hat = rng.normal(size=hat_len) * env(hat_len, 0.0005, 0.012)
    for b in range(bars * 4):
        at = int(SR * b * beat)
        swing = int(SR * beat * 0.08)
        if b % 4 in (0, 2):
            place(drums, kick * 0.9, at)
        if b % 4 in (1, 3):
            place(drums, snare * 0.35, at)
        place(drums, hat * 0.12, at)
        place(drums, hat * 0.07, at + int(SR * beat / 2) + swing)
    if bars % 4 == 0:
        place(drums, kick * 0.6, int(SR * (bars * 4 - 0.5) * beat))

    crackle = np.zeros(n)
    for _ in range(int(n / SR * 6)):
        place(crackle, rng.normal(size=40) * env(40, 0.0001, 0.0008) * rng.uniform(0.05, 0.3), rng.integers(n))
    hiss = shaped_noise(n, 1.0, lo=2000, hi=8000) * 0.015

    mix = lowpass(out, 3200) + lowpass(drums, 6000) + crackle + hiss
    return normalise(mix, rms_db=-19)


# ── output ─────────────────────────────────────────────────────────────────

def write_mp3(name, x, kbps):
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
        dest = os.path.join(OUT, name + ".mp3")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-codec:a", "libmp3lame",
                        "-b:a", f"{kbps}k", "-ac", "1", dest], check=True)
    print(f"{name}.mp3  {len(x) / SR:.0f}s  {os.path.getsize(dest) // 1024} KB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write_mp3("rain", rain(), 64)
    write_mp3("forest", forest(), 64)
    write_mp3("ocean", ocean(), 64)
    write_mp3("cafe", cafe(), 64)
    write_mp3("whitenoise", white_noise(), 56)
    write_mp3("lofi", lofi(), 96)
