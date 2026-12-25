# Architecture Guide — Hakimi Cyber Night (`v1.0.1`)

**Hakimi Cyber Night** consists of two loosely coupled layers:
1. **Antigravity Theme Plugin** (`plugin.json`, `themes/*.json`, `assets/`): 4 dark 32-bit pixel-art themes (*Showa Clear/Rain* and *Kowloon Clear/Rain*) adhering to Antigravity's native theme schema.
2. **Native macOS Desktop Pet (`HakimiPet.app`)**: Zero-dependency Swift (`AppKit` + `SwiftUI` + `AVFoundation` + `Speech` + `IOKit`) companion application composed of 8 focused source files under `pet/src/`.

---

## System Overview

```mermaid
flowchart TB
    subgraph ThemeLayer["Antigravity Theme Plugin"]
        TJSON["themes/*.json (4 presets)"]
        ASSETS["assets/ (pixel wallpapers & logo)"]
    end

    subgraph PetApp["HakimiPet.app (Zero-Dependency Swift)"]
        MAIN["main.swift<br/>AppDelegate, NSPanel, Menu Bar,<br/>Window Tracking & Wiring"]
        BRIDGE["ConsoleBridge (@MainActor)<br/>ObservableObject State & Callbacks"]
        CONSOLE["ControlConsoleView.swift<br/>3-Tab SwiftUI Console (520x690)"]
        SNOOZE["SnoozePopover.swift<br/>Theme-Aware Snooze Sheet"]
        L10N["Localization.swift<br/>Trilingual Dictionary (zh / en / ja)"]
        PETVIEW["PetView.swift<br/>60fps 11-Pose Renderer,<br/>Speech Bubble & Hit-Test Bounds"]
        ALARM["AlarmEngine.swift<br/>Quick Timers, Weekly/Date Rules &<br/>3-Stage Escalation State Machine"]
        CHAT["VoiceAndChat.swift<br/>8-Provider LLM Dropdown &<br/>Hover Chat / Speech Recognition"]
        MODELS["ModelsAndAudio.swift<br/>Codable Schemas, SecretsStore (0600),<br/>4-in-1 TTS & Dual Voice/SFX Volume"]
    end

    subgraph LocalStorage["Local Config & Isolated Secrets"]
        CFG["behaviors.json / chat.json /<br/>alarms.json / dialogues.json"]
        SECRETS["secrets.local.json (chmod 0600)"]
        VOICES["pet/voices/ (Default 40 Clips, SFX &<br/>personas/&lt;id&gt;/ Isolated Voice Banks)"]
    end

    TJSON -. "read-only theme sync" .-> MAIN
    MAIN <--> BRIDGE
    BRIDGE <--> CONSOLE
    MAIN --> PETVIEW
    MAIN --> SNOOZE
    MAIN <--> ALARM
    MAIN <--> CHAT
    MAIN <--> MODELS
    L10N --> CONSOLE
    L10N --> SNOOZE
    L10N --> PETVIEW
    L10N --> ALARM
    L10N --> CHAT
    L10N --> MAIN
    MODELS <--> CFG
    MODELS <--> SECRETS
    MODELS <--> VOICES
    CHAT --> MODELS
    ALARM --> MODELS
```

---

## The 8 Swift Modules (`pet/src/`)

