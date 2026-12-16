r"""
process_cc0_audio.py — Converts, trims, normalizes, and installs real CC0 BGM (.ogg -14 LUFS)
and 23 real CC0 SFX (.wav 16-bit PCM mono -6 dB) into Starlight Tales/assets/audio/ using Blender 5.3's built-in aud + numpy!
"""
import aud
import numpy as np
import os
import wave

RAW_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\audio_raw"
ST_AUDIO = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\audio"
BGM_OUT = os.path.join(ST_AUDIO, "bgm")
SFX_OUT = os.path.join(ST_AUDIO, "sfx")
os.makedirs(BGM_OUT, exist_ok=True)
os.makedirs(SFX_OUT, exist_ok=True)

TARGET_SR = 44100

BGM_MAP = {
    "main_menu.ogg":    r"bgm\menu_orchestral_FantasyOrchestralTheme_1.mp3.ogg",
    "town.ogg":         r"bgm\town_TownTheme_0.mp3.ogg",
    "forest_start.ogg": r"bgm\forest_the_field_of_dreams.mp3.ogg",
    "meadow_field.ogg": r"bgm\field_42b4b.ogg",
    "dungeon.ogg":      r"bgm\dungeon_dungeon002.ogg",
    "ruins_boss.ogg":   r"bgm\boss1_Juhani_Junkala_-_Epic_Boss_Battle__Seamlessly_Looping_.wav",
}

SFX_MAP = {
    "slash.wav":          r"sfx\swords_unzipped\sword - StarNinjas\sword.1.ogg",
    "arrow.wav":          r"sfx\rpg_sound_pack\RPG Sound Pack\battle\swing2.wav",
    "magic.wav":          r"sfx\magic1_unzipped\Ice attack 2.wav",
    "hit.wav":            r"sfx\swords_unzipped\sword - StarNinjas\sword.4.ogg",
    "crit.wav":           r"sfx\magic1_unzipped\Fire impact 1.wav",
    "coin.wav":           r"sfx\rpg_sound_pack\RPG Sound Pack\inventory\coin.wav",
    "loot_legendary.wav": r"sfx\magic1_unzipped\Healing Full.wav",
    "enhance_ok.wav":     r"sfx\rpg_sound_pack\RPG Sound Pack\battle\spell.wav",
    "enhance_fail.wav":   r"sfx\rpg50_unzipped\OGG\metalPot3.ogg",
    "anvil.wav":          r"sfx\rpg_sound_pack\RPG Sound Pack\inventory\metal-ringing.wav",
    "levelup.wav":        r"sfx\magic1_unzipped\Misc 02.wav",
    "potion.wav":         r"sfx\rpg_sound_pack\RPG Sound Pack\inventory\bubble.wav",
    "evolve.wav":         r"sfx\rpg_sound_pack\RPG Sound Pack\battle\magic1.wav",
    "mount.wav":          r"sfx\rpg50_unzipped\OGG\clothBelt.ogg",
    "ui_click.wav":       r"sfx\rpg_sound_pack\RPG Sound Pack\interface\interface1.wav",
    "ui_panel.wav":       r"sfx\rpg_sound_pack\RPG Sound Pack\interface\interface2.wav",
    "dash.wav":           r"sfx\magic1_unzipped\Wind effects 5.wav",
    "footstep_grass.wav": r"sfx\rpg50_unzipped\OGG\footstep05.ogg",
    "footstep_stone.wav": r"sfx\rpg50_unzipped\OGG\footstep01.ogg",
    "jump.wav":           r"sfx\rpg50_unzipped\OGG\cloth1.ogg",
    "player_hurt.wav":    r"sfx\rpg50_unzipped\OGG\chop.ogg",
    "chest_open.wav":     r"sfx\rpg50_unzipped\OGG\doorOpen_1.ogg",
    "portal_warp.wav":    r"sfx\rpg_sound_pack\RPG Sound Pack\interface\interface6.wav",
    "quest_complete.wav": r"sfx\rpg_sound_pack\RPG Sound Pack\interface\interface4.wav",
}


