#!/usr/bin/env python3
"""
BROCALYPSE NOW — Broforce Classic Clean Monster Announcer VO Pipeline
Uses local VoiceStudio MCP (k2-fsa/OmniVoice, profile 48515dc9) +
studio-clean Broforce/Kratos Monster DSP (#02 Broforce Classic — Clean Edition).
"""
import base64
import json
import math
import os
import sys
import time
import urllib.request
import numpy as np
import librosa
import soundfile as sf
from scipy import signal

MCP_URL = "http://127.0.0.1:3900/mcp/"
MCP_HEADERS = {
    "Content-Type": "application/json",
    "Accept": "application/json, text/event-stream",
    "X-OmniVoice-Client-Id": "antigravity",
}

PROFILE_ID = "48515dc9"  # BroAnnouncer 04 Brutal Commander (male, middle-aged, low pitch, US)
BASE_SPEED = 0.94

# Tuned Cleaner #02 BROFORCE CLASSIC Monster DSP Preset
CLEAN_BROFORCE_CFG = {
    "semi": -3.7,          # Deep Broforce/Kratos throat & chest formant drop
    "pace": 1.04,          # Punchy arcade cadence
    "gravel_hz": 45.0,     # Organic low vocal-cord rasp
    "gravel_depth": 0.34,  # Clear throaty growl without robotic chopping
    "breath_rasp": 0.10,   # Subtle shredded air (much cleaner than 0.32!)
    "drive": 2.6,          # Warm analog grit without harsh digital fuzz
    "asym": 0.10,
    "chest_boost": 0.62,   # Thick Kratos/Broforce chest resonance (75-190 Hz)
    "snarl_boost": 0.52,   # Crisp vocal bite/clarity (1.1-3.2 kHz)
    "sub_semi": -9.0,      # Monster sub-layer
    "sub_gain": 0.27,      # Clean chest boom underneath
    "sub_lp": 200.0,
    "reverb_wet": 0.09,    # Tight studio/arcade punch (no muddy wash)
    "reverb_decay": 0.32,
    "room_scale": 0.90,
    "rms_db": -8.4,        # Loud, clean, punchy arcade broadcast level
}


def biquad_filter(x, sr, ftype, freq, order=2):
    nyq = sr * 0.5
    if isinstance(freq, (list, tuple)):
        wn = [min(0.98, max(10.0, f) / nyq) for f in freq]
    else:
        wn = min(0.98, max(10.0, freq) / nyq)
    sos = signal.butter(order, wn, btype=ftype, output="sos")
    return signal.sosfiltfilt(sos, x)


def formant_pitch_drop(x, sr, semitones, pace=1.0):
    ratio = 2.0 ** (semitones / 12.0)
    n_out = int(round(len(x) / ratio))
    y = signal.resample(x, n_out)
    stretch_rate = (1.0 / ratio) * pace
    if abs(stretch_rate - 1.0) > 0.01:
        y = librosa.effects.time_stretch(y.astype(np.float32), rate=float(stretch_rate))
    return y.astype(np.float64)


def compute_envelope(x, sr, release_ms=45.0):
    rect = np.abs(x)
    win = max(1, int(sr * (release_ms / 1000.0)))
    kernel = np.ones(win) / win
    env = np.sqrt(np.convolve(rect * rect, kernel, mode="same") + 1e-12)
    return env / (np.max(env) + 1e-12)


def throat_rasp_clean(x, sr, gravel_hz, gravel_depth, breath_rasp, drive, asym, seed=22):
    rng = np.random.default_rng(seed)
    n = len(x)
    env = compute_envelope(x, sr, release_ms=32.0)
    gate = np.clip((env - 0.04) / 0.14, 0.0, 1.0)

    # Organic jittered glottal flutter (vocal fry / rasp)
    wobble = rng.standard_normal(n)
    wobble = biquad_filter(wobble, sr, "lowpass", 10.0, order=2)
    wobble = wobble / (np.std(wobble) + 1e-9) * 0.22
    inst_freq = gravel_hz * (1.0 + wobble)
    phase = 2.0 * np.pi * np.cumsum(inst_freq) / sr
    flutter = 0.5 + 0.5 * np.tanh(1.5 * np.sin(phase) + 0.4 * np.sin(2.0 * phase + 0.6))

    # Modulate vocal core (140 Hz - 4.5 kHz) while keeping sub-bass & crisp consonants clean
    low = biquad_filter(x, sr, "lowpass", 145.0, order=2)
    hi_air = biquad_filter(x, sr, "highpass", 4600.0, order=2)
    mid = x - low - hi_air

    mod = (1.0 - gravel_depth * gate) + (gravel_depth * gate) * flutter
    raspy_mid = mid * mod

    # Subtle controlled throat grit (band-limited 700-2800 Hz so zero high-end hiss)
    noise = rng.standard_normal(n)
    rasp_band = biquad_filter(noise, sr, "bandpass", [700.0, 2800.0], order=2)
    rasp_band = rasp_band / (np.std(rasp_band) + 1e-9)
    throat_noise = rasp_band * (env ** 1.35) * (0.45 + 0.55 * flutter) * breath_rasp * np.std(x) * 1.8

    combined = low + raspy_mid + throat_noise + hi_air * 0.85

    # Warm analog tube saturation (clean, zero harsh clipping fuzz)
    norm = np.max(np.abs(combined)) + 1e-9
    xn = combined / norm
    sat = np.tanh(drive * (xn + asym * gate)) - np.tanh(drive * asym * gate)
    sat = sat / (np.max(np.abs(sat)) + 1e-9) * norm
    return sat


