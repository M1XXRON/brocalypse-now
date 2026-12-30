#!/usr/bin/env python3
"""
Generate & master brutal 80s heavy-metal biome tracks via local VoiceStudio MCP (ACE Music v1 Flash).
Saves raw WAV to assets/audio/music/raw/ and mastered loopable WAV (-11.5 dB RMS) to assets/audio/music/.
"""
import argparse
import base64
import json
import os
import urllib.request
import numpy as np
import soundfile as sf

MCP_URL = "http://127.0.0.1:3900/mcp/"
HEADERS = {
    "Content-Type": "application/json",
    "Accept": "application/json, text/event-stream",
    "X-OmniVoice-Client-Id": "antigravity",
}


def mcp_call(session_id: str | None, method: str, params: dict, req_id: int = 1):
    hdrs = dict(HEADERS)
    if session_id:
        hdrs["Mcp-Session-Id"] = session_id
    body = json.dumps({"jsonrpc": "2.0", "id": req_id, "method": method, "params": params}).encode()
    req = urllib.request.Request(MCP_URL, data=body, headers=hdrs, method="POST")
    with urllib.request.urlopen(req, timeout=600) as resp:
        sid = resp.headers.get("Mcp-Session-Id") or session_id
        raw = resp.read().decode("utf-8", errors="replace")
    # Handle either plain JSON or SSE "data: {...}" lines
    data = None
    for line in raw.splitlines():
        line = line.strip()
        if line.startswith("data:"):
            line = line[5:].strip()
        if line.startswith("{"):
            data = json.loads(line)
    return sid, data


def master_wav(in_path: str, out_path: str, target_rms_db: float = -11.5):
    audio, sr = sf.read(in_path, dtype="float32")
    if audio.ndim == 1:
        audio = np.stack([audio, audio], axis=1)
    # Remove DC offset
    audio = audio - np.mean(audio, axis=0, keepdims=True)
    # Normalize RMS to target_rms_db
    rms = float(np.sqrt(np.mean(audio * audio)) + 1e-9)
    target_rms = 10.0 ** (target_rms_db / 20.0)
    gain = min(target_rms / rms, 8.0)
    audio = audio * gain
    # Soft-clip limiter at 0.94 peak
    peak = float(np.max(np.abs(audio)))
    if peak > 0.94:
        audio = np.tanh(audio / 0.94) * 0.94
    # Smooth loop-friendly fade-in (15ms) and fade-out (400ms)
    fi = min(int(sr * 0.015), len(audio) // 8)
    fo = min(int(sr * 0.400), len(audio) // 4)
    if fi > 1:
        audio[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    if fo > 1:
        audio[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)[:, None]
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sf.write(out_path, audio, sr, subtype="PCM_16")
    final_rms = 20.0 * np.log10(float(np.sqrt(np.mean(audio * audio)) + 1e-9))
    dur = len(audio) / float(sr)
    print(f"Mastered {out_path}: {dur:.2f}s, {sr}Hz stereo, {final_rms:.1f} dB RMS")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--name", required=True)
    p.add_argument("--prompt", required=True)
    p.add_argument("--bpm", type=int, default=164)
    p.add_argument("--key", default="D minor")
    p.add_argument("--duration", type=int, default=28)
    p.add_argument("--seed", type=int, default=None)
    args = p.parse_args()

    sid, _ = mcp_call(None, "initialize", {
        "protocolVersion": "2025-03-26",
        "capabilities": {},
        "clientInfo": {"name": "brocalypse-music", "version": "1.0"},
    }, req_id=1)
    # Send initialized notification
    hdrs = dict(HEADERS)
    if sid:
        hdrs["Mcp-Session-Id"] = sid
    nreq = urllib.request.Request(
        MCP_URL,
        data=json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized", "params": {}}).encode(),
        headers=hdrs,
        method="POST",
    )
    try:
        with urllib.request.urlopen(nreq, timeout=10):
            pass
    except Exception:
        pass

    tool_args = {
        "prompt": args.prompt,
        "lyrics": "",
        "duration": args.duration,
        "direction": {
            "genre": "80s thrash heavy metal",
            "mood": "brutal, heroic, intense",
            "instruments": "distorted electric guitars, shredding solo, double-kick drums, 80s brass synths",
            "bpm": args.bpm,
            "key": args.key,
        },
    }
    if args.seed is not None:
        tool_args["seed"] = args.seed

    print(f"Generating {args.name} ({args.duration}s @ {args.bpm} BPM, {args.key}) via local VoiceStudio ACE Music...", flush=True)
    _, resp = mcp_call(sid, "tools/call", {"name": "generate_music", "arguments": tool_args}, req_id=2)
    content = resp.get("result", {}).get("content", [])
    if not content:
        raise RuntimeError(f"Empty MCP content: {resp}")
    txt = content[0].get("text", "")
    if not txt.strip().startswith("{"):
        raise RuntimeError(f"Non-JSON response from generate_music: {txt[:500]}")
    payload = json.loads(txt)
    wav_b64 = payload.get("wav_base64")
    if not wav_b64:
        raise RuntimeError(f"No wav_base64 in response keys: {list(payload.keys())}")
    raw_dir = "build/music_raw"
    os.makedirs(raw_dir, exist_ok=True)
    raw_path = os.path.join(raw_dir, f"{args.name}_raw.wav")
    with open(raw_path, "wb") as f:
        f.write(base64.b64decode(wav_b64))
    out_path = os.path.join("assets/audio/music", f"{args.name}.wav")
    master_wav(raw_path, out_path)


if __name__ == "__main__":
    main()