def load_pcm_float(src_path, channels):
    snd = aud.Sound(src_path).resample(TARGET_SR, False).rechannel(channels)
    arr = np.asarray(snd.data(), dtype=np.float32)
    if arr.ndim == 1:
        arr = arr[:, None]
    return arr


def process_bgms():
    # Remove old placeholder synthetic .wav BGMs so zero duplicates remain
    for old_f in os.listdir(BGM_OUT):
        if old_f.endswith(".wav") or old_f.endswith(".wav.import"):
            os.remove(os.path.join(BGM_OUT, old_f))
            print("REMOVED old placeholder BGM:", old_f)

    target_rms = 10.0 ** (-14.0 / 20.0)  # ~0.1995 (-14 LUFS approx)
    peak_ceil = 10.0 ** (-1.0 / 20.0)    # -1 dBFS ceiling
    for out_name, rel_src in BGM_MAP.items():
        src = os.path.join(RAW_DIR, rel_src)
        if not os.path.exists(src):
            raise FileNotFoundError(f"Missing BGM source: {src}")
        arr = load_pcm_float(src, aud.CHANNELS_STEREO)
        rms = float(np.sqrt(np.mean(arr * arr)) + 1e-8)
        gain = target_rms / rms
        arr = arr * gain
        peak = float(np.max(np.abs(arr)) + 1e-8)
        if peak > peak_ceil:
            arr = arr * (peak_ceil / peak)
        arr = np.ascontiguousarray(np.clip(arr, -1.0, 1.0), dtype=np.float32)

        out_path = os.path.join(BGM_OUT, out_name)
        if os.path.exists(out_path):
            os.remove(out_path)
        buf_snd = aud.Sound.buffer(arr, TARGET_SR)
        buf_snd.write(out_path, TARGET_SR, aud.CHANNELS_STEREO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 128000)
        kb = os.path.getsize(out_path) / 1024.0
        print(f"BGM OK | {out_name:18s} | {len(arr)/TARGET_SR:5.1f}s | {kb:6.1f} KB")


def process_sfx():
    target_peak = 10.0 ** (-6.0 / 20.0)  # exact -6.0 dBFS (~0.5012)
    pad_samples = int(TARGET_SR * 0.004)  # < 5ms trim margin
    for out_name, rel_src in SFX_MAP.items():
        src = os.path.join(RAW_DIR, rel_src)
        if not os.path.exists(src):
            raise FileNotFoundError(f"Missing SFX source: {src}")
        arr = load_pcm_float(src, aud.CHANNELS_MONO)[:, 0]
        # Trim leading/trailing silence (< 1.5% of max amplitude)
        pk = float(np.max(np.abs(arr)) + 1e-8)
        nz = np.where(np.abs(arr) > pk * 0.015)[0]
        if len(nz) > 0:
            i0 = max(0, int(nz[0]) - pad_samples)
            i1 = min(len(arr), int(nz[-1]) + pad_samples * 3)
            arr = arr[i0:i1]
        # Cap overly long SFX to <= 2.2s with smooth fade-out
        max_len = int(TARGET_SR * 2.2)
        if len(arr) > max_len:
            arr = arr[:max_len].copy()
            fade = np.linspace(1.0, 0.0, int(TARGET_SR * 0.15), dtype=np.float32)
            arr[-len(fade):] *= fade
        # Peak normalize to exact -6 dB
        pk2 = float(np.max(np.abs(arr)) + 1e-8)
        arr = np.clip(arr * (target_peak / pk2), -1.0, 1.0)
        pcm16 = (arr * 32767.0).astype(np.int16)

        out_path = os.path.join(SFX_OUT, out_name)
        with wave.open(out_path, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(TARGET_SR)
            wf.writeframes(pcm16.tobytes())
        kb = os.path.getsize(out_path) / 1024.0
        print(f"SFX OK | {out_name:20s} | {len(arr)/TARGET_SR:4.2f}s | {kb:5.1f} KB")


if __name__ == "__main__":
    print("=== PROCESSING 6 CC0 BGMs (-14 LUFS OGG) ===")
    process_bgms()
    print("=== PROCESSING 23 CC0 SFX (-6 dB MONO WAV) ===")
    process_sfx()
    print("ALL 29 CC0 AUDIO ASSETS PROCESSED CLEANLY!")