| File | Responsibility |
| :--- | :--- |
| `main.swift` | Application lifecycle (`AppDelegate`), borderless floating `NSPanel`, menu bar status item, Antigravity foreground/window tracking, hover-to-reveal chat bar orchestration (`~0.1s` reveal / `~0.35s` hide with bridge corridor), dynamic click-through hit-test polling, theme auto-sync, config hot-reload, and `--verify-v8` 42-check self-test harness. |
| `ModelsAndAudio.swift` | All `Codable` config/state models (`BehaviorConfig` with independent `voiceVolume`/`sfxVolume`, `ChatConfig` with 8 `BrainProvider` entries and custom personas, `AlarmStoreData`, `ScheduledAlarmRule` supporting weekly recurrence and `specificDateYMD` calendar dates, `PersonaPreset`), `@MainActor ConsoleBridge`, `SecretsStore` (`0600` key isolation), URL/model-slug security validators, and `HakimiAudioManager` (single-channel non-overlapping playback, dual voice/SFX volume routing, isolated per-persona voice banks under `pet/voices/personas/<id>/`, and 4-in-1 TTS synthesis). |
| `AlarmEngine.swift` | Unified Smart Alarm Engine (schema v3 with orthogonal repeat/check-in knobs where `0` disables) managing Quick Timers (`AlarmModePreset`), dual-mode `ScheduledAlarmRule` triggers (multi-switch weekly recurrence and one-shot calendar dates with unified `1 min – 30 days` pre-reminder), distraction-away reminders, quiet-hours silence, Antigravity quit/reopen handling, and the 3-stage escalation + verification state machine. |
| `PetView.swift` | CoreGraphics / AppKit 60fps pixel-art sprite renderer (11 articulated poses, smooth tail/ear/blink/TV-channel animations), cyberpunk speech bubble with adaptive 2-button (`Got it` / `Snooze…`) or 3-button (`I'm back` / `Snooze…` / `End`) alarm controls, and exact alpha-tight `lastSpriteHitRect` / `lastBubbleHitRect` hit-testing. |
| `VoiceAndChat.swift` | Hover-revealed floating borderless chat input panel (`HakimiChatPanelController`), on-demand macOS `SFSpeechRecognizer` voice dictation (`HakimiVoiceInputManager`), and 8-provider LLM dropdown client (`Gemini`, `DeepSeek`, `Qwen`, `Kimi`, `MiniMax`, `Zhipu GLM`, `OpenAI-compatible`, `Claude` — routed over Gemini native, OpenAI-compatible, and Anthropic Messages APIs) with zero-key local offline fallback brain. |
| `ControlConsoleView.swift` | Minimalist 3-tab SwiftUI Control Console (`Alarms`, `API & Voice`, `Persona & Lines`) with Braun-style flip-clock hero, first-class Quick Timers & weekly/date alarm editor, 8-provider LLM dropdown with non-clobbering draft testing, 1 built-in *Tsundere* persona + unlimited custom personas with isolated voice banks, window-drag-proof native `CalmSliderNSView` sliders, and inline undoable dialogue editor. |
| `SnoozePopover.swift` | Theme-matched (`mode` + `world`) floating snooze picker popover anchored cleanly to the speech bubble. |
| `Localization.swift` | Centralized trilingual (`zh`, `en`, `ja`) string table and locale helpers (`speechLocale`, `defaultEdgeVoice`, localized bubble buttons, errors, and starter rule labels). |

---

## Smart Alarm Engine State Machine (`AlarmEngine.swift`)

Every active alarm snapshots its rule parameters (`afterMaxMode`, `provisionalFocusSec`, idle thresholds) at creation time so switching modes never mutates an in-flight alarm.

```mermaid
stateDiagram-v2
    [*] --> scheduled : Quick Timer or Weekly/Date Rule Trigger
    scheduled --> scheduled : Pre-Reminder (1 min – 30 days)
    scheduled --> ringing : triggerAt reached (Stage 1)
    scheduled --> pausedAgClosed : Antigravity closed (silence_and_pause)

    ringing --> snoozed : User clicks Snooze (+N min)
    snoozed --> ringing : Snooze expires (re-ring)
    ringing --> awaitingFollowup : User ignores Stage 1 / Stage 2
    awaitingFollowup --> ringing : Follow-up interval elapsed (Stage 2 -> Stage 3)

    ringing --> provisionalWorking : User clicks Return to Antigravity
    provisionalWorking --> acknowledged : Focused >= provisionalFocusSec & active
    provisionalWorking --> ringing : Left Antigravity early / idle

    acknowledged --> acknowledged : Optional Surprise Check (+15m)
    ringing --> verifyingStage3 : Stage 3 acknowledged
    verifyingStage3 --> acknowledged : Verified active after 5m
    verifyingStage3 --> ringing : Still distracted -> re-escalate

    pausedAgClosed --> scheduled : Antigravity reopened within 30m
    pausedAgClosed --> missedWhileAgClosed : Antigravity reopened >30m late (archived)

    ringing --> canceled : User clicks Hard Close
    scheduled --> canceled : User cancels alarm
```

