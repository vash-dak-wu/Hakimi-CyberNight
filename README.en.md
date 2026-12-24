# Hakimi Cyber Night

[简体中文](./.github/README.md) | **English** | [日本語](./README.ja.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma%20(Apple%20Silicon%20%26%20Intel)-black.svg)](#quick-start--build-from-source)
[![Swift Zero-Dep](https://img.shields.io/badge/Swift-Zero%20Dependencies-orange.svg)](./ARCHITECTURE.md)

**Hakimi Cyber Night (`hakimi-cyber-night`)** pairs **4 dark 32-bit retro cyberpunk pixel-art themes** for **Antigravity** with a **zero-dependency native macOS 60fps pixel cat-girl desktop pet (`HakimiPet.app`)**.

It combines cozy 1980s Showa & Kowloon nightscapes with a Braun flip-clock smart alarm engine, 8-provider AI voice chat, independent voice/SFX volume controls, and a minimalist trilingual Control Console — **ready out of the box with zero API keys**.

> ⬇️ **Direct macOS Pre-Built Download (v1.0.1 · Universal Apple Silicon & Intel · 15.3 MB)**: [Download `Hakimi-CyberNight-v1.0.1-macOS-Universal.zip`](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip) (unzip → right-click `Install-Hakimi.command` → Open; no Terminal or Xcode required | [All Releases](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases))

---

## Product Showcase Video

https://github.com/user-attachments/assets/8abaaeae-3c4c-4c0b-844d-292478dac63a

> 🎬 **Full-Resolution File**: [Download `docs/hakimi_demo.mp4`](./docs/hakimi_demo.mp4) (1920×1080 1080p · 30fps · 32.5s · City Pop Lo-Fi BGM + real Hakimi voice synced to Scene 3, updated for v1.3.8 with blurred prompt preview)

---

## Multilingual Voice Demo Samples

Preview **Chinese / English / Japanese** voice output before installing (all three clips were synthesized via `Fish Audio s3-pro-free` using Hans's `星小喵` model `c681a1f17b0c41beb5aebda74a945e1b`):

| Language | Audio Sample | Sample Line |
| :--- | :--- | :--- |
| 简体中文 | [Listen `hakimi_demo_zh.mp3`](./docs/audio/hakimi_demo_zh.mp3) | 喂——人类，总算上线啦？才不是特意在这儿等你的呢……尾巴只是自动开机摇起来而已，快过来吧！✨ |
| English | [Listen `hakimi_demo_en.mp3`](./docs/audio/hakimi_demo_en.mp3) | Hey there! Welcome back to Antigravity. I wasn't waiting for you or anything, my tail just started wagging on its own—come on, let's get some coding done! |
| 日本語 | [Listen `hakimi_demo_ja.mp3`](./docs/audio/hakimi_demo_ja.mp3) | おかえりなさい！別にずっと待ってたわけじゃないんだからね、しっぽが勝手に揺れてるだけ！さあ、一緒にコードを書こうよ！ |

---

## Highlights

### 1. Four 32-Bit Retro Cyberpunk Dark Themes (Cross-Platform)
- **Showa Night · Clear (`showa-clear`) / Rain (`showa-rain`)**: Midnight indigo-violet skies and warm rooftop silhouettes engineered for distraction-free dark contrast.
- **Kowloon Night · Clear (`kowloon-clear`) / Rain (`kowloon-rain`)**: Ink-navy rainy atmosphere with subtle architectural neon accents.
- **How to Switch Themes**: Open **Plugins** in Antigravity → select **Hakimi Cyber Night** → pick your desired theme preset. The desktop pet and Control Console automatically sync their palette with your active theme.

### 2. Native macOS 60fps Pixel Desktop Pet (11 Poses + Hover Chat Bar + Tight Click-Through)
- **11 articulated 60fps poses**: sunny chin-rest listening, standing wave, side-lounge leg kick, 3-channel retro mini-TV, rainy edge peek, stretch & yawn, 429 hiss, curled-up nap, starry-eyed beg, hot cocoa sip, and neon Walkman vibe.
- **Hover-to-Reveal Mini Chat Bar**: Hidden by default; moving the pointer onto Hakimi reveals the text input and mic button after ~`0.1s` with zero click or focus steal. Moving away hides it after ~`0.35s` (protected by a vertical bridge corridor and stays open while typing or recording). No hotkey or always-show toggle needed.
- **Strict Bounding-Box Click-Through**: Only Hakimi's visible pixel silhouette and visible speech bubble/buttons intercept mouse events; surrounding transparent areas pass 100% through to underlying windows.
- **Grouped Context & Menu Bar Menu**: `Open Console` / `Alarms…` / `API & Voice…` / `Persona & Lines…` → `Start Quick Timer ▸` (starts immediately) / `Voice Chat` → Poses, Sound, Snap, Follow, Hide → Quit.

### 3. Braun Flip-Clock, Quick Timers & Dual-Mode Smart Alarms
- **Flip-clock hero**: Live countdown, due time, progress rail, and one-click `×` cancel.
- **Quick Timers (first-class card)**: Reusable countdown presets with `+ New Timer`, inline red delete buttons, and one-click **`▶ Start`**.
- **Scheduled Alarms (weekly or specific calendar date)**: Independent multi-switch weekday rules plus one-shot calendar dates, unified **`1 min – 30 days`** pre-reminder, inline delete, and **Pause Auto Reminders**.
- **Unified alarm model + adaptive popup + 7 reaction voices**: No redundant `Return to Work / General` split — set `Repeat` or `Verify` to `0` to turn off. Ringing popups show 2 buttons (`Got it` / `Snooze…`) when checks are off and 3 buttons (`I'm back` / `Snooze…` / `End`) when checks are enabled.
- **Independent Voice & SFX Volume (`0%–100%`) + Quiet-Hours Silence**: Control voice clips/TTS and chimes/alarm loops separately (`0%` mutes audio while keeping bubbles). Startup, theme switches, and non-override wake catch-ups stay silent during quiet hours.

### 4. 8-Provider LLM Dropdown + 4-in-1 TTS + Trilingual Console
- **8-provider LLM dropdown menu**: Native **Gemini** (`gemini-3.5-flash-lite`), **DeepSeek** (`https://api.deepseek.com/v1`), **Qwen** (`https://dashscope.aliyuncs.com/compatible-mode/v1`), **Kimi (Moonshot)** (`https://api.moonshot.cn/v1` · `kimi-k2`), **MiniMax** (`https://api.minimax.io/v1` · `MiniMax-M4`), **Zhipu GLM** (`https://open.bigmodel.cn/api/paas/v4` · `glm-4-flash`), **OpenAI (Compatible)**, and **Claude** — plus zero-key local fallback.
- **4-in-1 TTS Engine**: **Fish Audio**, **OpenAI TTS**, **Edge Neural TTS**, and **macOS `AVSpeechSynthesizer`**.
- **Trilingual (`zh / en / ja`) Console & Native Sliders**: Real-time language switching plus AppKit `CalmSliderNSView` sliders that never drag the Console window.

---

## Platform Compatibility & Launch Behavior (macOS vs Windows)

- **Windows users**: Installing this plugin applies **only the 4 Antigravity themes and wallpapers**. `HakimiPet.app` is a native macOS binary — it **never runs on Windows** and has zero impact on your system.
- **macOS users (14.0 Sonoma+)**: Themes apply immediately; the desktop pet runs automatically **after you run `./scripts/install.sh` once** (which compiles `HakimiPet.app` from source, runs self-tests, and registers a LaunchAgent). Simply switching themes does not launch an uninstalled binary.

---

## Persona Tabs & Full Character Customization

**Tab 3 (Persona)** ships with **1 default built-in persona (*Tsundere*)** matched 1:1 with the 40 bundled offline voice clips. Click **`+ New Persona`** to create **unlimited custom personas** (e.g., Gentle Senior, Study Buddy, Calm Mentor) — rename, edit, or delete custom personas anytime (the default persona is protected from deletion). Write plain-language prompts without manually adding `[mood:...]` tags.

To turn Hakimi into a **completely different character** (e.g., Gentle Senior, Study Buddy, Calm Mentor):
1. **Persona & Isolated Voice Bank (Tab 3)**: Click **`+ New Persona`** — every custom persona starts with a clean **`0`-line isolated voice bank** (`pet/voices/personas/<id>/`). Switching back to *Tsundere* restores all 40 default lines intact; deleting a custom persona prompts for confirmation first.
2. **Voice Preview & Binding (Tab 2)**: Choose a TTS engine (e.g., paste a Fish Audio voice's **Model ID** into Voice ID, or pick OpenAI TTS / Edge / System), click **Preview** to verify the timbre, save, then add lines in Tab 3 and click `▶` to synthesize.
3. **Sprites (`pet/sprites/`)**: Replace the transparent pixel sprite sheets in `pet/sprites/`.

> [!IMPORTANT]
> **Note for English & Japanese Users:**
> The **40 bundled offline demo voice clips** and default system prompt are written in **Simplified Chinese** (using Hans's Fish Audio `星小喵` model). Switching `中文 / EN / 日本語` immediately localizes all UI, bubbles, menus, and speech recognition (`en-US` / `ja-JP` / `zh-CN`). To have Hakimi speak English or Japanese, rewrite the System Prompt and Voice Lines in Tab 3 and click **`▶`**.

---

## Quick Start (Pre-Built Download & Build from Source)

### Option A: One-Click macOS Download (Recommended, No Terminal or Xcode)
Includes a pre-built **Universal Binary (Apple Silicon M1–M4 & Intel)** for `macOS 14.0+`:
1. [Direct download **`Hakimi-CyberNight-v1.0.1-macOS-Universal.zip`** (15.3 MB)](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip) (or browse [GitHub Releases](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/latest)) and unzip it in Finder.
2. **Right-click `Install-Hakimi.command` → Open** (if macOS Gatekeeper warns on an ad-hoc signed open-source app, click **Open** or allow it in *System Settings → Privacy & Security*).
3. Restart or refresh Antigravity → open **Plugins** → select **Hakimi Cyber Night** → click **Apply** on any theme preset. You can safely delete the downloaded zip and extracted folder afterwards.

### Option B: macOS Build from Source (Developers)
1. Clone and run the installer script:
   ```bash
   git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git
   cd Hakimi-CyberNight

   # Links into Antigravity plugins, builds HakimiPet.app, runs 42 self-tests, and starts LaunchAgent
   ./scripts/install.sh
   ```
2. **Activate a Theme in Antigravity**: Restart or refresh Antigravity → open **Plugins** → select **Hakimi Cyber Night** → click **Apply** on any of the 4 theme presets (Showa Clear/Rain or Kowloon Clear/Rain).

### Windows (4 Dark Themes Only)
No shell scripts are needed on Windows. Clone directly into the Antigravity plugins folder, restart Antigravity, then open **Plugins → Hakimi Cyber Night** and apply a theme:
```powershell
git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git "%USERPROFILE%\.gemini\config\plugins\hakimi-cyber-night"
```

> *macOS permission note: Local builds use ad-hoc signing (`Signature=adhoc`), so Microphone & Speech Recognition approval persists permanently for the same binary. macOS only prompts once again after you rebuild `HakimiPet.app` during an upgrade (because its CDHash changes).*

```bash
# Build for host arch / Universal Binary
./scripts/build.sh
HAKIMI_UNIVERSAL=1 ./scripts/build.sh

# Run built-in 42-check verification suite
./pet/HakimiPet.app/Contents/MacOS/HakimiPet --verify-v8
```

---

## API Keys & Zero-Key Offline Mode

Works out of the box with **zero API keys**. To enable cloud chat or neural TTS, enter keys in **Control Console -> API & Voice** (stored locally in `pet/config/secrets.local.json`, readable only by your user):
- **Gemini**: [Google AI Studio](https://aistudio.google.com/apikey)
- **DeepSeek**: [DeepSeek Platform](https://platform.deepseek.com/) (`https://api.deepseek.com/v1`)
- **Qwen**: [Alibaba Cloud DashScope](https://bailian.console.aliyun.com/) (`https://dashscope.aliyuncs.com/compatible-mode/v1`)
- **Kimi (Moonshot)**: [Moonshot Platform](https://platform.moonshot.cn/) (`https://api.moonshot.cn/v1`)
- **MiniMax**: [MiniMax Platform](https://platform.minimax.io/) (`https://api.minimax.io/v1`)
- **Zhipu GLM**: [Zhipu Open Platform](https://open.bigmodel.cn/) (`https://open.bigmodel.cn/api/paas/v4`)
- **OpenAI / Compatible**: [OpenAI Platform](https://platform.openai.com/api-keys)
- **Claude**: [Anthropic Console](https://console.anthropic.com/)
- **Fish Audio**: [Fish Audio](https://fish.audio/)

Template: `pet/config/secrets.example.json`.

---

## Step-by-Step Visual Guide

### Step 1: Desktop Pet Interaction & Hover Chat Bar
![Desktop Pet Interaction and Mini Chat Bar](./docs/images/guide_01_pet_chat.png)
- **① Speech Bubble**: Displays active theme tag, chat replies, alarm nudges, and voice lines in sync.
- **② Sprite Hit-Box**: Hover (~`0.1s`) to reveal the chat bar and move away to hide; click to interact, drag to reposition, while surrounding transparent pixels pass through.
- **③ Message Input**: Type to chat directly (falls back to local mode when no API key is configured).
- **④ Mic / Send / Close**: Start hands-free voice chat with spoken replies, send, or dismiss.

### Step 2: Console Home — Flip-Clock, Quick Timers & Scheduled Alarms (Tab 1)
![Alarms Tab Visual Guide](./docs/images/guide_02_tab1_alarms.png)
- **① Language Switcher**: Instant `中文 / EN / 日本語` UI, menu, and speech recognition switching.
- **② Braun Flip-Clock Hero**: Live countdown, ETA, progress rail, and one-click `×` cancel.
- **③ Quick Timers**: First-class presets with `+ New Timer`, inline delete, and one-click `▶ Start`.
- **④ Scheduled Alarms**: Weekly recurring and one-shot date alarms with inline delete and independent toggles.

### Step 3: Scheduled Alarm & Unified 30-Day Pre-Reminder Editor
![Scheduled Alarm Editor Visual Guide](./docs/images/guide_03_alarm_editor.png)
- **① Schedule Mode**: Switch between weekly recurrence and specific calendar date.
- **② Date & Direct Numeric Ring Time**: Pick the target date/weekdays and type hour `0–23` / minute `0–59` directly with live validation.
- **③ Pre-Reminder**: Unified `1 min – 30 days` direct numeric input (minutes / hours / days).
- **④ Repeat, Check-Ins & Quiet Hours**: Set repeat interval (`0 = Off`), snooze cap (or unlimited), independent check-in toggles, and quiet-hours override.

### Step 4: 8-Provider LLM & 4-in-1 TTS Engine (Tab 2)
![API and Voice Tab Visual Guide](./docs/images/guide_04_tab2_api.png)
- **① Provider Dropdown**: Choose from Gemini, DeepSeek, Qwen, Kimi, MiniMax, Zhipu GLM, OpenAI, or Claude.
- **② Key, Base URL & Model**: Store keys locally (`chmod 600`), customize endpoint, and pick quick model tags.
- **③ Test & Save**: Verify connectivity and latency before saving.
- **④ TTS Engine**: Switch between Fish Audio, OpenAI TTS, Edge Neural, and macOS Speech; adjust model, Voice ID, and speed.

### Step 5: Persona & Isolated Voice Lines (Tab 3)
![Persona and Voice Lines Visual Guide](./docs/images/guide_05_tab3_persona.png)
- **① Persona Picker & New**: Ships with default *Tsundere Cat* plus `+ New Persona` for unlimited isolated custom personas.
- **② System Prompt & Save**: Plain-language prompt editor (default prompt blurred in showcase) with restore/save actions.
- **③ Categories & Add Line**: Filter by All / Greeting / Interaction / Alarm and click `+ New Line`.
- **④ Line Editor & Batch Synth**: Edit, delete, or click `▶` to preview/synthesize; batch-resynthesize modified lines from the bottom bar.

---

## Acknowledgments & License

- **Voice Model Credit**: Special thanks to **Hans** for creating and sharing the [**星小喵 (Xing Xiaomiao)** voice model on Fish Audio](https://fish.audio/m/c681a1f17b0c41beb5aebda74a945e1b/), powering Hakimi's 40 bundled Chinese demo clips and Fish Audio live synthesis.
- **License**: All Swift source code, theme presets, scripts, and docs are licensed under the **[MIT License](./LICENSE)**. Bundled pixel sprites, wallpapers, and demo audio are modular project assets you may freely replace.

## Further Reading

- Architecture: [ARCHITECTURE.md](./ARCHITECTURE.md)
- Antigravity Skill: [skills/hakimi-pet/SKILL.md](./skills/hakimi-pet/SKILL.md)
- Contributing: [CONTRIBUTING.md](./CONTRIBUTING.md)
