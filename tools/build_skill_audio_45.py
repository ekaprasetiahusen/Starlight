r"""
build_skill_audio_45.py — Builds 45 unique, punchy, studio-normalized (-6 dB, 16-bit PCM mono 44.1kHz)
CC0-layered skill SFX files in assets/audio/sfx/skills/<skill_id>.wav — one distinct sound per skill
across all 21 Jobs (Fighter/Rogue/Mage lines + 6 Tier-4 Ultimates)!
"""
import math
import os
import struct
import wave
import numpy as np

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
RAW_SFX = os.path.join(IDE_DIR, "audio_raw", "sfx")
PROJ_SFX = os.path.join(IDE_DIR, "Starlight Tales", "assets", "audio", "sfx")
OUT_DIR = os.path.join(PROJ_SFX, "skills")
os.makedirs(OUT_DIR, exist_ok=True)

SR = 44100


def find_wav(name_part):
    for root, _, files in os.walk(RAW_SFX):
        for f in files:
            if f.lower() == name_part.lower():
                return os.path.join(root, f)
    p = os.path.join(PROJ_SFX, name_part)
    if os.path.exists(p):
        return p
    return None


_CACHE = {}


def load_wav(name):
    if name in _CACHE:
        return _CACHE[name].copy()
    path = find_wav(name)
    if not path:
        return np.zeros(int(SR * 0.25), dtype=np.float32)
    try:
        with wave.open(path, "rb") as wf:
            ch = wf.getnchannels()
            sw = wf.getsampwidth()
            fr = wf.getframerate()
            raw = wf.readframes(wf.getnframes())
        if sw == 2:
            arr = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
        elif sw == 1:
            arr = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
        elif sw == 3:
            b = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3)
            vals = (b[:, 0].astype(np.int32) | (b[:, 1].astype(np.int32) << 8) | (b[:, 2].astype(np.int32) << 16))
            vals = np.where(vals >= 0x800000, vals - 0x1000000, vals)
            arr = vals.astype(np.float32) / 8388608.0
        else:
            arr = np.frombuffer(raw, dtype=np.int32).astype(np.float32) / 2147483648.0
        if ch > 1:
            arr = arr.reshape(-1, ch).mean(axis=1)
        if fr != SR and len(arr) > 4:
            new_len = max(4, int(len(arr) * SR / fr))
            arr = np.interp(np.linspace(0, len(arr) - 1, new_len), np.arange(len(arr)), arr).astype(np.float32)
        pk = float(np.max(np.abs(arr))) if len(arr) else 0.0
        if pk > 1e-4:
            arr = arr / pk
        _CACHE[name] = arr
        return arr.copy()
    except Exception:
        return np.zeros(int(SR * 0.25), dtype=np.float32)


def pitch_shift(sig, ratio):
    if len(sig) < 4 or abs(ratio - 1.0) < 1e-3:
        return sig.copy()
    new_len = max(4, int(len(sig) / ratio))
    return np.interp(np.linspace(0, len(sig) - 1, new_len), np.arange(len(sig)), sig).astype(np.float32)


