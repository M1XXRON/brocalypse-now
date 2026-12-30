#!/usr/bin/env python3
"""
BROCALYPSE NOW — Full 123-Line Story Dialogue Generator (All 41 Scenes x 3 Beats)
Parses EVERY spoken line directly from src/story_data.odin so 100% of on-screen
comic dialogue matches spoken audio word-for-word across all 8 characters:
  - HQ Commander      : Locked #02 BROFORCE CLASSIC Clean (profile 48515dc9)
  - General Ironclaw  : Cyborg Dictator DSP (profile 48515dc9)
  - 6 Bros (Rambro, Commando, The Brode, MacBrover, Ash, Snibro):
      Cloned directly from their real in-game assets/audio/vo/bro_*.wav voices!

Includes automated OmniVoice diffusion-collapse QA (duration, RMS, spectral hiss)
with automatic retries and resumable generation.
"""
import io
import json
import os
import re
import sys
import time
import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_announcer_vo import (
    PROFILE_ID,
    VoiceStudioClient,
    biquad_filter,
    master_clean_loud,
    process_broforce_clean,
)
from render_story_vo import process_cyborg_general

ROOT_DIR = "/Users/apple/Downloads/BroF"
STORY_DATA_PATH = os.path.join(ROOT_DIR, "src", "story_data.odin")
PROFILES_PATH = os.path.join(ROOT_DIR, "build", "vo_refs", "bro_profiles.json")
OUT_DIR = os.path.join(ROOT_DIR, "assets", "audio", "vo", "story")
RAW_DIR = os.path.join(ROOT_DIR, "build", "story_vo_raw")
QA_REPORT_PATH = os.path.join(ROOT_DIR, "build", "story_vo_qa_report.json")
MANIFEST_PATH = os.path.join(OUT_DIR, "story_lines_manifest.json")

# Proper-noun / acronym pronunciations so OmniVoice speaks 80s Action English cleanly
WORD_FIXES = {
    "M60": "M-60",
    "M202": "M-202",
    "C4": "C-4",
    "HQ": "H-Q",
    "POW": "P-O-W",
    "POWS": "P-O-Ws",
    "DNA": "D-N-A",
    "VIP": "V-I-P",
    "RPG": "R-P-G",
    "A/C": "air conditioning",
    "MK-IV": "Mark Four",
    "MK-II": "Mark Two",
    "BBQ": "barbecue",
    "U.S.A.": "U-S-A",
    "USA": "U-S-A",
    "HR": "H-R",
    "EMP": "E-M-P",
    "AI": "A-I",
    "RAMBRO": "Rambro",
    "COMMANDO": "Commando",
    "BRODE": "Brode",
    "MACBROVER": "MacBrover",
    "BROLLIAMS": "Brolliams",
    "SNIBRO": "Snibro",
    "IRONCLAW": "Ironclaw",
    "IRONCLAW'S": "Ironclaw's",
    "BROCALYPSE": "Brocalypse",
    "BRO-CLONE": "Bro Clone",
    "BRO-CLONES": "Bro Clones",
    "BROFORCE": "Broforce",
    "OMEGA-MECH": "Omega Mech",
    "FLAME-BARGE": "Flame Barge",
    "IRONCLAD": "Ironclad",
    "GOLIATH": "Goliath",
    "AVALANCHE": "Avalanche",
    "HUEY": "Huey",
    "CYRO": "Cryo",
    "CRYO": "Cryo",
    "CRYO-VAULT": "Cryo Vault",
    "CRYO-PODS": "Cryo Pods",
    "CRYO-TROOPERS": "Cryo Troopers",
    "MECH": "Mech",
    "MECHS": "Mechs",
    "S-PLUS": "S-Plus",
    "50-CAL": "fifty-cal",
    ".50": "fifty-cal",
    "4-BARREL": "four-barrel",
    "100%": "one hundred percent",
    "360": "three sixty",
    "1000": "one thousand",
    "0.5": "half a",
}


def normalize_for_tts(raw_line: str) -> str:
    """Convert ALL-CAPS comic dialogue into crisp sentence-case English for OmniVoice."""
    s = raw_line.strip()
    s = s.replace("...", ", ").replace("--", ", ").replace("—", ", ").replace("!!", "!")
    s = re.sub(r"\s+", " ", s)

    # Split into tokens preserving punctuation (keep '.' separate so sentence starts capitalize!)
    tokens = re.findall(r"[A-Za-z0-9'\-/%]+|[^A-Za-z0-9'\-/%]+", s)
    out = []
    sent_start = True
    for tok in tokens:
        if not re.match(r"^[A-Za-z0-9]", tok):
            out.append(tok)
            if any(ch in tok for ch in ".!?"):
                sent_start = True
            continue

        up = tok.upper()
        if up in WORD_FIXES:
            w = WORD_FIXES[up]
        elif up in ("I", "I'M", "I'LL", "I'VE", "I'D"):
            w = "I" + tok[1:].lower()
        else:
            w = tok.lower()
            if sent_start and len(w) > 0:
                w = w[0].upper() + w[1:]
        # Always capitalize standalone Bro / Act / General / Captain / Colonel
        if w.lower() in ("bro", "bros", "general", "captain", "vietnam", "act", "iron", "peak", "midnight", "citadel", "omega"):
            w = w[0].upper() + w[1:]
        out.append(w)
        sent_start = False

    res = "".join(out)
    res = re.sub(r"\s+([,!?\.])", r"\1", res)
    res = re.sub(r",\s*,+", ",", res)
    return res.strip()


