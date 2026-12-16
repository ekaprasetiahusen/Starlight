r"""
generate_sdd_v3_audio.py — Generates 15 clean 16-bit PCM mono -6 dB .wav SFX & 3 pleasant loopable ambient BGM .wav files
for Starlight Tales (zero external dependencies — pure Python stdlib math/struct/wave/random).
"""
import math
import os
import random
import struct
import wave

ST_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
SFX_DIR = os.path.join(ST_DIR, "assets", "audio", "sfx")
BGM_DIR = os.path.join(ST_DIR, "assets", "audio", "bgm")
os.makedirs(SFX_DIR, exist_ok=True)
os.makedirs(BGM_DIR, exist_ok=True)

SR = 44100


def write_wav(path, samples, peak_db=-6.0):
    peak = max((abs(s) for s in samples), default=1.0)
    target = 10.0 ** (peak_db / 20.0)
    gain = (target / peak) if peak > 1e-6 else 1.0
    data = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * gain))
        data += struct.pack("<h", int(v * 32767.0))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(data))


def synth_sweep(dur, f0, f1, noise_amt=0.0, decay=4.0):
    n = int(SR * dur)
    out = []
    phase = 0.0
    rng = random.Random(42)
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        freq = f0 * ((f1 / max(1.0, f0)) ** u)
        phase += 2.0 * math.pi * freq / SR
        env = math.exp(-decay * u) * min(1.0, u * 40.0)
        val = math.sin(phase) * (1.0 - noise_amt) + rng.uniform(-1.0, 1.0) * noise_amt
        out.append(val * env)
    return out


def synth_arpeggio(notes, note_dur=0.09, wave_type="sine"):
    out = []
    for idx, freq in enumerate(notes):
        n = int(SR * note_dur)
        for i in range(n):
            u = i / max(1, n - 1)
            t = i / SR
            env = math.exp(-3.2 * u) * min(1.0, u * 35.0)
            s = math.sin(2.0 * math.pi * freq * t)
            if wave_type == "bell":
                s = 0.65 * s + 0.25 * math.sin(4.0 * math.pi * freq * t) + 0.10 * math.sin(6.0 * math.pi * freq * t)
            elif wave_type == "tri":
                s = (2.0 / math.pi) * math.asin(s)
            out.append(s * env)
    return out


def synth_bgm_loop(chord_prog, dur_per_chord=2.0, bpm_arp=4.0):
    out = []
    total_n = int(SR * len(chord_prog) * dur_per_chord)
    for c_idx, freqs in enumerate(chord_prog):
        n = int(SR * dur_per_chord)
        for i in range(n):
            t = i / SR
            u = i / max(1, n - 1)
            pad = sum(math.sin(2.0 * math.pi * f * t) for f in freqs) / len(freqs)
            arp_idx = int(t * bpm_arp) % len(freqs)
            arp_f = freqs[arp_idx] * 2.0
            arp_t = (t * bpm_arp) % 1.0
            arp = math.sin(2.0 * math.pi * arp_f * t) * math.exp(-4.5 * arp_t) * 0.45
            fade = min(1.0, u * 12.0, (1.0 - u) * 12.0)
            out.append((pad * 0.55 + arp) * (0.75 + 0.25 * fade))
    return out


if __name__ == "__main__":
    # 15 Core SFX (-6 dB mono 16-bit PCM)
    sfx_defs = {
        "slash.wav":          synth_sweep(0.22, 920.0, 220.0, 0.45, 5.0),
        "arrow.wav":          synth_sweep(0.18, 1600.0, 680.0, 0.35, 6.0),
        "magic.wav":          synth_arpeggio([587.3, 880.0, 1174.7, 1568.0], 0.06, "bell"),
        "hit.wav":            synth_sweep(0.14, 240.0, 65.0, 0.55, 7.0),
        "crit.wav":           synth_arpeggio([440.0, 880.0, 1318.5], 0.07, "bell"),
        "coin.wav":           synth_arpeggio([987.8, 1318.5], 0.08, "bell"),
        "loot_legendary.wav": synth_arpeggio([523.3, 659.3, 784.0, 1046.5, 1318.5, 1568.0], 0.09, "bell"),
        "enhance_ok.wav":     synth_arpeggio([523.3, 659.3, 784.0, 1046.5, 1568.0], 0.10, "bell"),
        "enhance_fail.wav":   synth_arpeggio([311.1, 261.6, 207.7], 0.14, "tri"),
        "anvil.wav":          synth_sweep(0.32, 1850.0, 1620.0, 0.18, 5.5),
        "levelup.wav":        synth_arpeggio([523.3, 659.3, 784.0, 1046.5], 0.11, "bell"),
        "potion.wav":         synth_sweep(0.28, 380.0, 960.0, 0.08, 3.0),
        "evolve.wav":         synth_arpeggio([440.0, 554.4, 659.3, 880.0, 1108.7, 1318.5], 0.11, "bell"),
        "mount.wav":          synth_sweep(0.26, 280.0, 620.0, 0.15, 3.5),
        "ui_click.wav":       synth_sweep(0.06, 1100.0, 820.0, 0.05, 8.0),
    }
    for fn, smp in sfx_defs.items():
        write_wav(os.path.join(SFX_DIR, fn), smp, peak_db=-6.0)

    # 3 Pleasant Loopable Ambient BGM Tracks (-14 dB)
    bgm_defs = {
        "town.wav":         synth_bgm_loop([[261.6, 329.6, 392.0], [220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 246.9, 293.7]], 2.0, 4.0),
        "forest_start.wav": synth_bgm_loop([[293.7, 370.0, 440.0], [246.9, 293.7, 370.0], [196.0, 246.9, 293.7], [220.0, 277.2, 329.6]], 2.0, 3.0),
        "ruins_boss.wav":   synth_bgm_loop([[146.8, 174.6, 220.0], [130.8, 164.8, 196.0], [116.5, 146.8, 174.6], [110.0, 138.6, 164.8]], 1.6, 6.0),
    }
    for fn, smp in bgm_defs.items():
        write_wav(os.path.join(BGM_DIR, fn), smp, peak_db=-14.0)

    print(f"GENERATED AUDIO: {len(sfx_defs)} SFX + {len(bgm_defs)} BGM WAVs!")
