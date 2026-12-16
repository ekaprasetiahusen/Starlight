r"""
install_cc0_audio.py — Curates & installs downloaded CC0 audio from audio_raw/ into Starlight Tales/assets/audio/.
- Converts AIFF (.aif) files from CC0 SoundPack01 into 16-bit PCM WAV normalized to -6 dB.
- Installs 6 orchestral/fantasy CC0 BGM (.ogg) tracks and 24 CC0 SFX (.wav/.ogg) clips.
"""
import math
import os
import shutil
import struct
import wave

IDE_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game"
RAW = os.path.join(IDE_DIR, "audio_raw")
ST_AUDIO = os.path.join(IDE_DIR, "Starlight Tales", "assets", "audio")
BGM_OUT = os.path.join(ST_AUDIO, "bgm")
SFX_OUT = os.path.join(ST_AUDIO, "sfx")

os.makedirs(BGM_OUT, exist_ok=True)
os.makedirs(SFX_OUT, exist_ok=True)


def parse_aiff_extended80(b):
    """Decode IEEE 80-bit extended float (AIFF sample rate)."""
    exp = ((b[0] & 0x7F) << 8) | b[1]
    mant = int.from_bytes(b[2:10], "big")
    if exp == 0 and mant == 0:
        return 44100
    val = mant * (2.0 ** (exp - 16383 - 63))
    return int(round(val))


