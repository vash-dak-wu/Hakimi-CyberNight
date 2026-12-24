#!/usr/bin/env python3
"""
Generate Hakimi v8.0 Offline Voice Pack (Fish Audio `s3-pro-free` 星小喵) reading API key
strictly from `config/secrets.local.json` (NEVER hardcoded!).

Usage:
  python3 gen_voices.py --new-only          # Generate ONLY the 8 new v8.0 alarm/check-in/snooze clips
  python3 gen_voices.py --all               # Regenerate all 33 voiced clips
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

DEFAULT_MODEL = "s3-pro-free"
DEFAULT_REF_ID = "c681a1f17b0c41beb5aebda74a945e1b"
DEFAULT_SPEED = 1.08

NEW_V8_CLIPS = {
    "voice_pre_reminder.mp3": "叮咚，提醒一下哦，别忘了后面还有安排好的行程，差不多可以提前准备一下啦！",
    "voice_alarm_t0.mp3": "叮咚，约定好的时间到啦！玩得开心吗？差不多该收收心回来找本大小姐啦！",
    "voice_followup_2.mp3": "喂，已经过去好几分钟啦！刚才约好的时间你是不是故意装没听见呀？本大小姐的算力都在空转等你呢，赶紧回来嘛！",
    "voice_followup_2_snooze.mp3": "刚才你自己说好再延长一会儿的，时间又到啦！赶紧回来吧，总不想违背跟自己的约定吧？",
    "voice_followup_3_intense.mp3": "哈！这是第三次也是最后一次认真警告你哦人类！再不回来，本大小姐就要一直放闹钟音乐吵你咯！",
    "voice_checkin_working.mp3": "偷偷探头！喂，刚才回来了之后，是不是真的在认真工作呀？",
    "voice_surprise_caught.mp3": "突击检查！抓到啦，怎么没动静了呀？是不是又偷偷溜走摸鱼啦？",
    "voice_snooze_refuse.mp3": "不行哦！最多只能再延长十五分钟，想拖那么久门都没有！赶紧给我回来干活！",
}


def clean_text(text: str) -> str:
    text = re.sub(r"（[^）]*）", "", text)
    text = re.sub(r"\([^)]*\)", "", text)
    text = re.sub(r"[✨💦📺🛋️☕️💬🎤🎙️⏰🔊🔇🔑♪♫🐾👋👀]", "", text)
    text = text.replace("429", "四二九")
    return re.sub(r"\s+", " ", text).strip()


def synth_fish(text: str, out_path: str, api_key: str, model: str, ref_id: str, speed: float) -> None:
    endpoint = "https://api.fish.audio/v1/tts"
    for attempt in range(3):
        payload = {
            "text": clean_text(text),
            "reference_id": ref_id,
            "format": "mp3",
            "prosody": {"speed": speed, "volume": 0},
        }
        req = urllib.request.Request(
            endpoint,
            data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
            method="POST",
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
                "model": model,
                "User-Agent": "HakimiPet/8.0",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=20.0) as resp:
                ct = resp.headers.get("Content-Type", "").lower()
                data = resp.read()
                if "application/json" in ct or len(data) <= 2048:
                    raise RuntimeError(f"Unexpected response ({ct}, {len(data)} bytes)")
                tmp = out_path + ".part"
                with open(tmp, "wb") as f:
                    f.write(data)
                os.replace(tmp, out_path)
                print(f"[OK] {os.path.basename(out_path)} ({len(data) // 1024} KB)")
                return
        except Exception as exc:
            if attempt == 2:
                raise RuntimeError(f"Failed {out_path}: {exc}") from exc
            time.sleep(1.2 * (attempt + 1))


def main() -> None:
    pet_dir = os.path.dirname(os.path.abspath(__file__))
    secrets_path = os.path.join(pet_dir, "config", "secrets.local.json")
    chat_path = os.path.join(pet_dir, "config", "chat.json")
    voices_dir = os.path.join(pet_dir, "voices")
    os.makedirs(voices_dir, exist_ok=True)

    with open(secrets_path, "r", encoding="utf-8") as f:
        secrets = json.load(f)
    api_key = str(secrets.get("fishApiKey") or "").strip()
    if not api_key:
        print("Error: fishApiKey missing in config/secrets.local.json", file=sys.stderr)
        sys.exit(2)

    chat_cfg = {}
    if os.path.exists(chat_path):
        with open(chat_path, "r", encoding="utf-8") as f:
            chat_cfg = json.load(f)
    tts_cfg = chat_cfg.get("tts") or {}
    model = str(tts_cfg.get("fishModel") or DEFAULT_MODEL)
    ref_id = str(tts_cfg.get("fishReferenceId") or DEFAULT_REF_ID)
    speed = float(tts_cfg.get("fishSpeed", DEFAULT_SPEED))

    vt_path = os.path.join(voices_dir, "voice_texts.json")
    voice_texts = {}
    if os.path.exists(vt_path):
        with open(vt_path, "r", encoding="utf-8") as f:
            voice_texts = json.load(f)

    mode = sys.argv[1] if len(sys.argv) > 1 else "--new-only"
    targets = dict(NEW_V8_CLIPS)
    if mode == "--all":
        targets = {**voice_texts, **NEW_V8_CLIPS}

    for fn, txt in targets.items():
        synth_fish(txt, os.path.join(voices_dir, fn), api_key, model, ref_id, speed)
        voice_texts[fn] = txt

    with open(vt_path, "w", encoding="utf-8") as f:
        json.dump(voice_texts, f, ensure_ascii=False, indent=2, sort_keys=True)
    print(f"Done! Updated {len(targets)} Fish Audio ({model}) clips and voice_texts.json.")


if __name__ == "__main__":
    main()