Key reliability guarantees:
- **Single Unified Schedule Engine**: `ScheduledAlarmRule` handles both multi-switch weekly recurrence and one-shot calendar dates (`specificDateYMD`) with unified `1 min – 30 days` pre-reminders, preventing duplicate triggers; `"Pause Auto Reminders"` gates both distraction nudges and scheduled rules.
- **Unified Alarm Model & Quiet-Hours Silence**: Redundant alarm-kind splits are unified into orthogonal knobs (setting `Repeat` or `Verify` to `0` turns them off, adapting popups cleanly between 2-button and 3-button layouts). Startup, theme switches, and non-override wake catch-ups stay silent during quiet hours.
- **No Stale Rings After Reopen**: When Antigravity is closed under `silence_and_pause`, active alarms transition cleanly; if Antigravity reopens more than 30 minutes past `triggerAt`, stale alarms archive as `missed_while_ag_closed` instead of ringing unexpectedly.

---

## Security & Secret Isolation (`SecretsStore`)

- **Strict File Separation**: `pet/config/chat.json`, `behaviors.json`, and `alarms.json` contain **zero API keys**. All provider credentials (all 8 LLM providers + Fish Audio / OpenAI TTS) live exclusively in `pet/config/secrets.local.json`.
- **OS-Level Permissions**: `SecretsStore.save()` enforces POSIX `0600` (`rw-------`) on every write so other local accounts cannot read keys.
- **Input & Path Validation**: Custom Base URLs are strictly validated via `isSafeHTTPURL` (`http://` / `https://` only), while model slugs and audio/persona filenames undergo path-traversal checks (`isSafeModelSlug` and `safeFileURL`).
- **UI Masking & Safe Draft Testing**: `ConsoleBridge` exposes only masked suffixes (`***abcd`) to SwiftUI views. Clicking **Test Connection** or **Preview Voice** invokes `onTestBrainDraft` / `onPreviewTTSDraft` without overwriting saved configs.
- **Sanitized Export**: Exporting configuration strips all secrets and writes a clean `hakimi-sanitized-config.json`.

---

## Click-Through `NSPanel` Hit-Testing (`PetView.swift` + `main.swift`)

Because `HakimiPet.app` renders both the pixel character and a dynamic speech bubble inside a transparent borderless `NSPanel`, naive full-window event handling would swallow desktop clicks in empty transparent sky space.

Hakimi solves this with two coordinated layers:
1. **Exact Geometry Tracking (`PetView.swift`)**: On each render pass, `HakimiPetView` caches each sprite's tight alpha bounding box (`normalizedAlphaBounds`) to record `lastSpriteHitRect` (tight bounding box around Hakimi's visible pixel sprite) and `lastBubbleHitRect` (drawn `outerRect` of the bubble only while `bubbleFullText != nil && bubbleAlpha > 0.05`, otherwise `.zero`). `isPointInteractive(_:)` and `hitTest(_:)` accept events only inside these two rects or active bubble controls.
2. **Dynamic Panel Pass-Through & Hover Corridor (`main.swift`)**: The 50ms tracking timer converts `NSEvent.mouseLocation` into `petView` local coordinates and updates `panel.ignoresMouseEvents = !petView.isPointInteractive(localPt)` (while keeping `ignoresMouseEvents = false` during an active drag). The same tracker drives the hover-to-reveal mini chat bar (`~0.1s` show, `~0.35s` hide, vertical bridge corridor between sprite and input bar, and stay-open while typing/recording). Result: 100% native click-through across all transparent regions with zero latency on interactive elements.