def parse_story_beats():
    """Extract all 41 scenes x 3 beats = 123 lines directly from src/story_data.odin."""
    txt = open(STORY_DATA_PATH, "r", encoding="utf-8").read()
    # Match each scene block `N = { ... beats = { ... } }`
    scene_blocks = re.findall(
        r"(\d+)\s*=\s*\{\s*phase_tag\s*=\s*\"([^\"]+)\".*?beats\s*=\s*\{(.*?)\n\t\t\},",
        txt,
        re.S,
    )
    items = []
    for s_idx_str, phase_tag, beats_body in scene_blocks:
        s_idx = int(s_idx_str)
        beats = re.findall(
            r"\{speaker\s*=\s*\.([A-Za-z0-9_]+),\s*right_side\s*=\s*(?:true|false),\s*line\s*=\s*\"([^\"]+)\"",
            beats_body,
        )
        assert len(beats) == 3, f"Scene {s_idx} has {len(beats)} beats instead of 3!"
        for b_idx, (speaker, raw_line) in enumerate(beats):
            clip_id = f"s{s_idx:02d}_b{b_idx}"
            items.append({
                "id": clip_id,
                "scene": s_idx,
                "beat": b_idx,
                "speaker": speaker,
                "raw_line": raw_line,
                "tts_text": normalize_for_tts(raw_line),
            })
    items.sort(key=lambda x: (x["scene"], x["beat"]))
    assert len(items) == 123, f"Expected 123 story beats, parsed {len(items)}"
    return items


def process_bro_clean(wav: np.ndarray, sr: int, speaker: str) -> np.ndarray:
    """Clean, punchy arcade character vocal mastering for the 6 cloned Bros."""
    y = wav.astype(np.float64)
    if y.ndim > 1:
        y = y.mean(axis=1)
    y = biquad_filter(y, sr, "highpass", 65.0, order=2)
    pres = biquad_filter(y, sr, "bandpass", [1200.0, 3600.0], order=2)
    warm = biquad_filter(y, sr, "bandpass", [120.0, 320.0], order=2)
    boost = 0.20 if speaker != "Brode" else 0.24
    y = y + pres * boost + warm * 0.12
    return master_clean_loud(y, sr, target_rms_db=-8.8)


def evaluate_audio_qa(wav: np.ndarray, sr: int, tts_text: str):
    """Detect OmniVoice diffusion collapse, static noise, clipping, or cut-off lines."""
    dur = len(wav) / float(sr)
    words = max(1, len(re.findall(r"[A-Za-z0-9]+", tts_text)))
    rms = float(np.sqrt(np.mean(wav * wav) + 1e-12))
    rms_db = 20.0 * np.log10(rms + 1e-12)

    # High-frequency hiss ratio (>5.2 kHz energy vs total energy)
    spec = np.abs(np.fft.rfft(wav)) ** 2
    freqs = np.fft.rfftfreq(len(wav), 1.0 / sr)
    total_e = float(np.sum(spec) + 1e-12)
    hf_e = float(np.sum(spec[freqs > 5200.0]))
    hf_ratio = hf_e / total_e

    # Expected natural speech duration bounds
    min_dur = max(0.75, words * 0.15)
    max_dur = max(3.6, words * 0.68 + 1.4)

    issues = []
    if not np.all(np.isfinite(wav)):
        issues.append("non_finite_samples")
    if dur < min_dur:
        issues.append(f"too_short({dur:.2f}s<{min_dur:.2f}s)")
    if dur > max_dur:
        issues.append(f"too_long({dur:.2f}s>{max_dur:.2f}s)")
    if rms_db < -13.0 or rms_db > -6.0:
        issues.append(f"bad_rms({rms_db:.1f}dB)")
    if hf_ratio > 0.34:
        issues.append(f"static_hiss(hf={hf_ratio:.2f})")

    return (len(issues) == 0), {
        "dur": round(dur, 3),
        "rms_db": round(rms_db, 2),
        "hf_ratio": round(hf_ratio, 3),
        "issues": issues,
    }


