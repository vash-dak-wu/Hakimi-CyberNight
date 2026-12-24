#!/usr/bin/env python3
"""
TTS helper for Hakimi v1.0+.
- Primary live Fish Audio & OpenAI TTS run directly inside native Swift URLSession!
- This helper serves `--edge-only` fallback for Edge Neural TTS (`zh-CN-XiaoyiNeural`),
  exiting cleanly with code 2 if `edge-tts` is not installed (graceful macOS Speech fallback).
Usage:
  python3 tts_speak.py --edge-only "<text>" <out.mp3> [voice]
  python3 tts_speak.py "<text>" [/tmp/hakimi_tts_reply.mp3]
"""
import asyncio
import json
import os
import re
import sys
import urllib.error
import urllib.request

DEFAULT_FISH_MODEL = "s3-pro-free"
DEFAULT_FISH_REF_ID = "c681a1f17b0c41beb5aebda74a945e1b"
DEFAULT_FISH_SPEED = 1.08
DEFAULT_EDGE_VOICE = "zh-CN-XiaoyiNeural"
EDGE_RATE = "+8%"
EDGE_PITCH = "+12Hz"


def load_json(rel_path: str) -> dict:
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), rel_path)
    try:
        with open(p, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def clean_for_speech(text: str) -> str:
    text = re.sub(r"\[mood:[^\]]*\]", "", text)
    text = re.sub(r"\[alarm:[^\]]*\]", "", text)
    text = re.sub(r"（[^）]*）", "", text)
    text = re.sub(r"\([^)]*\)", "", text)
    text = re.sub(r"[✨💦📺🛋️☕️💬🎤🎙️⏰🔊🔇🔑♪♫🐾👋👀🎮💼🌴😴⚡🐱🔌📤✏️⏸🟢🟡🔴🔄]", "", text)
    text = text.replace("429", "四二九")
    text = re.sub(r"\s+", " ", text).strip()
    return text


def synth_edge_tts(text: str, out_path: str, voice: str = DEFAULT_EDGE_VOICE) -> bool:
    try:
        import edge_tts
    except ImportError:
        return False

    async def _run() -> None:
        tmp_path = out_path + ".part"
        comm = edge_tts.Communicate(text, voice or DEFAULT_EDGE_VOICE, rate=EDGE_RATE, pitch=EDGE_PITCH)
        await asyncio.wait_for(comm.save(tmp_path), timeout=4.0)
        if not os.path.exists(tmp_path) or os.path.getsize(tmp_path) < 512:
            raise RuntimeError("Empty TTS output")
        os.replace(tmp_path, out_path)

    try:
        asyncio.run(_run())
        return True
    except Exception:
        return False


def synth_fish_audio(text: str, out_path: str, api_key: str, model: str, ref_id: str, speed: float) -> bool:
    endpoint = "https://api.fish.audio/v1/tts"
    for include_prosody in (True, False):
        payload = {"text": text, "reference_id": ref_id, "format": "mp3"}
        if include_prosody:
            payload["prosody"] = {"speed": speed, "volume": 0}
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        req = urllib.request.Request(
            endpoint,
            data=body,
            method="POST",
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
                "model": model,
                "User-Agent": "HakimiPet/1.0",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=11.0) as resp:
                ct = resp.headers.get("Content-Type", "").lower()
                data = resp.read()
                if "application/json" in ct or len(data) <= 2048:
                    return False
                tmp_path = out_path + ".part"
                with open(tmp_path, "wb") as f:
                    f.write(data)
                os.replace(tmp_path, out_path)
                return True
        except urllib.error.HTTPError as exc:
            err_body = exc.read().decode("utf-8", errors="replace").lower()
            if include_prosody and exc.code in (400, 422) and "prosody" in err_body:
                continue
            return False
        except Exception:
            return False
    return False


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(1)

    if sys.argv[1] == "--edge-only":
        if len(sys.argv) < 4:
            sys.exit(1)
        text = clean_for_speech(sys.argv[2])
        out_path = sys.argv[3]
        voice = sys.argv[4] if len(sys.argv) > 4 else DEFAULT_EDGE_VOICE
        sys.exit(0 if (text and synth_edge_tts(text, out_path, voice)) else 2)

    text = clean_for_speech(sys.argv[1])
    if not text:
        sys.exit(1)
    out_path = sys.argv[2] if len(sys.argv) > 2 else "/tmp/hakimi_tts_reply.mp3"

    cfg = load_json(os.path.join("config", "chat.json"))
    secrets = load_json(os.path.join("config", "secrets.local.json"))
    tts_cfg = cfg.get("tts") or {}
    provider = str(tts_cfg.get("provider") or cfg.get("ttsProvider") or "fish_audio").strip().lower()
    fish_key = str(secrets.get("fishApiKey") or "").strip()
    fish_model = str(tts_cfg.get("fishModel") or DEFAULT_FISH_MODEL).strip() or DEFAULT_FISH_MODEL
    fish_ref = str(tts_cfg.get("fishReferenceId") or DEFAULT_FISH_REF_ID).strip() or DEFAULT_FISH_REF_ID
    try:
        fish_speed = float(tts_cfg.get("fishSpeed", DEFAULT_FISH_SPEED))
    except Exception:
        fish_speed = DEFAULT_FISH_SPEED
    edge_voice = str(tts_cfg.get("edgeVoice") or DEFAULT_EDGE_VOICE).strip() or DEFAULT_EDGE_VOICE

    if fish_key and provider in ("", "fish_audio", "fish"):
        if synth_fish_audio(text, out_path, fish_key, fish_model, fish_ref, fish_speed):
            sys.exit(0)
    if synth_edge_tts(text, out_path, edge_voice):
        sys.exit(0)
    sys.exit(2)


if __name__ == "__main__":
    main()