def trim_fade(sig, max_sec=1.2, fade_out=0.08):
    n = min(len(sig), int(SR * max_sec))
    out = sig[:n].copy()
    fo = min(int(SR * fade_out), len(out))
    if fo > 2:
        out[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    fi = min(int(SR * 0.008), len(out))
    if fi > 2:
        out[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    return out


def mix_at(buf, sig, offset_s=0.0, gain=1.0):
    i0 = max(0, int(offset_s * SR))
    i1 = min(len(buf), i0 + len(sig))
    if i1 > i0:
        buf[i0:i1] += sig[: i1 - i0] * gain


def synth_sweep(dur, f0, f1, env_pow=1.8, wave_type="sine", seed=0):
    t = np.linspace(0.0, dur, int(SR * dur), dtype=np.float32)
    phase = 2.0 * np.pi * (f0 * t + 0.5 * (f1 - f0) * (t ** 2) / max(dur, 1e-4))
    if wave_type == "sine":
        s = np.sin(phase)
    elif wave_type == "tri":
        s = 2.0 * np.abs(2.0 * ((phase / (2.0 * np.pi)) % 1.0) - 1.0) - 1.0
    elif wave_type == "saw":
        s = 2.0 * ((phase / (2.0 * np.pi)) % 1.0) - 1.0
    else:
        rng = np.random.default_rng(seed)
        s = rng.uniform(-1.0, 1.0, len(t)).astype(np.float32)
        # simple moving average coloration
        k = max(2, int(SR / max(200.0, (f0 + f1) * 0.5)))
        k = min(k, 40)
        s = np.convolve(s, np.ones(k, dtype=np.float32) / k, mode="same")
    env = np.sin(np.minimum(1.0, t / max(0.02, dur * 0.12)) * np.pi * 0.5) * np.power(np.maximum(0.0, 1.0 - t / dur), env_pow)
    return (s * env).astype(np.float32)


def synth_chord(dur, freqs, shimmer_hz=6.0, env_pow=1.4):
    t = np.linspace(0.0, dur, int(SR * dur), dtype=np.float32)
    out = np.zeros_like(t)
    for i, f in enumerate(freqs):
        out += np.sin(2.0 * np.pi * f * t + i * 0.6) * (0.7 / (1.0 + 0.25 * i))
        out += np.sin(2.0 * np.pi * f * 2.0 * t) * 0.18
    mod = 0.85 + 0.15 * np.sin(2.0 * np.pi * shimmer_hz * t)
    env = np.minimum(1.0, t / 0.03) * np.power(np.maximum(0.0, 1.0 - t / dur), env_pow)
    return (out * mod * env).astype(np.float32)


def synth_lightning(dur, seed=1):
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, dtype=np.float32)
    nz = rng.uniform(-1.0, 1.0, n).astype(np.float32)
    # High-pass crisp crackle + sharp bursts
    hp = nz - np.convolve(nz, np.ones(8, dtype=np.float32) / 8.0, mode="same")
    bursts = (np.sin(2.0 * np.pi * 24.0 * t + rng.uniform(0, 6)) > 0.2).astype(np.float32) * 0.65 + 0.35
    zap = np.sin(2.0 * np.pi * (1400.0 * np.exp(-t * 6.0) + 180.0) * t) * 0.35
    env = np.power(np.maximum(0.0, 1.0 - t / dur), 1.4)
    return ((hp * bursts + zap) * env).astype(np.float32)


def synth_shimmer_ice(dur, base_f=1450.0, seed=2):
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    out = np.zeros(n, dtype=np.float32)
    for i in range(9):
        off = float(rng.uniform(0.0, dur * 0.55))
        f = base_f * float(rng.uniform(0.85, 2.2))
        d = min(dur - off, float(rng.uniform(0.14, 0.32)))
        if d > 0.05:
            mix_at(out, synth_sweep(d, f, f * 1.06, env_pow=2.0, wave_type="sine"), off, 0.28)
    return out


def save_wav(path, buf):
    # Soft tanh warmth + strict -6 dB normalization (peak = 0.50)
    buf = np.tanh(buf * 1.15)
    pk = float(np.max(np.abs(buf)))
    if pk > 1e-5:
        buf = buf * (0.50 / pk)
    # Clean fade ends
    fi = min(160, len(buf))
    fo = min(900, len(buf))
    buf[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    buf[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    pcm = np.clip(buf * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def build_all_45():
    # Preload authentic CC0 raw samples
    sw1 = trim_fade(load_wav("swing.wav"), 0.5)
    sw2 = trim_fade(load_wav("swing2.wav"), 0.5)
    sw3 = trim_fade(load_wav("swing3.wav"), 0.5)
    swd = trim_fade(load_wav("sword sound.wav"), 0.65)
    mel = trim_fade(load_wav("melee sound.wav"), 0.65)
    uns1 = trim_fade(load_wav("sword-unsheathe.wav"), 0.55)
    uns2 = trim_fade(load_wav("sword-unsheathe3.wav"), 0.55)
    met = trim_fade(load_wav("metal-ringing.wav"), 0.75)
    arm = trim_fade(load_wav("armor-light.wav"), 0.55)
    chn = trim_fade(load_wav("chainmail1.wav"), 0.55)
    fir = trim_fade(load_wav("Fire impact 1.wav"), 0.95)
    ice = trim_fade(load_wav("Ice attack 2.wav"), 0.95)
    hea = trim_fade(load_wav("Healing Full.wav"), 1.05)
    wnd = trim_fade(load_wav("Wind effects 5.wav"), 0.90)
    mg1 = trim_fade(load_wav("magic1.wav"), 0.85)
    spl = trim_fade(load_wav("spell.wav"), 0.95)
    bub = trim_fade(load_wav("bubble2.wav"), 0.65)
    bub3 = trim_fade(load_wav("bubble3.wav"), 0.65)
    arw = trim_fade(load_wav("arrow.wav"), 0.45)
    slh = trim_fade(load_wav("slash.wav"), 0.55)
    dsh = trim_fade(load_wav("dash.wav"), 0.45)
    crt = trim_fade(load_wav("crit.wav"), 0.55)
    evl = trim_fade(load_wav("evolve.wav"), 1.10)
    msc = trim_fade(load_wav("Misc 02.wav"), 0.85)

    def mk(dur):
        return np.zeros(int(SR * dur), dtype=np.float32)

    builders = {}

    # === FIGHTER LINE (15) ===
    def b_f_slash():
        b = mk(0.55); mix_at(b, pitch_shift(swd, 1.12), 0.0, 0.9); mix_at(b, pitch_shift(sw1, 1.25), 0.04, 0.6); mix_at(b, synth_sweep(0.22, 620, 180, 1.8), 0.02, 0.25); return b
    def b_f_guard():
        b = mk(0.75); mix_at(b, pitch_shift(met, 0.85), 0.0, 0.85); mix_at(b, chn, 0.03, 0.6); mix_at(b, synth_chord(0.55, [220, 330, 440], 4.0), 0.05, 0.4); return b
    def b_f_charge():
        b = mk(0.68); mix_at(b, pitch_shift(dsh, 0.92), 0.0, 0.85); mix_at(b, pitch_shift(mel, 0.95), 0.14, 0.85); mix_at(b, synth_sweep(0.35, 160, 55, 1.6), 0.12, 0.45); return b
    def b_k_bash():
        b = mk(0.70); mix_at(b, pitch_shift(met, 0.72), 0.0, 0.95); mix_at(b, pitch_shift(arm, 0.85), 0.02, 0.75); mix_at(b, synth_sweep(0.30, 190, 45, 2.0), 0.0, 0.65); return b
    def b_k_taunt():
        b = mk(0.92); mix_at(b, pitch_shift(met, 0.65), 0.0, 0.75); mix_at(b, synth_sweep(0.65, 210, 95, 1.2, "saw"), 0.04, 0.42); mix_at(b, synth_chord(0.75, [196, 293.6, 392], 9.0), 0.08, 0.45); return b
    def b_p_holy():
        b = mk(0.95); mix_at(b, pitch_shift(hea, 1.08), 0.0, 0.75); mix_at(b, pitch_shift(met, 1.22), 0.05, 0.65); mix_at(b, synth_chord(0.85, [523.25, 659.25, 783.99, 1046.5], 7.0), 0.06, 0.55); return b
    def b_p_lance():
        b = mk(0.82); mix_at(b, pitch_shift(uns2, 1.18), 0.0, 0.75); mix_at(b, pitch_shift(spl, 1.28), 0.06, 0.80); mix_at(b, synth_sweep(0.45, 1100, 380, 1.5), 0.04, 0.42); return b
    def b_cr_consecrate():
        b = mk(1.10); mix_at(b, pitch_shift(hea, 0.95), 0.0, 0.75); mix_at(b, pitch_shift(fir, 1.15), 0.08, 0.55); mix_at(b, synth_chord(0.95, [392, 493.88, 587.33, 783.99], 6.0), 0.05, 0.55); return b
    def b_cr_judgment():
        b = mk(1.35); mix_at(b, pitch_shift(met, 0.95), 0.0, 0.7); mix_at(b, pitch_shift(evl, 1.05), 0.05, 0.85); mix_at(b, pitch_shift(fir, 0.75), 0.22, 0.85); mix_at(b, synth_chord(1.15, [261.63, 392.0, 523.25, 659.25, 1046.5], 8.0), 0.10, 0.60); mix_at(b, synth_sweep(0.65, 150, 38, 1.6), 0.22, 0.65); return b
    def b_w_spin():
        b = mk(0.92); mix_at(b, pitch_shift(sw1, 1.0), 0.0, 0.8); mix_at(b, pitch_shift(sw2, 1.15), 0.16, 0.8); mix_at(b, pitch_shift(sw3, 1.28), 0.32, 0.8); mix_at(b, pitch_shift(wnd, 1.2), 0.05, 0.55); return b
    def b_w_warcry():
        b = mk(0.95); mix_at(b, pitch_shift(fir, 0.82), 0.02, 0.70); mix_at(b, synth_sweep(0.65, 175, 290, 1.1, "saw"), 0.05, 0.45); mix_at(b, synth_sweep(0.55, 130, 55, 1.5), 0.0, 0.55); return b
    def b_g_cleave():
        b = mk(0.85); mix_at(b, pitch_shift(sw3, 0.72), 0.0, 0.85); mix_at(b, pitch_shift(mel, 0.70), 0.10, 0.95); mix_at(b, synth_sweep(0.45, 220, 42, 1.8), 0.08, 0.65); return b
    def b_g_rend():
        b = mk(0.80); mix_at(b, pitch_shift(slh, 1.25), 0.0, 0.8); mix_at(b, pitch_shift(swd, 0.88), 0.11, 0.85); mix_at(b, pitch_shift(crt, 0.92), 0.20, 0.7); return b
    def b_ds_quake():
        b = mk(1.05); mix_at(b, pitch_shift(fir, 0.68), 0.0, 0.9); mix_at(b, synth_sweep(0.75, 140, 32, 1.5), 0.0, 0.8); mix_at(b, synth_lightning(0.55, 14), 0.08, 0.45); return b
    def b_ds_cataclysm():
        b = mk(1.40); mix_at(b, pitch_shift(sw3, 0.65), 0.0, 0.7); mix_at(b, pitch_shift(fir, 0.62), 0.12, 0.9); mix_at(b, pitch_shift(fir, 0.74), 0.36, 0.75); mix_at(b, pitch_shift(fir, 0.88), 0.60, 0.65); mix_at(b, synth_sweep(0.90, 165, 30, 1.4), 0.12, 0.8); mix_at(b, synth_chord(0.95, [146.8, 220, 293.6, 587.3], 10.0), 0.18, 0.38); return b

    # === ROGUE LINE (15) ===
    def b_r_dash():
        b = mk(0.52); mix_at(b, pitch_shift(dsh, 1.28), 0.0, 0.85); mix_at(b, pitch_shift(slh, 1.38), 0.09, 0.85); return b
    def b_r_agility():
        b = mk(0.85); mix_at(b, pitch_shift(wnd, 1.35), 0.0, 0.85); mix_at(b, synth_sweep(0.65, 420, 1280, 1.4), 0.05, 0.45); return b
    def b_r_throw():
        b = mk(0.50); mix_at(b, pitch_shift(uns1, 1.55), 0.0, 0.75); mix_at(b, pitch_shift(arw, 1.35), 0.05, 0.85); return b
    def b_rg_volley():
        b = mk(0.95)
        for k, off in enumerate((0.0, 0.09, 0.18, 0.28, 0.38)):
            mix_at(b, pitch_shift(arw, 0.92 + 0.08 * k), off, 0.75)
        mix_at(b, pitch_shift(wnd, 1.15), 0.05, 0.45); return b
    def b_rg_backflip():
        b = mk(0.72); mix_at(b, pitch_shift(dsh, 1.35), 0.0, 0.8); mix_at(b, pitch_shift(arw, 1.18), 0.12, 0.9); mix_at(b, pitch_shift(ice, 1.45), 0.18, 0.4); return b
    def b_sn_pierce():
        b = mk(0.85); mix_at(b, pitch_shift(arw, 0.85), 0.0, 0.85); mix_at(b, pitch_shift(crt, 1.22), 0.08, 0.85); mix_at(b, synth_sweep(0.45, 1950, 320, 1.8), 0.05, 0.45); return b
    def b_sn_mark():
        b = mk(0.75); mix_at(b, pitch_shift(uns2, 1.42), 0.0, 0.65); mix_at(b, synth_chord(0.55, [880, 1318.5, 1760], 14.0, 1.8), 0.06, 0.55); return b
    def b_hk_cyclone():
        b = mk(1.10); mix_at(b, pitch_shift(wnd, 1.05), 0.0, 0.95); mix_at(b, pitch_shift(wnd, 1.35), 0.15, 0.65)
        for k, off in enumerate((0.08, 0.22, 0.36, 0.50)):
            mix_at(b, pitch_shift(arw, 1.05 + 0.10 * k), off, 0.65)
        return b
    def b_hk_meteor_bow():
        b = mk(1.38); mix_at(b, pitch_shift(evl, 1.20), 0.0, 0.75)
        for k in range(8):
            mix_at(b, pitch_shift(arw, 0.88 + 0.07 * k), 0.08 + k * 0.095, 0.72)
        mix_at(b, pitch_shift(spl, 1.35), 0.20, 0.65); mix_at(b, synth_chord(1.0, [587.3, 880, 1174.6, 1760], 9.0), 0.12, 0.45); return b
    def b_as_venom():
        b = mk(0.82); mix_at(b, pitch_shift(slh, 1.32), 0.0, 0.75); mix_at(b, pitch_shift(bub, 1.10), 0.06, 0.85); mix_at(b, pitch_shift(bub3, 0.95), 0.18, 0.75); return b
    def b_as_smoke():
        b = mk(0.92); mix_at(b, pitch_shift(wnd, 0.78), 0.0, 0.90); mix_at(b, synth_sweep(0.70, 520, 160, 1.4, "noise", 26), 0.02, 0.65); return b
    def b_sh_flurry():
        b = mk(0.78)
        for k, off in enumerate((0.0, 0.11, 0.22, 0.33)):
            mix_at(b, pitch_shift(sw1 if k % 2 == 0 else slh, 1.18 + 0.12 * k), off, 0.82)
        return b
    def b_sh_blink():
        b = mk(0.76); mix_at(b, synth_sweep(0.24, 1400, 220, 1.6), 0.0, 0.55); mix_at(b, pitch_shift(dsh, 1.45), 0.02, 0.8); mix_at(b, pitch_shift(crt, 1.15), 0.18, 0.85); mix_at(b, pitch_shift(bub, 1.25), 0.22, 0.5); return b
    def b_ph_blades():
        b = mk(1.00)
        for k, off in enumerate((0.0, 0.14, 0.28, 0.42)):
            mix_at(b, pitch_shift(uns1, 1.25 + 0.12 * k), off, 0.68)
        mix_at(b, pitch_shift(bub3, 1.15), 0.12, 0.60); mix_at(b, pitch_shift(wnd, 1.28), 0.04, 0.45); return b
    def b_ph_eclipse():
        b = mk(1.36); mix_at(b, synth_sweep(0.32, 950, 90, 1.3), 0.0, 0.65)
        for k in range(6):
            mix_at(b, pitch_shift(slh, 1.10 + 0.11 * k), 0.10 + k * 0.095, 0.78)
        mix_at(b, pitch_shift(fir, 1.12), 0.68, 0.90); mix_at(b, pitch_shift(bub, 0.85), 0.70, 0.65); mix_at(b, synth_sweep(0.45, 190, 38, 1.6), 0.68, 0.65); return b

    # === MAGE LINE (15) ===
    def b_m_bolt():
        b = mk(0.62); mix_at(b, pitch_shift(mg1, 1.25), 0.0, 0.88); mix_at(b, synth_sweep(0.38, 920, 1560, 1.7), 0.02, 0.35); return b
    def b_m_nova():
        b = mk(0.92); mix_at(b, pitch_shift(ice, 1.05), 0.0, 0.95); mix_at(b, synth_shimmer_ice(0.85, 1500.0, 32), 0.04, 0.55); return b
    def b_m_shield():
        b = mk(0.88); mix_at(b, pitch_shift(spl, 1.15), 0.0, 0.75); mix_at(b, synth_chord(0.75, [440, 554.37, 659.25, 880], 5.0), 0.04, 0.60); return b
    def b_wz_meteor():
        b = mk(1.12); mix_at(b, synth_sweep(0.38, 1100, 180, 1.2), 0.0, 0.55); mix_at(b, pitch_shift(fir, 0.85), 0.18, 0.98); mix_at(b, synth_sweep(0.65, 160, 36, 1.5), 0.18, 0.70); return b
    def b_wz_chain():
        b = mk(0.95); mix_at(b, synth_lightning(0.85, 35), 0.0, 0.95)
        for k, off in enumerate((0.0, 0.15, 0.30, 0.45)):
            mix_at(b, pitch_shift(mg1, 1.35 + 0.12 * k), off, 0.50)
        return b
    def b_am_supernova():
        b = mk(1.22); mix_at(b, pitch_shift(spl, 0.88), 0.0, 0.85); mix_at(b, pitch_shift(fir, 0.95), 0.16, 0.90); mix_at(b, synth_chord(0.95, [329.6, 493.9, 659.3, 987.8], 11.0), 0.12, 0.55); mix_at(b, synth_sweep(0.65, 180, 36, 1.6), 0.16, 0.65); return b
    def b_am_blizzard():
        b = mk(1.25); mix_at(b, pitch_shift(ice, 0.88), 0.0, 0.90); mix_at(b, pitch_shift(wnd, 1.10), 0.05, 0.75); mix_at(b, synth_shimmer_ice(1.10, 1750.0, 37), 0.06, 0.75); return b
    def b_sw_blackhole():
        b = mk(1.25); mix_at(b, synth_sweep(0.70, 520, 48, 0.9, "sine"), 0.0, 0.85); mix_at(b, pitch_shift(msc, 0.72), 0.06, 0.80); mix_at(b, pitch_shift(fir, 0.68), 0.62, 0.85); return b
    def b_sw_galaxy():
        b = mk(1.48); mix_at(b, pitch_shift(evl, 0.92), 0.0, 0.80); mix_at(b, pitch_shift(spl, 1.05), 0.10, 0.75); mix_at(b, pitch_shift(fir, 0.78), 0.25, 0.82); mix_at(b, pitch_shift(fir, 0.92), 0.55, 0.75); mix_at(b, synth_chord(1.30, [261.6, 329.6, 392.0, 523.3, 784.0, 1046.5], 8.0), 0.08, 0.65); mix_at(b, synth_shimmer_ice(1.20, 1900.0, 39), 0.18, 0.45); return b
    def b_cl_heal():
        b = mk(0.95); mix_at(b, pitch_shift(hea, 1.02), 0.0, 0.95); mix_at(b, synth_chord(0.85, [523.25, 659.25, 783.99, 1046.5], 5.5), 0.05, 0.55); return b
    def b_cl_smite():
        b = mk(0.80); mix_at(b, pitch_shift(spl, 1.32), 0.0, 0.85); mix_at(b, synth_chord(0.65, [587.3, 880.0, 1174.6], 9.0, 1.7), 0.04, 0.65); mix_at(b, synth_sweep(0.32, 1300, 260, 1.8), 0.0, 0.40); return b
    def b_bs_sanctuary():
        b = mk(1.15); mix_at(b, pitch_shift(hea, 0.92), 0.0, 0.85); mix_at(b, synth_chord(1.05, [392.0, 493.88, 587.33, 783.99, 987.77], 5.0), 0.06, 0.65); return b
    def b_bs_aegis_buff():
        b = mk(1.00); mix_at(b, pitch_shift(hea, 1.15), 0.0, 0.75); mix_at(b, pitch_shift(met, 1.45), 0.04, 0.45); mix_at(b, synth_chord(0.90, [440.0, 554.37, 659.25, 880.0, 1108.7], 7.0), 0.05, 0.62); return b
    def b_st_beam():
        b = mk(1.08); mix_at(b, pitch_shift(spl, 1.18), 0.0, 0.85); mix_at(b, synth_chord(0.95, [523.25, 783.99, 1046.5, 1567.98], 10.0), 0.04, 0.65); mix_at(b, synth_sweep(0.60, 1800, 620, 1.4), 0.02, 0.40); return b
    def b_st_miracle():
        b = mk(1.45); mix_at(b, pitch_shift(hea, 1.00), 0.0, 0.85); mix_at(b, pitch_shift(evl, 1.12), 0.08, 0.85); mix_at(b, synth_chord(1.35, [261.6, 392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5], 6.0), 0.06, 0.72); mix_at(b, synth_shimmer_ice(1.15, 2100.0, 45), 0.16, 0.42); return b

    for k, fn in list(locals().items()):
        if k.startswith("b_") and callable(fn):
            builders[k[2:]] = fn

    assert len(builders) == 45, f"Expected 45 skill audio builders, got {len(builders)}"
    for sid, fn in sorted(builders.items()):
        out_path = os.path.join(OUT_DIR, f"{sid}.wav")
        save_wav(out_path, fn())
    print(f"BUILT {len(builders)} UNIQUE SKILL SFX WAVs in {OUT_DIR}!")


if __name__ == "__main__":
    build_all_45()