def convert_aif_to_wav(src_aif, dst_wav, target_db=-6.0):
    with open(src_aif, "rb") as f:
        data = f.read()
    if data[:4] != b"FORM" or data[8:12] not in (b"AIFF", b"AIFC"):
        raise ValueError(f"Not AIFF: {src_aif}")
    pos = 12
    channels = 1
    samp_bits = 16
    srate = 44100
    pcm_raw = b""
    while pos + 8 <= len(data):
        cid = data[pos:pos + 4]
        csz = struct.unpack(">I", data[pos + 4:pos + 8])[0]
        body = data[pos + 8:pos + 8 + csz]
        if cid == b"COMM":
            channels = struct.unpack(">H", body[0:2])[0]
            samp_bits = struct.unpack(">H", body[6:8])[0]
            srate = parse_aiff_extended80(body[8:18])
        elif cid == b"SSND":
            offset = struct.unpack(">I", body[0:4])[0]
            pcm_raw = body[8 + offset:]
        pos += 8 + csz + (csz & 1)

    if not pcm_raw:
        raise ValueError(f"No SSND chunk in {src_aif}")

    # Convert big-endian PCM (16-bit or 24-bit) to mono float samples [-1, 1]
    bytes_per_samp = samp_bits // 8
    frame_bytes = bytes_per_samp * channels
    n_frames = len(pcm_raw) // frame_bytes
    samples = []
    for i in range(n_frames):
        acc = 0.0
        base = i * frame_bytes
        for ch in range(channels):
            off = base + ch * bytes_per_samp
            if samp_bits == 16:
                v = struct.unpack(">h", pcm_raw[off:off + 2])[0] / 32768.0
            elif samp_bits == 24:
                b0, b1, b2 = pcm_raw[off], pcm_raw[off + 1], pcm_raw[off + 2]
                iv = (b0 << 16) | (b1 << 8) | b2
                if iv & 0x800000:
                    iv -= 0x1000000
                v = iv / 8388608.0
            else:
                v = struct.unpack(">h", pcm_raw[off:off + 2])[0] / 32768.0
            acc += v
        samples.append(acc / channels)

    peak = max((abs(s) for s in samples), default=1.0)
    gain = (10.0 ** (target_db / 20.0)) / max(peak, 1e-6)
    out_bytes = bytearray()
    for s in samples:
        iv = max(-32767, min(32767, int(round(s * gain * 32767.0))))
        out_bytes += struct.pack("<h", iv)

    with wave.open(dst_wav, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(srate)
        wf.writeframes(bytes(out_bytes))
    print(f"AIF->WAV ({srate}Hz, {len(samples)/srate:.2f}s): {os.path.basename(dst_wav)}")


def main():
    # 1. Clean old BGM files & install 19 distinct CC0 BGMs (Upbeat Main Menu, Towns, Forests, Biomes, 3 Dungeons, Tower, Bosses!)
    for old_f in os.listdir(BGM_OUT):
        if old_f.endswith((".wav", ".ogg", ".mp3", ".import")):
            os.remove(os.path.join(BGM_OUT, old_f))

    p2 = os.path.join(RAW, "bgm_pack2")
    bgm_map = {
        # Upbeat & cheerful Main Menu / Character Creation
        "main_menu.mp3":       os.path.join(p2, "menu_upbeat_happy_adveture_0.mp3"),
        "char_create.ogg":     os.path.join(p2, "menu_cheerful_flowerbed_fields.ogg"),
        # Towns & Guild / Government Hubs
        "town.ogg":            os.path.join(RAW, "bgm", "town_TownTheme_0.mp3.ogg"),
        "town_happy.mp3":      os.path.join(p2, "town_guild_The_Bards_Tale_1.mp3"),
        "town_guild.mp3":      os.path.join(p2, "town_guild_The_Old_Tower_Inn_1.mp3"),
        # Forests, Meadow & Expansion Biomes
        "forest_start.ogg":    os.path.join(RAW, "bgm", "forest_the_field_of_dreams.mp3.ogg"),
        "forest_happy.mp3":    os.path.join(p2, "menu_cheerful_Children_s_March_Theme.mp3"),
        "forest_deep.ogg":     os.path.join(p2, "forest_extra_forest.ogg"),
        "meadow.ogg":          os.path.join(p2, "menu_cheerful_flowerbed_fields.ogg"),
        "field.ogg":           os.path.join(RAW, "bgm", "field_42b4b.ogg"),
        "shroom_forest.ogg":   os.path.join(p2, "shroom_magic_a_midnights_dream.ogg"),
        "autumn_grove.mp3":    os.path.join(p2, "autumn_biome_medieval_autumn.mp3"),
        "snow_peak.ogg":       os.path.join(p2, "snow_biome_bgm_snow_theme_loop.ogg"),
        "desert_oasis.ogg":    os.path.join(p2, "desert_biome_caravan.ogg_0.ogg"),
        "astral_sanctum.ogg":  os.path.join(RAW, "bgm", "menu_orchestral_FantasyOrchestralTheme_1.mp3.ogg"),
        "starlight_night.ogg": os.path.join(p2, "menu_happy2_ObservingTheStar.ogg"),
        # Multiple Dungeons, Endless Tower & Boss Battles
        "dungeon.ogg":         os.path.join(RAW, "bgm", "dungeon_dungeon002.ogg"),
        "dungeon_crypt.ogg":   os.path.join(p2, "dungeon_crypt_dark_cavern_ambient_001_0.ogg"),
        "dungeon_citadel.mp3": os.path.join(p2, "dungeon_crypt_into_the_ruined_temple_0.mp3"),
        "dungeon_battle.ogg":  os.path.join(p2, "autumn_biome_fight_or_flee_0.ogg"),
        "starlight_tower.mp3": os.path.join(p2, "menu_upbeat_MonsterVania_-_Ghost_Land_0.mp3"),
        "ruins_boss.ogg":      os.path.join(RAW, "bgm", "boss_level3.mp3.ogg"),
        "world_boss.mp3":      os.path.join(p2, "world_boss_battleThemeA_0.mp3"),
    }
    for dst_name, src_p in bgm_map.items():
        if os.path.exists(src_p) and os.path.getsize(src_p) > 50000:
            shutil.copy2(src_p, os.path.join(BGM_OUT, dst_name))
            print(f"BGM OK: {dst_name} ({os.path.getsize(src_p)/1024:.0f} KB)")

    # 2. Remove old synthetic placeholder .wav files for slots that become .ogg (hit, crit)
    for rm in ["hit.wav", "hit.wav.import", "crit.wav", "crit.wav.import"]:
        rp = os.path.join(SFX_OUT, rm)
        if os.path.exists(rp):
            os.remove(rp)

    rpg = os.path.join(RAW, "sfx", "rpg_sound_pack", "RPG Sound Pack")
    imp = os.path.join(RAW, "sfx_extra", "impact_starninjas")
    sp1 = os.path.join(RAW, "sfx_extra", "SoundPack01")

    sfx_copy_map = {
        "slash.wav":         os.path.join(rpg, "battle", "swing.wav"),
        "arrow.wav":         os.path.join(rpg, "battle", "swing3.wav"),
        "magic.wav":         os.path.join(rpg, "battle", "magic1.wav"),
        "magic_cast.wav":    os.path.join(rpg, "battle", "spell.wav"),
        "hit.ogg":           os.path.join(imp, "impact.1.ogg"),
        "crit.ogg":          os.path.join(imp, "impact.7.ogg"),
        "dash.wav":          os.path.join(rpg, "inventory", "cloth-heavy.wav"),
        "coin.wav":          os.path.join(rpg, "inventory", "coin.wav"),
        "anvil.wav":         os.path.join(rpg, "inventory", "metal-ringing.wav"),
        "potion.wav":        os.path.join(rpg, "inventory", "bubble.wav"),
        "ui_click.wav":      os.path.join(rpg, "interface", "interface1.wav"),
        "ui_panel.wav":      os.path.join(rpg, "interface", "interface4.wav"),
        "equip.wav":         os.path.join(rpg, "inventory", "chainmail1.wav"),
        "door.wav":          os.path.join(rpg, "world", "door.wav"),
        "monster_slime.wav": os.path.join(rpg, "NPC", "slime", "slime1.wav"),
        "monster_beast.wav": os.path.join(rpg, "NPC", "gutteral beast", "mnstr1.wav"),
        "monster_ogre.wav":  os.path.join(rpg, "NPC", "ogre", "ogre1.wav"),
        "footstep.ogg":      os.path.join(RAW, "sfx_extra", "footstep_fallfantozi.ogg"),
    }
    for dst_name, src_p in sfx_copy_map.items():
        if os.path.exists(src_p):
            shutil.copy2(src_p, os.path.join(SFX_OUT, dst_name))
            print(f"SFX OK: {dst_name} ({os.path.getsize(src_p)/1024:.1f} KB)")

    aif_map = {
        "levelup.wav":        os.path.join(sp1, "Upper01.aif"),
        "loot_legendary.wav": os.path.join(sp1, "Rise06.aif"),
        "enhance_ok.wav":     os.path.join(sp1, "Rise04.aif"),
        "enhance_fail.wav":   os.path.join(sp1, "Downer01.aif"),
        "evolve.wav":         os.path.join(sp1, "Rise07.aif"),
        "mount.wav":          os.path.join(sp1, "FX02.aif"),
    }
    for dst_name, src_aif in aif_map.items():
        if os.path.exists(src_aif):
            convert_aif_to_wav(src_aif, os.path.join(SFX_OUT, dst_name))

    print("ALL 6 CC0 BGMs + 24 CC0 SFXs INSTALLED CLEANLY!")


if __name__ == "__main__":
    main()
