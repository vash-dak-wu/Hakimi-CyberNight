# Architecture Guide — Hakimi Cyber Night (`v1.0.0`)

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
        ALARM["AlarmEngine.swift<br/>Countdown, Weekly Rules &<br/>3-Stage Escalation State Machine"]
        CHAT["VoiceAndChat.swift<br/>3-Protocol LLM Brain &<br/>On-Demand Speech Recognition"]
        MODELS["ModelsAndAudio.swift<br/>Codable Schemas, SecretsStore (0600),<br/>4-in-1 TTS & Single-Channel Audio"]
    end

    subgraph LocalStorage["Local Config & Isolated Secrets"]
        CFG["behaviors.json / chat.json /<br/>alarms.json / dialogues.json"]
        SECRETS["secrets.local.json (chmod 0600)"]
        VOICES["pet/voices/ (MP3 cache & SFX)"]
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
| `main.swift` | Application lifecycle (`AppDelegate`), borderless floating `NSPanel`, menu bar status item, Antigravity foreground/window tracking, dynamic click-through hit-test polling, theme auto-sync, config hot-reload, and `--verify-v8` self-test harness. |
| `ModelsAndAudio.swift` | All `Codable` config/state models (`BehaviorConfig`, `ChatConfig`, `AlarmStoreData`, `ScheduledAlarmRule`, `PersonaPreset`), `@MainActor ConsoleBridge`, `SecretsStore` (`0600` key isolation), and `HakimiAudioManager` (single-channel non-overlapping audio queue + 4-in-1 TTS synthesis). |
| `AlarmEngine.swift` | Smart Alarm Engine managing manual countdowns, multi-switch weekly `ScheduledAlarmRule` triggers, distraction-away reminders, quiet hours, Antigravity quit/reopen handling, and the 3-stage escalation + verification state machine. |
| `PetView.swift` | CoreGraphics / AppKit 60fps pixel-art sprite renderer (11 articulated poses, smooth tail/ear/blink/TV-channel animations), cyberpunk speech bubble with interactive action buttons, and exact `lastSpriteHitRect` / `lastBubbleHitRect` hit-testing. |
| `VoiceAndChat.swift` | Floating borderless chat input panel (`HakimiChatPanelController`), on-demand macOS `SFSpeechRecognizer` voice dictation (`HakimiVoiceInputManager`), and 3-protocol LLM client (`Gemini`, `OpenAI-compatible`, `Claude`) with local offline fallback brain. |
| `ControlConsoleView.swift` | Minimalist 3-tab SwiftUI Control Console (`Alarms`, `API & Voice`, `Persona & Lines`) with Braun-style flip-clock hero, weekly rule manager, non-clobbering draft testing, and inline undoable dialogue editor. |
| `SnoozePopover.swift` | Theme-matched (`mode` + `world`) floating snooze picker popover anchored cleanly to the speech bubble. |
| `Localization.swift` | Centralized trilingual (`zh`, `en`, `ja`) string table and locale helpers (`speechLocale`, `defaultEdgeVoice`, localized bubble buttons, errors, and starter rule labels). |

---

## Smart Alarm Engine State Machine (`AlarmEngine.swift`)

Every active alarm snapshots its rule parameters (`afterMaxMode`, `provisionalFocusSec`, idle thresholds) at creation time so switching modes never mutates an in-flight alarm.

```mermaid
stateDiagram-v2
    [*] --> scheduled : Countdown or Weekly Rule Trigger
    scheduled --> scheduled : Pre-Reminder (-15m gentle preview)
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
- **Single Recurring Engine**: Weekly `ScheduledAlarmRule` is the sole recurring schedule engine (preventing duplicate triggers), and `"Pause Auto Reminders (Meeting Mode)"` gates both distraction nudges and weekly rules.
- **No Stale Rings After Reopen**: When Antigravity is closed under `silence_and_pause`, active alarms transition cleanly; if Antigravity reopens more than 30 minutes past `triggerAt`, stale alarms archive as `missed_while_ag_closed` instead of ringing unexpectedly.

---

## Security & Secret Isolation (`SecretsStore`)

- **Strict File Separation**: `pet/config/chat.json`, `behaviors.json`, and `alarms.json` contain **zero API keys**. All provider credentials live exclusively in `pet/config/secrets.local.json`.
- **OS-Level Permissions**: `SecretsStore.save()` enforces POSIX `0600` (`rw-------`) on every write so other local accounts cannot read keys.
- **UI Masking & Safe Draft Testing**: `ConsoleBridge` exposes only masked suffixes (`***abcd`) to SwiftUI views. Clicking **Test Connection** or **Preview Voice** invokes `onTestBrainDraft` / `onPreviewTTSDraft` without overwriting saved configs.
- **Sanitized Export**: Exporting configuration strips all secrets and writes a clean `hakimi-sanitized-config.json`.

---

## Click-Through `NSPanel` Hit-Testing (`PetView.swift` + `main.swift`)

Because `HakimiPet.app` renders both the pixel character and a dynamic speech bubble inside a transparent borderless `NSPanel`, naive full-window event handling would swallow desktop clicks in empty transparent sky space.

Hakimi solves this with two coordinated layers:
1. **Exact Geometry Tracking (`PetView.swift`)**: On each render pass, `HakimiPetView` records `lastSpriteHitRect` (tight bounding box around Hakimi's visible pixel sprite) and `lastBubbleHitRect` (drawn `outerRect` of the bubble only while `bubbleFullText != nil && bubbleAlpha > 0.05`, otherwise `.zero`). `isPointInteractive(_:)` and `hitTest(_:)` accept events only inside these two rects or active bubble controls.
2. **Dynamic Panel Pass-Through (`main.swift`)**: The 50ms tracking timer converts `NSEvent.mouseLocation` into `petView` local coordinates and updates `panel.ignoresMouseEvents = !petView.isPointInteractive(localPt)` (while keeping `ignoresMouseEvents = false` during an active drag). Result: 100% native click-through across all transparent regions with zero latency on interactive elements.
