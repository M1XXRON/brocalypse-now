#!/usr/bin/env python3
"""
BROCALYPSE NOW — Story Cutscene Dual-Voice VO Pipeline (VoiceStudio MCP + DSP)
Generates two iconic 80s Action-Arcade voices:
  1. 'announcer' -> Locked #02 MONSTER CLASSIC Clean Monster Announcer (profile 48515dc9)
  2. 'general'   -> GENERAL IRONCLAW Cyborg Dictator (deep raspy cyber-radio menace)
"""
import base64
import json
import os
import sys
import time
import urllib.request
import numpy as np
import soundfile as sf
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_announcer_vo import (
    PROFILE_ID,
    BASE_SPEED,
    CLEAN_MONSTER_CFG,
    VoiceStudioClient,
    biquad_filter,
    formant_pitch_drop,
    compute_envelope,
    throat_rasp_clean,
    tight_arena_reverb,
    master_clean_loud,
    process_monster_announcer,
)

# Cyborg General Ironclaw DSP preset: menacing deep metallic radio-broadcast villain!
CYBORG_GENERAL_CFG = {
    "semi": -2.8,          # Authoritative villainous deep baritone
    "pace": 1.02,          # Theatrical dictator cadence
    "gravel_hz": 58.0,     # Metallic throat rasp
    "gravel_depth": 0.28,
    "breath_rasp": 0.08,   # Clean, zero static hiss
    "drive": 2.9,          # Gritty military intercom drive
    "asym": 0.14,
    "ring_hz": 92.0,       # Subtle cyborg vocoder harmonic bite
    "ring_mix": 0.15,      # Keeps speech 100% intelligible!
    "comb_ms": 6.5,        # Tight metallic helmet resonance
    "comb_mix": 0.18,
    "rms_db": -9.0,
}


def process_monster_announcer(wav: np.ndarray, sr: int) -> np.ndarray:
    cfg = CLEAN_MONSTER_CFG
    y = formant_pitch_drop(wav, sr, cfg["semi"], pace=cfg["pace"])
    y = throat_rasp_clean(
        y, sr,
        cfg["gravel_hz"], cfg["gravel_depth"],
        cfg["breath_rasp"], cfg["drive"], cfg["asym"],
    )
    chest = biquad_filter(y, sr, "bandpass", [75.0, 190.0], order=2)
    snarl = biquad_filter(y, sr, "bandpass", [1100.0, 3200.0], order=2)
    y = y + chest * cfg["chest_boost"] + snarl * cfg["snarl_boost"]
    sub = formant_pitch_drop(wav, sr, cfg["sub_semi"], pace=cfg["pace"])
    if len(sub) < len(y):
        sub = np.pad(sub, (0, len(y) - len(sub)))
    else:
        sub = sub[:len(y)]
    sub = biquad_filter(sub, sr, "lowpass", cfg["sub_lp"], order=2)
    y = y + sub * cfg["sub_gain"]
    y = tight_arena_reverb(y, sr, cfg["reverb_wet"], cfg["reverb_decay"], cfg["room_scale"])
    return master_clean_loud(y, sr, cfg["rms_db"])


def process_cyborg_general(wav: np.ndarray, sr: int) -> np.ndarray:
    cfg = CYBORG_GENERAL_CFG
    y = formant_pitch_drop(wav, sr, cfg["semi"], pace=cfg["pace"])
    y = throat_rasp_clean(
        y, sr,
        cfg["gravel_hz"], cfg["gravel_depth"],
        cfg["breath_rasp"], cfg["drive"], cfg["asym"], seed=77,
    )
    # Subtle cyborg metallic ring modulation + short helmet comb resonance
    t = np.arange(len(y), dtype=np.float64) / float(sr)
    ring = np.sin(2.0 * np.pi * cfg["ring_hz"] * t)
    y_ring = y * (1.0 - cfg["ring_mix"] + cfg["ring_mix"] * (0.55 + 0.45 * ring))

    delay = max(1, int(sr * (cfg["comb_ms"] / 1000.0)))
    comb = np.zeros_like(y_ring)
    comb[delay:] = y_ring[:-delay]
    y = y_ring + comb * cfg["comb_mix"]

    # Military comm-link presence EQ (punchy low-mid + sharp villain radio bite)
    radio_mid = biquad_filter(y, sr, "bandpass", [480.0, 2900.0], order=2)
    chest = biquad_filter(y, sr, "bandpass", [90.0, 220.0], order=2)
    y = y * 0.55 + radio_mid * 0.85 + chest * 0.45
    y = tight_arena_reverb(y, sr, wet=0.08, decay=0.28, room_scale=0.80)
    return master_clean_loud(y, sr, cfg["rms_db"])