def main():
    args = sys.argv[1:]
    dry_run = "--dry-run" in args
    force = "--force" in args
    wanted = {a for a in args if not a.startswith("--")}

    items = parse_story_beats()
    if dry_run:
        for it in items[:15]:
            print(f"{it['id']} [{it['speaker']:9s}] {it['tts_text']}")
        print(f"... total {len(items)} beats parsed cleanly!")
        return

    with open(PROFILES_PATH, "r", encoding="utf-8") as f:
        bro_profiles = json.load(f)

    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(RAW_DIR, exist_ok=True)

    vs = VoiceStudioClient()

    manifest = {}
    if os.path.exists(MANIFEST_PATH):
        try:
            with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
                for row in json.load(f):
                    manifest[row["id"]] = row
        except Exception:
            pass

    qa_log = []
    t_start = time.time()
    done_cnt = 0
    skipped_cnt = 0
    retried_cnt = 0

    for idx, it in enumerate(items):
        cid = it["id"]
        if wanted and cid not in wanted:
            continue

        out_path = os.path.join(OUT_DIR, f"{cid}.wav")
        if os.path.exists(out_path) and not force and not wanted:
            # Verify existing clip passes QA before skipping
            ew, esr = sf.read(out_path, dtype="float64")
            ok_ex, qa_ex = evaluate_audio_qa(ew, esr, it["tts_text"])
            if ok_ex:
                manifest[cid] = {
                    "id": cid, "scene": it["scene"], "beat": it["beat"],
                    "speaker": it["speaker"], "text": it["raw_line"],
                    "tts_text": it["tts_text"], "dur": qa_ex["dur"],
                    "rms_db": qa_ex["rms_db"],
                }
                skipped_cnt += 1
                continue

        sp = it["speaker"]
        if sp in ("Commander", "General"):
            pid = PROFILE_ID
            base_spd = 0.96 if sp == "Commander" else 0.99
        else:
            pid = bro_profiles[sp]
            base_spd = 1.08

        best_wav = None
        best_sr = 24000
        best_qa = None

        for attempt in range(3):
            spd = base_spd + (0.04 * attempt if attempt > 0 else 0.0)
            steps = 30 + attempt * 2
            wav_bytes, _ = vs.synthesize(it["tts_text"], profile_id=pid, speed=spd, steps=steps)
            raw_wav, sr = sf.read(io.BytesIO(wav_bytes), dtype="float64")
            if raw_wav.ndim > 1:
                raw_wav = raw_wav.mean(axis=1)

            if sp == "Commander":
                final = process_broforce_clean(raw_wav, sr, seed=22 + idx + attempt)
            elif sp == "General":
                final = process_cyborg_general(raw_wav, sr)
            else:
                final = process_bro_clean(raw_wav, sr, sp)

            ok, qa = evaluate_audio_qa(final, sr, it["tts_text"])
            best_wav, best_sr, best_qa = final, sr, qa
            if ok:
                break
            retried_cnt += 1
            print(f"  [RETRY {attempt+1}/3] {cid} ({sp}) QA issues: {qa['issues']}", flush=True)

        sf.write(out_path, best_wav.astype(np.float32), best_sr, subtype="PCM_16")
        done_cnt += 1
        elapsed = time.time() - t_start
        avg = elapsed / max(done_cnt, 1)
        rem = avg * (len(items) - idx - 1) if not wanted else 0.0
        status = "OK" if not best_qa["issues"] else f"WARN:{best_qa['issues']}"
        print(
            f"[{idx+1:3d}/123] {cid} | {sp:9s} | {best_qa['dur']:4.2f}s | {best_qa['rms_db']:5.1f}dB | {status} | ETA {rem/60:.1f}m",
            flush=True,
        )

        entry = {
            "id": cid, "scene": it["scene"], "beat": it["beat"],
            "speaker": sp, "text": it["raw_line"], "tts_text": it["tts_text"],
            "dur": best_qa["dur"], "rms_db": best_qa["rms_db"],
        }
        manifest[cid] = entry
        qa_log.append({**entry, **best_qa})

        # Checkpoint manifest every 10 lines so progress is never lost
        if done_cnt % 10 == 0:
            ordered = [manifest[x["id"]] for x in items if x["id"] in manifest]
            with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
                json.dump(ordered, f, indent=2)

    ordered = [manifest[x["id"]] for x in items if x["id"] in manifest]
    with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
        json.dump(ordered, f, indent=2)
    with open(QA_REPORT_PATH, "w", encoding="utf-8") as f:
        json.dump(qa_log, f, indent=2)

    warns = [x for x in qa_log if x["issues"]]
    print("====================================================================")
    print(f"DONE! Generated: {done_cnt} | Skipped(cached): {skipped_cnt} | Retries: {retried_cnt} | Warnings: {len(warns)}")
    print(f"Total time: {(time.time() - t_start)/60:.1f} min")
    for w in warns:
        print(f"  WARN {w['id']} ({w['speaker']}): {w['issues']} -> {w['tts_text']}")
    print("====================================================================")


if __name__ == "__main__":
    main()
