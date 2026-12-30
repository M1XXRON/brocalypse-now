#!/usr/bin/env python3
"""
BROCALYPSE NOW — Milestone 5 Monster Announcer VO Generator
Generates 8 unique Boss Engage roars + BOSS DESTROYED! + ACHIEVEMENT UNLOCKED!
Uses locked #02 MONSTER CLASSIC Clean (profile 48515dc9) + saves raw WAVs to build/vo_raw/.
"""
import json
import math
import os
import sys
import time
import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_announcer_vo import VoiceStudioClient, process_monster_announcer, PROFILE_ID, BASE_SPEED

CLIPS = [
    ("ann_boss_guntruck",  "Iron Boar Guntruck!"),
    ("ann_boss_viper",     "Viper War Chopper!"),
    ("ann_boss_tank",      "Ironclad Tank!"),
    ("ann_boss_avalanche", "Glacier Drill Mech Avalanche!"),
    ("ann_boss_barge",     "Flame Barge Destroyer!"),
    ("ann_boss_gunship",   "Apocalypse Gunship!"),
    ("ann_boss_goliath",   "Siege Rail Cannon Goliath!"),
    ("ann_boss_omega",     "Omega Mech Dreadnought!"),
    ("ann_boss_destroyed", "Boss destroyed!"),
    ("ann_achievement",    "Achievement unlocked!"),
]


def main():
    vo_dir = "/Users/apple/Downloads/BroF/assets/audio/vo"
    raw_dir = "/Users/apple/Downloads/BroF/build/vo_raw"
    manifest_path = os.path.join(vo_dir, "vo_manifest.json")
    os.makedirs(raw_dir, exist_ok=True)

    only_ids = set(sys.argv[1:]) if len(sys.argv) > 1 else None
    vs = VoiceStudioClient()

    manifest = []
    if os.path.exists(manifest_path):
        with open(manifest_path, "r", encoding="utf-8") as f:
            manifest = json.load(f)
    by_id = {item["id"]: item for item in manifest}

    count = 0
    for idx, (vid, text) in enumerate(CLIPS):
        if only_ids and vid not in only_ids:
            continue
        t0 = time.time()
        wav_bytes, _ = vs.synthesize(text, profile_id=PROFILE_ID, speed=BASE_SPEED, steps=30)

        raw_path = os.path.join(raw_dir, f"{vid}.wav")
        out_path = os.path.join(vo_dir, f"{vid}.wav")
        with open(raw_path, "wb") as rf:
            rf.write(wav_bytes)

        x, sr = sf.read(raw_path)
        y = process_monster_announcer(x, sr, seed=101 + idx * 13)
        sf.write(out_path, y, sr, subtype="PCM_16")

        dur = len(y) / float(sr)
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(y * y) + 1e-12)))
        entry = {
            "id": vid,
            "role": "announcer",
            "text": text.upper(),
            "dur": round(dur, 2),
            "rms_db": round(rms_db, 1),
        }
        if vid in by_id:
            by_id[vid].update(entry)
        else:
            manifest.append(entry)
            by_id[vid] = entry
        count += 1
        print(f"[{count:02d}/{len(CLIPS)}] {vid}.wav | {dur:.2f}s | {rms_db:.1f} dB | gen={time.time()-t0:.1f}s | {text}", flush=True)

    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
    print(f"\nDONE! Generated {count} Milestone 5 Monster Announcer clips.")


if __name__ == "__main__":
    main()