# Story VO lines: (id, speaker, text_for_tts)
# Crisp plain English sentence-case phrases (zero glitchy SSML tags) for locked VoiceStudio profile 48515dc9!
STORY_VO_LINES = [
    # --- 13 MAJOR KEY-NODE COMIC CUTSCENES ---
    ("story_01_act1_start", "announcer",
     "Alert! General Ironclaw kidnapped the Bro Squad to clone their freedom DNA! Drop into Vietnam Jungle and wreck his camp!"),
    ("story_02_act1_miniboss", "general",
     "Foolish Bros! You think you can rescue your buddies? Say hello to my Iron Boar guntruck!"),
    ("story_03_act1_boss_escape", "general",
     "Curse you! Shoot down my Viper Chopper if you dare! Your frozen squad is already heading to Iron Peak!"),
    ("story_04_act2_start", "announcer",
     "Act Two! Iron Peak! Ironclaw put our Bros on ice to harvest pure muscle! Bring the heat!"),
    ("story_05_act2_miniboss", "general",
     "Enjoy the frostbite, meatheads! My Ironclad Tank will turn you into frozen roadkill!"),
    ("story_06_act2_boss_escape", "general",
     "My cryo vault! No matter! Unleash Avalanche! I am fueling the clone army at Midnight Refinery!"),
    ("story_07_act3_start", "announcer",
     "Act Three! Midnight Refinery! The dictator is pumping black gold and napalm! Light a match, Bros!"),
    ("story_08_act3_miniboss", "general",
     "Welcome to my barbecue! Captain Flame Barge, roast these action heroes extra crispy!"),
    ("story_09_act3_boss_escape", "general",
     "My glorious oil rig! Apocalypse Gunship, flatten them! I retreat to the Volcanic Citadel!"),
    ("story_10_act4_start", "announcer",
     "Final Act! The General's Citadel! End his evil clone factory and kick his metal butt!"),
    ("story_11_act4_miniboss", "general",
     "Impossible! Nobody breaches my volcano! Goliath Railcannon, vaporize these pests!"),
    ("story_12_act4_final_boss", "general",
     "Enough games! Witness my Omega Mech Dreadnought! Bow to General Ironclaw!"),
    ("story_13_epilogue_victory", "announcer",
     "Brocalypse accomplished! Ironclaw is scrap metal, the squad is free, and cool guys never look at explosions!"),

    # --- REUSABLE GENERAL TAUNTS & ANNOUNCER STINGERS FOR THE 28 MINI-CUTS ---
    ("story_taunt_gen_01", "general",
     "Haha! Your buddies make wonderful test subjects!"),
    ("story_taunt_gen_02", "general",
     "Stop blowing up my expensive outposts, you lunatics!"),
    ("story_taunt_gen_03", "general",
     "Send in the snipers! And cancel my dental appointment!"),
    ("story_taunt_gen_04", "general",
     "You call that stealth? You blew up half the mountain!"),
    ("story_taunt_gen_05", "general",
     "My insurance does not cover rogue action heroes!"),
    ("story_taunt_gen_06", "general",
     "More clones! Bigger explosions! Destroy them all!"),
    ("story_taunt_ann_01", "announcer",
     "Lock and load, Bros! Leave zero bricks standing!"),
    ("story_taunt_ann_02", "announcer",
     "Hostages ahead! Smash the cages and unleash democracy!"),
    ("story_taunt_ann_03", "announcer",
     "Target acquired! Turn that enemy base into confetti!"),
    ("story_taunt_ann_04", "announcer",
     "Midnight ambush! Shoot first, ask zero questions!"),
]


def main():
    import io
    wanted = set(sys.argv[1:])
    os.makedirs("assets/audio/vo/story", exist_ok=True)
    client = VoiceStudioClient()
    for clip_id, speaker, text in STORY_VO_LINES:
        if wanted and clip_id not in wanted:
            continue
        out_path = os.path.join("assets/audio/vo/story", f"{clip_id}.wav")
        print(f"Generating [{speaker}] {clip_id}...", flush=True)
        speed = BASE_SPEED if speaker == "announcer" else 0.96
        wav_bytes, _ = client.synthesize(text, profile_id=PROFILE_ID, speed=speed, steps=30)
        raw_wav, sr = sf.read(io.BytesIO(wav_bytes), dtype="float64")
        if raw_wav.ndim > 1:
            raw_wav = raw_wav.mean(axis=1)
        if speaker == "general":
            final = process_cyborg_general(raw_wav, sr)
        else:
            final = process_monster_announcer(raw_wav, sr)
        sf.write(out_path, final.astype(np.float32), sr, subtype="PCM_16")
        rms_db = 20.0 * np.log10(float(np.sqrt(np.mean(final * final)) + 1e-9))
        print(f"  -> {out_path} ({len(final)/sr:.2f}s, {rms_db:.1f} dB RMS)", flush=True)


if __name__ == "__main__":
    main()