def tight_arena_reverb(x, sr, wet=0.09, decay=0.32, room_scale=0.90):
    if wet <= 0.001:
        return x
    taps_ms = [15, 27, 41, 59, 81, 109]
    out = np.zeros(len(x) + int(sr * 0.28), dtype=np.float64)
    out[:len(x)] = x
    tail = np.zeros_like(out)
    for i, ms in enumerate(taps_ms):
        d = int(sr * (ms * room_scale / 1000.0))
        g = (decay ** (i * 0.5 + 0.85)) * (1.0 if i % 2 == 0 else -0.9)
        if d < len(tail):
            end = min(len(tail), d + len(x))
            tail[d:end] += x[:end - d] * g
    tail = biquad_filter(tail, sr, "bandpass", [220.0, 2800.0], order=2)
    return out + tail * wet


def master_clean_loud(x, sr, target_rms_db=-8.4):
    # Clean low-cut (48 Hz) and smooth de-harsh high-cut (7.8 kHz)
    y = biquad_filter(x, sr, "highpass", 48.0, order=2)
    y = biquad_filter(y, sr, "lowpass", 7800.0, order=2)

    # Gentle two-stage broadcast compressor
    for thresh, ratio in [(0.26, 3.5), (0.42, 5.0)]:
        peak = np.max(np.abs(y)) + 1e-9
        yn = y / peak
        env = compute_envelope(yn, sr, release_ms=50.0)
        gain = np.where(env > thresh, (thresh + (env - thresh) / ratio) / (env + 1e-9), 1.0)
        y = yn * gain

    env = compute_envelope(y, sr, release_ms=30.0)
    active = y[env > 0.08]
    rms = np.sqrt(np.mean(active * active) + 1e-12) if len(active) > 100 else np.sqrt(np.mean(y * y) + 1e-12)
    target_rms = 10.0 ** (target_rms_db / 20.0)
    y = y * (target_rms / (rms + 1e-9))

    # Clean soft-knee limiter at -0.4 dBFS
    y = np.tanh(y * 1.05) / np.tanh(1.05) * 0.95

    idx = np.where(np.abs(y) > 0.008)[0]
    if len(idx) > 0:
        start = max(0, idx[0] - int(sr * 0.02))
        end = min(len(y), idx[-1] + int(sr * 0.10))
        y = y[start:end]
        # 8ms fade in/out to avoid any clicks
        fi = min(int(sr * 0.008), len(y) // 4)
        fo = min(int(sr * 0.020), len(y) // 4)
        y[:fi] *= np.linspace(0.0, 1.0, fi)
        y[-fo:] *= np.linspace(1.0, 0.0, fo)
    return y.astype(np.float32)


def process_broforce_clean(x, sr, cfg=CLEAN_BROFORCE_CFG, seed=22):
    if x.ndim > 1:
        x = x.mean(axis=1)
    x = x.astype(np.float64)

    main = formant_pitch_drop(x, sr, cfg["semi"], pace=cfg["pace"])
    main = throat_rasp_clean(
        main, sr,
        gravel_hz=cfg["gravel_hz"],
        gravel_depth=cfg["gravel_depth"],
        breath_rasp=cfg["breath_rasp"],
        drive=cfg["drive"],
        asym=cfg["asym"],
        seed=seed,
    )

    chest = biquad_filter(main, sr, "bandpass", [75.0, 190.0], order=2)
    snarl = biquad_filter(main, sr, "bandpass", [1100.0, 3200.0], order=2)
    mix = main + chest * cfg["chest_boost"] + snarl * cfg["snarl_boost"]

    if cfg.get("sub_gain", 0.0) > 0:
        sub = formant_pitch_drop(x, sr, cfg["sub_semi"], pace=cfg["pace"])
        L = min(len(mix), len(sub))
        sub = biquad_filter(sub[:L], sr, "lowpass", cfg["sub_lp"], order=2)
        sub = np.tanh(sub * 2.0)
        sub = sub / (np.max(np.abs(sub)) + 1e-9) * np.max(np.abs(mix[:L]))
        mix = mix[:L] + sub * cfg["sub_gain"]

    mix = tight_arena_reverb(mix, sr, wet=cfg["reverb_wet"], decay=cfg["reverb_decay"], room_scale=cfg["room_scale"])
    return master_clean_loud(mix, sr, target_rms_db=cfg["rms_db"])


class VoiceStudioClient:
    def __init__(self):
        self.sid = None
        self.req_id = 0
        self._init()

    def _rpc(self, method, params=None, expect_id=True):
        h = dict(MCP_HEADERS)
        if self.sid:
            h["mcp-session-id"] = self.sid
        body = {"jsonrpc": "2.0", "method": method}
        if expect_id:
            self.req_id += 1
            body["id"] = self.req_id
        if params is not None:
            body["params"] = params
        req = urllib.request.Request(MCP_URL, data=json.dumps(body).encode(), headers=h, method="POST")
        with urllib.request.urlopen(req, timeout=180) as resp:
            self.sid = resp.headers.get("mcp-session-id") or self.sid
            raw = resp.read().decode("utf-8", errors="replace")
            for line in raw.splitlines():
                if line.startswith("data: "):
                    return json.loads(line[6:])
            return json.loads(raw) if raw.strip() else None

    def _init(self):
        self._rpc("initialize", {
            "protocolVersion": "2025-03-26",
            "capabilities": {},
            "clientInfo": {"name": "antigravity", "version": "1.0.0"},
        })
        self._rpc("notifications/initialized", {}, expect_id=False)

    def synthesize(self, text, profile_id=PROFILE_ID, speed=BASE_SPEED, steps=28):
        res = self._rpc("tools/call", {
            "name": "generate_speech",
            "arguments": {
                "text": text,
                "language": "en",
                "profile_id": profile_id,
                "speed": speed,
                "steps": steps,
                "format": "wav",
                "trim_engine_silence": True,
            },
        })
        meta = json.loads(res["result"]["content"][0]["text"])
        return base64.b64decode(meta["wav_base64"]), meta


def format_dramatic_text(raw_text):
    """Convert ALL-CAPS manifest text to natural punctuation with OmniVoice [emphasis] so prosody punches hard without glitches."""
    parts = []
    # Split on ! or ?! while keeping punctuation
    import re
    chunks = re.split(r"([?!]+)", raw_text.strip())
    i = 0
    while i < len(chunks):
        seg = chunks[i].strip()
        punct = chunks[i + 1] if (i + 1) < len(chunks) else ""
        i += 2
        if not seg:
            continue
        # Sentence-case except acronyms (C4, BRO, etc.)
        words = seg.split()
        norm_words = []
        for wi, w in enumerate(words):
            clean = w.strip(",.")
            if clean.upper() in ("C4", "POW", "USA", "VIP", "MG", "HUD"):
                norm_words.append(w.upper())
            elif wi == 0:
                norm_words.append(w.capitalize())
            else:
                norm_words.append(w.lower())
        sent = " ".join(norm_words) + (punct[0] if punct else "!")
        parts.append(f"[emphasis]{sent}[/emphasis]")
    return " [pause 160ms] ".join(parts)


def main():
    vo_dir = "/Users/apple/Downloads/BroF/assets/audio/vo"
    raw_dir = os.path.join(vo_dir, "raw")
    manifest_path = os.path.join(vo_dir, "vo_manifest.json")

    if len(sys.argv) > 1 and sys.argv[1] == "--test-clean":
        in_wav = os.path.join(vo_dir, "audition_monster/bases/base_brutal.wav")
        out_wav = os.path.join(vo_dir, "audition_monster/02_broforce_clean_test.wav")
        x, sr = sf.read(in_wav)
        y = process_broforce_clean(x, sr)
        sf.write(out_wav, y, sr, subtype="PCM_16")
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(y * y) + 1e-12)))
        print(f"[TEST OK] {out_wav} | dur={len(y)/sr:.2f}s | rms={rms_db:.1f} dB")
        return

    only_ids = set(sys.argv[1:]) if len(sys.argv) > 1 else None
    with open(manifest_path, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    vs = VoiceStudioClient()
    count = 0
    for idx, item in enumerate(manifest):
        if item.get("role") != "announcer":
            continue
        vid = item["id"]
        if only_ids and vid not in only_ids:
            continue
        t0 = time.time()
        prompt_text = format_dramatic_text(item["text"])
        wav_bytes, _ = vs.synthesize(prompt_text)

        raw_path = os.path.join(raw_dir, f"{vid}.wav")
        out_path = os.path.join(vo_dir, f"{vid}.wav")
        with open(raw_path, "wb") as rf:
            rf.write(wav_bytes)

        x, sr = sf.read(raw_path)
        y = process_broforce_clean(x, sr, seed=22 + idx * 7)
        sf.write(out_path, y, sr, subtype="PCM_16")

        dur = len(y) / float(sr)
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(y * y) + 1e-12)))
        item["dur"] = round(dur, 2)
        item["rms_db"] = round(rms_db, 1)
        count += 1
        print(f"[{count:02d}/18] {vid}.wav | {dur:.2f}s | {rms_db:.1f} dB | gen={time.time()-t0:.1f}s | {prompt_text}", flush=True)

    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
    print(f"\nDONE! Updated {count} announcer VO files + vo_manifest.json!")


if __name__ == "__main__":
    main()
