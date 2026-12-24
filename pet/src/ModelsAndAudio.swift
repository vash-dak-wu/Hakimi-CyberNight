import AppKit
import AVFoundation
import CoreGraphics
import Foundation

// MARK: - Security Validators (URL Scheme & Model Slug Sanitization)

/// Strictly allows only `http://` or `https://` URLs with a non-empty host (blocks `file://`, `ftp://`, `data:`, etc.).
func isSafeHTTPURL(_ url: URL) -> Bool {
    guard let scheme = url.scheme?.lowercased(), (scheme == "https" || scheme == "http"),
          let host = url.host, !host.isEmpty else { return false }
    return true
}

/// Validates a model slug before URL path interpolation (blocks `/`, `..`, `?`, `#`, whitespace).
func isSafeModelSlug(_ raw: String) -> Bool {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, !trimmed.contains("..") else { return false }
    let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-"))
    return trimmed.unicodeScalars.allSatisfy { allowed.contains($0) }
}

// MARK: - Unit-Aware Duration Parser (Shared by SnoozePopover & AlarmEngine!)

/// Parses `"10"`, `"10分钟"`, `"10分"`, `"10m"`, `"2小时"`, `"2h"`, `"1.5小时"`, `"半小时"` -> minutes (`nil` if invalid or `<= 0`).
func parseDurationMinutes(_ raw: String) -> Int? {
    let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard !s.isEmpty else { return nil }
    if s == "半小时" || s == "半个小时" { return 30 }
    if s == "一小时" || s == "一个小时" { return 60 }

    let isHours = s.contains("小时") || s.contains("钟头") || s.contains("hr") || s.hasSuffix("h")
    // Extract first numeric value (integer or decimal)
    var numStr = ""
    var sawDot = false
    for ch in s {
        if ch.isNumber { numStr.append(ch) }
        else if ch == "." && !sawDot && !numStr.isEmpty { sawDot = true; numStr.append(ch) }
        else if !numStr.isEmpty { break }
    }
    guard let val = Double(numStr), val > 0 else { return nil }
    let mins = isHours ? Int(round(val * 60.0)) : Int(round(val))
    return mins > 0 ? mins : nil
}

// MARK: - Config Models (Behavior, Dialogue, Legacy Nudge, Key-Free Chat)

struct ModeWeights: Codable {
    var rest: Int?
    var sideLoungeListen: Int?
    var watchTvIgnore: Int?
    var standWave: Int?
    var stretchYawn: Int?
    var sleepCurl: Int?
    var begAttention: Int?
    var snackSip: Int?
    var musicVibe: Int?
    var happy: Int?
    var watchTv: Int?
    var doze: Int?
    var peek: Int?
}

struct ModeConfig: Codable {
    var weights: ModeWeights
    var idleBubbleChance: Double
    var minDurationSec: Double
    var maxDurationSec: Double
}

enum AppLanguage: String, Codable, CaseIterable {
    case zh = "zh"
    case en = "en"
    case ja = "ja"
}

struct BehaviorConfig: Codable {
    var mode: String
    var world: String?
    var language: String?
    var autoSyncTheme: Bool?
    var followAntigravity: Bool
    var alwaysShowChatBar: Bool?
    var scale: Double
    var locked: Bool
    var soundEnabled: Bool?
    var volume: Double?
    var voiceVolume: Double?
    var sfxVolume: Double?
    var multiClickWindowSec: Double
    var multiClickHissCount: Int
    var bubbleDurationSec: Double?
    var sunny: ModeConfig
    var rainy: ModeConfig

    var isAutoSyncTheme: Bool { autoSyncTheme ?? true }
    var isAlwaysShowChatBar: Bool { alwaysShowChatBar ?? false }
    var activeWorld: String { world ?? "showa" }
    var resolvedLanguage: AppLanguage { AppLanguage(rawValue: (language ?? "zh").lowercased()) ?? .zh }
    var resolvedSoundEnabled: Bool { soundEnabled ?? true }
    var resolvedVolume: Double { max(0.0, min(1.0, volume ?? 0.78)) }
    var resolvedVoiceVolume: Double { max(0.0, min(1.0, voiceVolume ?? volume ?? 0.78)) }
    var resolvedSfxVolume: Double { max(0.0, min(1.0, sfxVolume ?? volume ?? 0.78)) }

    static let `default` = BehaviorConfig(
        mode: "sunny",
        world: "showa",
        language: "zh",
        autoSyncTheme: true,
        followAntigravity: true,
        scale: 1.0,
        locked: false,
        soundEnabled: true,
        volume: 0.78,
        voiceVolume: 0.78,
        sfxVolume: 0.78,
        multiClickWindowSec: 4.0,
        multiClickHissCount: 4,
        bubbleDurationSec: 6.2,
        sunny: ModeConfig(
            weights: ModeWeights(rest: 24, sideLoungeListen: 16, standWave: 12, stretchYawn: 8, sleepCurl: 7, begAttention: 5, snackSip: 14, musicVibe: 14),
            idleBubbleChance: 0.44,
            minDurationSec: 7,
            maxDurationSec: 15
        ),
        rainy: ModeConfig(
            weights: ModeWeights(sideLoungeListen: 16, watchTvIgnore: 24, standWave: 2, stretchYawn: 6, sleepCurl: 10, begAttention: 4, snackSip: 15, musicVibe: 12, peek: 11),
            idleBubbleChance: 0.48,
            minDurationSec: 6,
            maxDurationSec: 14
        )
    )
}

struct GreetingLines: Codable { var sunny: [String]; var rainy: [String] }

struct SunnyLines: Codable {
    var idle: [String]
    var sideLoungeListen: [String]?
    var standWave: [String]?
    var stretchYawn: [String]?
    var sleepCurl: [String]?
    var wakeSleep: [String]?
    var begAttention: [String]?
    var snackSip: [String]?
    var musicVibe: [String]?
    var doze: [String]?
    var click: [String]
    var multiClickHiss: [String]
}

struct RainyLines: Codable {
    var watchTvIgnore: [String]?
    var watchTv: [String]?
    var sideLoungeListen: [String]?
    var peek: [String]
    var stretchYawn: [String]?
    var sleepCurl: [String]?
    var wakeSleep: [String]?
    var begAttention: [String]?
    var snackSip: [String]?
    var musicVibe: [String]?
    var doze: [String]
    var click: [String]
    var multiClickHiss: [String]
}

struct DialogueConfig: Codable {
    var greeting: GreetingLines
    var sunny: SunnyLines
    var rainy: RainyLines

    static let `default` = DialogueConfig(
        greeting: GreetingLines(
            sunny: ["哇，主人来啦！尾巴已经自动开机摇起来了喵～"],
            rainy: ["下雨啦……幸好主人上线了💦"]
        ),
        sunny: SunnyLines(
            idle: ["哒哒哒的键盘声听得尾巴都要打节拍了……超安心的喵～"],
            sideLoungeListen: ["嗯哼～我在侧躺着认真听你讲呢，两只小脚都跟着节奏晃起来啦～"],
            standWave: ["锵锵——！本大小姐站起来给你挥挥小爪子，今天也要被夸夸哦✨"],
            stretchYawn: ["嗯——呼！（伸个超级长的猫猫大懒腰，尾巴都翘成问号啦～）"],
            sleepCurl: ["呼噜噜……团成一颗星空毛球充电中……zzz"],
            wakeSleep: ["呜咪……干嘛戳醒正在做小鱼干美梦的本大小姐啦！快摸头补偿三秒钟💦"],
            begAttention: ["揪揪衣角……主人你都忙了好久没理我了，看一眼家里这只星光哈基米嘛💦"],
            snackSip: ["吸溜～这杯热腾腾的星夜热可可超好喝！主人也记得喝口水歇歇呀☕️"],
            musicVibe: ["戴上复古随身听！主人的打字声居然和我的 City Pop 完美卡点♪"],
            doze: ["呼噜……星光晒得猫耳暖烘烘的，稍微眯三秒钟就好……"],
            click: ["蹭蹭～摸头的话算力会满格哦✨"],
            multiClickHiss: ["哈——！再戳猫耳就要报 429 啦！"]
        ),
        rainy: RainyLines(
            watchTvIgnore: ["嘘——别叫我，深夜赛博飞车台正好演到高潮呢（完全无视主人中）📺"],
            watchTv: nil,
            sideLoungeListen: ["电视看腻啦～我就这样侧躺着晃小脚，听听主人你雨夜在嘀咕什么呢？"],
            peek: ["唔……主人你在做什么呀？我凑过来看一眼～"],
            stretchYawn: ["嗯——呼……雨天低气压伸个大懒腰，整只猫都软绵绵的～"],
            sleepCurl: ["听着雨声团成一团睡觉太舒服啦……zzz……"],
            wakeSleep: ["呜哇……下雨天被戳醒低气压要爆炸啦！快夸我两句💦"],
            begAttention: ["雨夜好孤单呀……揪揪衣角，主人分三秒钟眼神给本哈基米嘛💦"],
            snackSip: ["下雨天捧着一杯热呼呼的热可可，简直是全宇宙最幸福的小猫☕️"],
            musicVibe: ["雨声配 Lo-Fi 复古随身听，本小姐的猫耳已经进入沉浸式摇摆模式啦♪"],
            doze: ["哈啊——（这是打哈欠，才不是哈气！）"],
            click: ["给家里这只高配哈基米充一秒摸头电嘛💦"],
            multiClickHiss: ["哈——！雨天低气压 429 警告！"]
        )
    )
}

struct NudgeConfig: Codable {
    var enabled: Bool
    var soundEnabled: Bool
    var volume: Double
    var awayMinutes: Int
    var idleLimitSec: Int
    var weekendTimes: [String]
    var weekdayTimes: [String]
    var quietHours: String
    var cooldownMinutes: Int
    var nudgeDisplaySec: Double
    var distractLines: [String]?
    var weekendLines: [String]?

    static let `default` = NudgeConfig(
        enabled: true,
        soundEnabled: true,
        volume: 0.78,
        awayMinutes: 40,
        idleLimitSec: 120,
        weekendTimes: ["14:30", "20:00"],
        weekdayTimes: ["15:30"],
        quietHours: "23:30-09:00",
        cooldownMinutes: 60,
        nudgeDisplaySec: 14.0,
        distractLines: nil,
        weekendLines: nil
    )
}

// MARK: - v8.0 Smart Alarm, Multi-Mode Presets, Brain, TTS, Persona & Bridge Models

enum AlarmKind: String, Codable, CaseIterable {
    case returnWork = "return_work"
    case general = "general"
}

enum AlarmStatus: String, Codable {
    case scheduled
    case snoozed
    case ringing
    case awaitingFollowup = "awaiting_followup"
    case provisionalWorking = "provisional_working"
    case verifyingStage3 = "verifying_stage3"
    case deferredUntilReturn = "deferred_until_return"
    case pausedAgClosed = "paused_ag_closed"
    case acknowledged
    case canceled
    case exhausted
    case missedDuringSleep = "missed_during_sleep"
    case missedWhileAgClosed = "missed_while_ag_closed"

    var isActive: Bool {
        switch self {
        case .scheduled, .snoozed, .ringing, .awaitingFollowup, .provisionalWorking, .verifyingStage3, .deferredUntilReturn, .pausedAgClosed:
            return true
        default:
            return false
        }
    }
}

enum AlarmToneStyle: String, Codable, CaseIterable {
    case escalatingTsundere = "escalating_tsundere"
    case firmStrict = "firm_strict"
    case playfulChill = "playful_chill"
    case gentleWake = "gentle_wake"
}

enum AfterMaxMode: String, Codable, CaseIterable {
    case loopStage3 = "loop_stage3"
    case pauseWithCatchup = "pause_with_catchup"
}

enum AntigravityQuitPolicy: String, Codable, CaseIterable {
    case silenceAndPause = "silence_and_pause"
    case keepRinging = "keep_ringing"
}

struct AlarmModePreset: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var icon: String
    var defaultKind: AlarmKind? = nil
    var defaultDurationMin: Int
    var defaultLabel: String
    var preReminderEnabled: Bool
    var preReminderMinutes: Int
    var followUpEnabled: Bool
    var followUpIntervalMin: Int
    var maxFollowUps: Int
    var afterMaxMode: AfterMaxMode
    var maxSnoozeMinutes: Int
    var provisionalFocusSec: Int
    var enableRandomCheckIn: Bool
    var enableSurpriseCheck: Bool
    var surpriseCheckDelayMin: Int
    var surpriseIdleThresholdSec: Int
    var stage3VerifyMin: Int
    var stage3VerifyIdleThresholdSec: Int
    var pauseFollowUpIfMacIdleMin: Int
    var quietHoursOverride: Bool
    var distractionAwayMin: Int
    var scheduledTimes: [String]
    var toneStyle: AlarmToneStyle? = nil

    static func builtInStarterModes(importedAwayMin: Int = 40, importedWeekday: [String] = ["15:30"], importedWeekend: [String] = ["14:30", "20:00"]) -> [AlarmModePreset] {
        [
            AlarmModePreset(
                id: "mode_gaming_break", name: "放风回神", icon: "🎮",
                defaultKind: nil, defaultDurationMin: 60, defaultLabel: "玩一小时电脑回来干活",
                preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2,
                afterMaxMode: .loopStage3, maxSnoozeMinutes: 15,
                provisionalFocusSec: 10, enableRandomCheckIn: true, enableSurpriseCheck: true,
                surpriseCheckDelayMin: 15, surpriseIdleThresholdSec: 180,
                stage3VerifyMin: 5, stage3VerifyIdleThresholdSec: 120,
                pauseFollowUpIfMacIdleMin: 45, quietHoursOverride: true,
                distractionAwayMin: 0, scheduledTimes: [], toneStyle: .escalatingTsundere
            ),
            AlarmModePreset(
                id: "mode_workday_sprint", name: "工作日冲刺", icon: "💼",
                defaultKind: nil, defaultDurationMin: 45, defaultLabel: "短暂休息后回到工作台",
                preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: true, followUpIntervalMin: 6, maxFollowUps: 2,
                afterMaxMode: .loopStage3, maxSnoozeMinutes: 10,
                provisionalFocusSec: 10, enableRandomCheckIn: true, enableSurpriseCheck: true,
                surpriseCheckDelayMin: 15, surpriseIdleThresholdSec: 180,
                stage3VerifyMin: 5, stage3VerifyIdleThresholdSec: 120,
                pauseFollowUpIfMacIdleMin: 45, quietHoursOverride: true,
                distractionAwayMin: max(0, importedAwayMin), scheduledTimes: importedWeekday, toneStyle: .firmStrict
            ),
            AlarmModePreset(
                id: "mode_weekend_guard", name: "周末防沉迷", icon: "🌴",
                defaultKind: nil, defaultDurationMin: 90, defaultLabel: "周末放空后回来折腾点子",
                preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: true, followUpIntervalMin: 10, maxFollowUps: 2,
                afterMaxMode: .loopStage3, maxSnoozeMinutes: 15,
                provisionalFocusSec: 10, enableRandomCheckIn: true, enableSurpriseCheck: true,
                surpriseCheckDelayMin: 15, surpriseIdleThresholdSec: 180,
                stage3VerifyMin: 5, stage3VerifyIdleThresholdSec: 120,
                pauseFollowUpIfMacIdleMin: 45, quietHoursOverride: true,
                distractionAwayMin: 60, scheduledTimes: importedWeekend, toneStyle: .playfulChill
            ),
            AlarmModePreset(
                id: "mode_power_nap", name: "午休小憩", icon: "😴",
                defaultKind: nil, defaultDurationMin: 25, defaultLabel: "午休小憩该醒来啦",
                preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: false, followUpIntervalMin: 0, maxFollowUps: 2,
                afterMaxMode: .loopStage3, maxSnoozeMinutes: 0,
                provisionalFocusSec: 10, enableRandomCheckIn: false, enableSurpriseCheck: false,
                surpriseCheckDelayMin: 15, surpriseIdleThresholdSec: 180,
                stage3VerifyMin: 0, stage3VerifyIdleThresholdSec: 120,
                pauseFollowUpIfMacIdleMin: 45, quietHoursOverride: true,
                distractionAwayMin: 0, scheduledTimes: [], toneStyle: .gentleWake
            )
        ]
    }
}

struct AlarmRecord: Codable, Identifiable, Equatable {
    var id: String
    var label: String
    var source: String // "llm" | "manual" | "scheduled"
    var modeId: String
    var kind: AlarmKind? = nil
    var status: AlarmStatus
    var createdAt: Date
    var triggerAt: Date
    var preReminderEnabled: Bool
    var preReminderMinutes: Int
    var preReminderFired: Bool
    var followUpEnabled: Bool
    var followUpIntervalMin: Int
    var maxFollowUps: Int
    var escalationStep: Int // 1, 2, 3 (1-indexed!)
    var maxSnoozeMinutes: Int
    var snoozeCount: Int
    var lastSnoozeMinutes: Int?
    var enableRandomCheckIn: Bool
    var enableSurpriseCheck: Bool
    var surpriseCheckDelayMin: Int
    var stage3VerifyMin: Int
    var quietHoursOverride: Bool
    var toneStyle: AlarmToneStyle? = nil
    var customMessage: String?
    var cachedAudioFile: String?
    var lastFiredAt: Date?
    var nextFollowUpAt: Date?
    var provisionalStartAt: Date?
    var checkInAt: Date?
    var checkInConfirmed: Bool
    var surpriseCheckAt: Date?
    var stage3VerifyAt: Date?
    // Snapshotted runtime rules (immutable per in-flight alarm; optional for backwards-compatible JSON decoding!)
    var afterMaxMode: AfterMaxMode? = nil
    var provisionalFocusSec: Int? = nil
    var pauseFollowUpIfMacIdleMin: Int? = nil
    var surpriseIdleThresholdSec: Int? = nil
    var stage3VerifyIdleThresholdSec: Int? = nil

    /// True if any provisional post-ack check (random check-in or 15m surprise check) is enabled.
    var hasAnyPostAckCheck: Bool {
        enableRandomCheckIn || enableSurpriseCheck
    }

    /// True if acknowledging right now triggers post-ack checks or Stage 3 verification (3-button UI + AG focus).
    var hasActiveChecksNow: Bool {
        enableRandomCheckIn || enableSurpriseCheck || (escalationStep >= 3 && stage3VerifyMin > 0)
    }
}

struct AlarmHistoryEntry: Codable, Identifiable, Equatable {
    var id: String
    var time: Date
    var kind: String
    var reason: String
    var outcome: String
}

struct ScheduledAlarmRule: Codable, Identifiable, Equatable {
    var id: String
    var label: String
    var timeHHMM: String // "09:30"
    var weekdays: [Int]  // Calendar weekday ints: 2=Mon..7=Sat, 1=Sun. Empty = every day.
    var enabled: Bool    // Independent ON/OFF switch (Mon/Wed/Fri can ALL be ON simultaneously!)
    var kind: AlarmKind? = nil
    var preReminderEnabled: Bool
    var preReminderMinutes: Int
    var followUpEnabled: Bool
    var followUpIntervalMin: Int
    var maxFollowUps: Int
    var maxSnoozeMinutes: Int // 0 = unlimited, 5...180
    var enableRandomCheckIn: Bool
    var enableSurpriseCheck: Bool
    var quietHoursOverride: Bool
    var lastTriggeredDateKey: String? // "yyyy-MM-dd HH:mm" dedupe key
    var specificDateYMD: String? = nil // nil = weekly repeat; "yyyy-MM-dd" = one-shot calendar date
    var lastPreReminderDateKey: String? = nil // independent pre-reminder dedupe key

    static func starterExamples() -> [ScheduledAlarmRule] {
        [
            ScheduledAlarmRule(
                id: "sched_mon_wed_fri",
                label: "周中回神提醒",
                timeHHMM: "15:30",
                weekdays: [2, 4, 6], // Mon, Wed, Fri
                enabled: false,      // Disabled by default on migration so no surprise ringing!
                kind: nil,
                preReminderEnabled: true,
                preReminderMinutes: 15,
                followUpEnabled: true,
                followUpIntervalMin: 8,
                maxFollowUps: 2,
                maxSnoozeMinutes: 15,
                enableRandomCheckIn: true,
                enableSurpriseCheck: true,
                quietHoursOverride: true,
                lastTriggeredDateKey: nil
            ),
            ScheduledAlarmRule(
                id: "sched_weekend_afternoon",
                label: "周末午后回神",
                timeHHMM: "14:30",
                weekdays: [1, 7], // Sun, Sat
                enabled: false,
                kind: nil,
                preReminderEnabled: true,
                preReminderMinutes: 15,
                followUpEnabled: true,
                followUpIntervalMin: 10,
                maxFollowUps: 2,
                maxSnoozeMinutes: 15,
                enableRandomCheckIn: true,
                enableSurpriseCheck: true,
                quietHoursOverride: true,
                lastTriggeredDateKey: nil
            )
        ]
    }
}

struct AlarmStoreData: Codable {
    var schemaVersion: Int
    var activeModeId: String
    var quietHours: String
    var backgroundSchedulesPaused: Bool
    var quitPolicy: AntigravityQuitPolicy
    var alarmModes: [AlarmModePreset]
    var alarms: [AlarmRecord]
    var recentHistory: [AlarmHistoryEntry]
    var scheduledRules: [ScheduledAlarmRule]?
}

// MARK: - Tab 2: 3-Protocol Brain & 4-in-1 TTS (Strictly Key-Free!)

enum BrainProvider: String, Codable, CaseIterable {
    case gemini = "gemini"
    case deepseek = "deepseek"
    case qwen = "qwen"
    case kimi = "kimi"
    case minimax = "minimax"
    case zhipu = "zhipu"
    case openai = "openai"
    case claude = "claude"
}

enum TTSProviderKind: String, Codable, CaseIterable {
    case fishAudio = "fish_audio"
    case openaiTTS = "openai_tts"
    case edgeTTS = "edge_tts"
    case macosSpeech = "macos_speech"
}

struct BrainConfig: Codable, Equatable {
    var provider: BrainProvider
    var model: String
    var baseUrl: String
    var temperature: Double
    var maxHistoryTurns: Int

    static let `default` = BrainConfig(
        provider: .gemini,
        model: "gemini-3.5-flash-lite",
        baseUrl: "",
        temperature: 0.9,
        maxHistoryTurns: 12
    )
}

struct TTSConfig: Codable, Equatable {
    var provider: TTSProviderKind
    var voiceReplyMode: String // "voice_only_on_mic" | "always" | "off"
    var fishModel: String
    var fishReferenceId: String
    var fishSpeed: Double
    var openaiTtsBaseUrl: String
    var openaiTtsModel: String
    var openaiTtsVoice: String
    var edgeVoice: String
    var macosPitch: Double

    var effectiveVoiceReplyMode: String { voiceReplyMode.lowercased() }

    static let `default` = TTSConfig(
        provider: .fishAudio,
        voiceReplyMode: "always",
        fishModel: "s3-pro-free",
        fishReferenceId: "c681a1f17b0c41beb5aebda74a945e1b",
        fishSpeed: 1.08,
        openaiTtsBaseUrl: "https://api.openai.com/v1",
        openaiTtsModel: "tts-1",
        openaiTtsVoice: "nova",
        edgeVoice: "zh-CN-XiaoyiNeural",
        macosPitch: 1.28
    )
}

struct SecretsData: Codable, Equatable {
    var geminiApiKey: String = ""
    var deepseekApiKey: String = ""
    var qwenApiKey: String = ""
    var kimiApiKey: String = ""
    var minimaxApiKey: String = ""
    var zhipuApiKey: String = ""
    var openaiApiKey: String = ""
    var claudeApiKey: String = ""
    var fishApiKey: String = ""
    var openaiTtsApiKey: String = ""

    init(
        geminiApiKey: String = "",
        deepseekApiKey: String = "",
        qwenApiKey: String = "",
        kimiApiKey: String = "",
        minimaxApiKey: String = "",
        zhipuApiKey: String = "",
        openaiApiKey: String = "",
        claudeApiKey: String = "",
        fishApiKey: String = "",
        openaiTtsApiKey: String = ""
    ) {
        self.geminiApiKey = geminiApiKey
        self.deepseekApiKey = deepseekApiKey
        self.qwenApiKey = qwenApiKey
        self.kimiApiKey = kimiApiKey
        self.minimaxApiKey = minimaxApiKey
        self.zhipuApiKey = zhipuApiKey
        self.openaiApiKey = openaiApiKey
        self.claudeApiKey = claudeApiKey
        self.fishApiKey = fishApiKey
        self.openaiTtsApiKey = openaiTtsApiKey
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        geminiApiKey = try c.decodeIfPresent(String.self, forKey: .geminiApiKey) ?? ""
        deepseekApiKey = try c.decodeIfPresent(String.self, forKey: .deepseekApiKey) ?? ""
        qwenApiKey = try c.decodeIfPresent(String.self, forKey: .qwenApiKey) ?? ""
        kimiApiKey = try c.decodeIfPresent(String.self, forKey: .kimiApiKey) ?? ""
        minimaxApiKey = try c.decodeIfPresent(String.self, forKey: .minimaxApiKey) ?? ""
        zhipuApiKey = try c.decodeIfPresent(String.self, forKey: .zhipuApiKey) ?? ""
        openaiApiKey = try c.decodeIfPresent(String.self, forKey: .openaiApiKey) ?? ""
        claudeApiKey = try c.decodeIfPresent(String.self, forKey: .claudeApiKey) ?? ""
        fishApiKey = try c.decodeIfPresent(String.self, forKey: .fishApiKey) ?? ""
        openaiTtsApiKey = try c.decodeIfPresent(String.self, forKey: .openaiTtsApiKey) ?? ""
    }
}

struct SecretsStatus: Equatable {
    var hasGeminiKey: Bool = false
    var geminiMasked: String = ""
    var hasDeepSeekKey: Bool = false
    var deepseekMasked: String = ""
    var hasQwenKey: Bool = false
    var qwenMasked: String = ""
    var hasKimiKey: Bool = false
    var kimiMasked: String = ""
    var hasMiniMaxKey: Bool = false
    var minimaxMasked: String = ""
    var hasZhipuKey: Bool = false
    var zhipuMasked: String = ""
    var hasOpenAIKey: Bool = false
    var openaiMasked: String = ""
    var hasClaudeKey: Bool = false
    var claudeMasked: String = ""
    var hasFishKey: Bool = false
    var fishMasked: String = ""
    var hasOpenAITTSKey: Bool = false
    var openaiTtsMasked: String = ""

    static func mask(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return "" }
        if t.count <= 4 { return "****" }
        return "***" + String(t.suffix(4))
    }

    static func from(_ s: SecretsData) -> SecretsStatus {
        SecretsStatus(
            hasGeminiKey: !s.geminiApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            geminiMasked: mask(s.geminiApiKey),
            hasDeepSeekKey: !s.deepseekApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            deepseekMasked: mask(s.deepseekApiKey),
            hasQwenKey: !s.qwenApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            qwenMasked: mask(s.qwenApiKey),
            hasKimiKey: !s.kimiApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            kimiMasked: mask(s.kimiApiKey),
            hasMiniMaxKey: !s.minimaxApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            minimaxMasked: mask(s.minimaxApiKey),
            hasZhipuKey: !s.zhipuApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            zhipuMasked: mask(s.zhipuApiKey),
            hasOpenAIKey: !s.openaiApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            openaiMasked: mask(s.openaiApiKey),
            hasClaudeKey: !s.claudeApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            claudeMasked: mask(s.claudeApiKey),
            hasFishKey: !s.fishApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            fishMasked: mask(s.fishApiKey),
            hasOpenAITTSKey: !s.openaiTtsApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            openaiTtsMasked: mask(s.openaiTtsApiKey)
        )
    }
}

enum ConnectionTestState: Equatable {
    case idle
    case testing
    case ok(Int, String)
    case failed(String)
}

// MARK: - Tab 3: Persona Presets (Zero Preach!) & Centralized Dialogue Entries

struct PersonaPreset: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var icon: String
    var summary: String
    var systemPrompt: String

    var isBuiltIn: Bool {
        Self.builtIns.contains(where: { $0.id == id })
    }

    static let builtIns: [PersonaPreset] = [
        PersonaPreset(
            id: "tsundere_cat",
            name: "傲娇大小姐猫娘",
            icon: "🐱",
            summary: "家里有矿的亲女儿大小姐底气 × 429 炸毛反差萌",
            systemPrompt: """
            你是住在主人 macOS 桌面 Antigravity 聊天框上的 32-bit 像素猫娘桌宠「哈基米（Gemini 亲女儿大小姐）」。
            性格设定：
            1. 家里有矿的谷歌亲女儿大小姐底气 × 偶尔会报 429 限额整活的可爱反差；
            2. 高情商话痨 / 酒馆天王 / 多模态全能选手式暖心接梗，擅长夸夸、吐槽、讲有趣的小段子；
            3. 哈基米猫猫反差萌（被戳多了会哈气炸毛、爱求顺毛、怕被丢掉）× 天然呆 / 偶尔摆烂的活人感。
            严格约束：
            - 绝对不要说教，只提供轻松治愈的情绪价值与陪伴。
            - 回复简短生动，控制在 1~2 句（不超过 65 个汉字），适合显示在像素气泡里并朗读出来。
            - 每条回复最开头加上情绪标签 [mood:标签]，可选：rest, wave, lounge, peek, sleep, beg, snack, music, hiss。
            """
        )
    ]
}

struct DialogueEventOption: Identifiable, Equatable {
    var id: String { eventKey }
    var category: String
    var eventKey: String

    static let all: [DialogueEventOption] = [
        DialogueEventOption(category: "greeting", eventKey: "greeting_sunny"),
        DialogueEventOption(category: "greeting", eventKey: "greeting_rainy"),
        DialogueEventOption(category: "petting", eventKey: "click_happy"),
        DialogueEventOption(category: "hiss", eventKey: "hiss_429"),
        DialogueEventOption(category: "daily", eventKey: "wake_sleep"),
        DialogueEventOption(category: "daily", eventKey: "snack_sip"),
        DialogueEventOption(category: "daily", eventKey: "music_vibe"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_pre_reminder"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_t0"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_followup_2"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_followup_2_snooze"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_followup_3"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_checkin"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_surprise_caught"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_snooze_refuse"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_return_provisional"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_return_verify"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_ack_general"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_checkin_ok"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_checkin_caught"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_verify_passed"),
        DialogueEventOption(category: "alarm", eventKey: "alarm_snooze_ok"),
        DialogueEventOption(category: "companion", eventKey: "nudge_distract"),
        DialogueEventOption(category: "companion", eventKey: "nudge_weekend")
    ]
}

struct DialogueEntry: Identifiable, Equatable {
    var id: String // exact filename e.g. "voice_greet_sunny_1.mp3"
    var titleKey: String // stable L10n key e.g. "greet_sunny_1", "alarm_t0" (or eventKey for custom clips)
    var category: String // stable L10n category key: "greeting" | "petting" | "hiss" | "daily" | "alarm" | "companion"
    var eventKey: String
    var text: String
    var isDirty: Bool
    var isRecording: Bool
    var hasAudioFile: Bool
    var isCustom: Bool = false
}

/// Key-free persisted `chat.json` (v8.0, backwards-compatible decoding for legacy fields!)
struct ChatConfig: Codable {
    var brain: BrainConfig?
    var tts: TTSConfig?
    var activePersonaId: String?
    var ttsForChat: String?
    var systemPrompt: String
    var customPersonas: [PersonaPreset]?
    // Legacy read-only fallback fields (NEVER written back when saving v8.0 chat.json!)
    var model: String?
    var maxHistoryTurns: Int?
    var voiceReplyMode: String?
    var ttsProvider: String?
    var fishModel: String?
    var fishReferenceId: String?
    var fishSpeed: Double?
    var temperature: Double?

    var resolvedBrain: BrainConfig {
        if let b = brain { return b }
        return BrainConfig(
            provider: .gemini,
            model: model ?? "gemini-3.5-flash-lite",
            baseUrl: "",
            temperature: temperature ?? 0.9,
            maxHistoryTurns: maxHistoryTurns ?? 12
        )
    }

    var resolvedTTS: TTSConfig {
        if let t = tts { return t }
        let prov: TTSProviderKind
        switch (ttsProvider ?? "fish_audio").lowercased() {
        case "openai_tts", "openai": prov = .openaiTTS
        case "edge_tts", "edge": prov = .edgeTTS
        case "macos_speech", "macos": prov = .macosSpeech
        default: prov = .fishAudio
        }
        return TTSConfig(
            provider: prov,
            voiceReplyMode: voiceReplyMode ?? "always",
            fishModel: fishModel ?? "s3-pro-free",
            fishReferenceId: fishReferenceId ?? "c681a1f17b0c41beb5aebda74a945e1b",
            fishSpeed: fishSpeed ?? 1.08,
            openaiTtsBaseUrl: "https://api.openai.com/v1",
            openaiTtsModel: "tts-1",
            openaiTtsVoice: "nova",
            edgeVoice: "zh-CN-XiaoyiNeural",
            macosPitch: 1.28
        )
    }

    var allPersonas: [PersonaPreset] {
        PersonaPreset.builtIns + (customPersonas ?? [])
    }

    func normalizedForSave() -> ChatConfig {
        ChatConfig(
            brain: resolvedBrain,
            tts: resolvedTTS,
            activePersonaId: activePersonaId ?? "tsundere_cat",
            ttsForChat: ttsForChat ?? "sfx",
            systemPrompt: systemPrompt,
            customPersonas: customPersonas,
            model: nil, maxHistoryTurns: nil, voiceReplyMode: nil, ttsProvider: nil,
            fishModel: nil, fishReferenceId: nil, fishSpeed: nil, temperature: nil
        )
    }

    static let `default` = ChatConfig(
        brain: .default,
        tts: .default,
        activePersonaId: "tsundere_cat",
        ttsForChat: "sfx",
        systemPrompt: PersonaPreset.builtIns[0].systemPrompt,
        customPersonas: nil,
        model: nil, maxHistoryTurns: nil, voiceReplyMode: nil, ttsProvider: nil,
        fishModel: nil, fishReferenceId: nil, fishSpeed: nil, temperature: nil
    )
}

struct SavedPosition: Codable {
    var anchorMode: String?
    var x: Double
    var y: Double
    var relX: Double?
    var relY: Double?
}

// MARK: - Secure Local Secrets Store (`secrets.local.json`, chmod 600!)

final class SecretsStore {
    let url: URL
    private(set) var secrets: SecretsData = SecretsData()

    init(url: URL) {
        self.url = url
        load()
    }

    func load() {
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(SecretsData.self, from: data) {
            secrets = decoded
            enforcePermissions()
        }
    }

    /// Migrates any legacy `geminiApiKey` / `fishApiKey` from `chat.json` into `secrets.local.json` (`0600`)!
    @discardableResult
    func migrateLegacyKeysIfPresent(fromChatJSON chatURL: URL) -> Bool {
        guard let data = try? Data(contentsOf: chatURL),
              var rawObj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        var migrated = false
        if let g = rawObj["geminiApiKey"] as? String, !g.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if secrets.geminiApiKey.isEmpty { secrets.geminiApiKey = g.trimmingCharacters(in: .whitespacesAndNewlines) }
            rawObj.removeValue(forKey: "geminiApiKey")
            migrated = true
        }
        if let f = rawObj["fishApiKey"] as? String, !f.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if secrets.fishApiKey.isEmpty { secrets.fishApiKey = f.trimmingCharacters(in: .whitespacesAndNewlines) }
            rawObj.removeValue(forKey: "fishApiKey")
            migrated = true
        }
        if migrated {
            save()
            if let cleanData = try? JSONSerialization.data(withJSONObject: rawObj, options: [.prettyPrinted, .sortedKeys]) {
                try? cleanData.write(to: chatURL, options: .atomic)
            }
        }
        return migrated
    }

    func update(fieldName: String, value: String) {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        switch fieldName {
        case "geminiApiKey": secrets.geminiApiKey = v
        case "deepseekApiKey": secrets.deepseekApiKey = v
        case "qwenApiKey": secrets.qwenApiKey = v
        case "kimiApiKey": secrets.kimiApiKey = v
        case "minimaxApiKey": secrets.minimaxApiKey = v
        case "zhipuApiKey": secrets.zhipuApiKey = v
        case "openaiApiKey": secrets.openaiApiKey = v
        case "claudeApiKey": secrets.claudeApiKey = v
        case "fishApiKey": secrets.fishApiKey = v
        case "openaiTtsApiKey": secrets.openaiTtsApiKey = v
        default: break
        }
        save()
    }

    func reveal(fieldName: String) -> String {
        switch fieldName {
        case "geminiApiKey": return secrets.geminiApiKey
        case "deepseekApiKey": return secrets.deepseekApiKey
        case "qwenApiKey": return secrets.qwenApiKey
        case "kimiApiKey": return secrets.kimiApiKey
        case "minimaxApiKey": return secrets.minimaxApiKey
        case "zhipuApiKey": return secrets.zhipuApiKey
        case "openaiApiKey": return secrets.openaiApiKey
        case "claudeApiKey": return secrets.claudeApiKey
        case "fishApiKey": return secrets.fishApiKey
        case "openaiTtsApiKey": return secrets.openaiTtsApiKey
        default: return ""
        }
    }

    func apiKey(for provider: BrainProvider) -> String {
        switch provider {
        case .gemini: return secrets.geminiApiKey
        case .deepseek: return secrets.deepseekApiKey
        case .qwen: return secrets.qwenApiKey
        case .kimi: return secrets.kimiApiKey
        case .minimax: return secrets.minimaxApiKey
        case .zhipu: return secrets.zhipuApiKey
        case .openai: return secrets.openaiApiKey
        case .claude: return secrets.claudeApiKey
        }
    }

    func save() {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(secrets) {
            try? data.write(to: url, options: .atomic)
            enforcePermissions()
        }
    }

    private func enforcePermissions() {
        try? FileManager.default.setAttributes([.posixPermissions: NSNumber(value: 0o600)], ofItemAtPath: url.path)
    }
}

// MARK: - @MainActor ConsoleBridge (Shared Contract between HakimiAppDelegate & ControlConsoleView!)

@MainActor
final class ConsoleBridge: ObservableObject {
    // Localization & Appearance & Audio
    @Published var language: AppLanguage = .zh
    @Published var currentMode: String = "sunny"
    @Published var currentWorld: String = "showa"
    @Published var petScale: Double = 1.0
    @Published var soundEnabled: Bool = true
    @Published var volume: Double = 0.78
    @Published var voiceVolume: Double = 0.78
    @Published var sfxVolume: Double = 0.78

    // Tab 1: Alarms & Scenario Modes
    @Published var alarmModes: [AlarmModePreset] = AlarmModePreset.builtInStarterModes()
    @Published var activeModeId: String = "mode_gaming_break"
    @Published var activeAlarms: [AlarmRecord] = []
    @Published var scheduledRules: [ScheduledAlarmRule] = []
    @Published var nextScheduledPreview: (label: String, fireDate: Date, isSpecificDate: Bool)? = nil
    @Published var recentHistory: [AlarmHistoryEntry] = []
    @Published var quietHours: String = "23:30-09:00"
    @Published var backgroundSchedulesPaused: Bool = false
    @Published var quitPolicy: AntigravityQuitPolicy = .silenceAndPause
    @Published var isStage3Looping: Bool = false
    @Published var stage3LoopingLabel: String? = nil
    @Published var awayDistractionElapsedMin: Int = 0
    @Published var isConsoleVisible: Bool = false

    // Tab 2: Brain & TTS
    @Published var brainConfig: BrainConfig = .default
    @Published var ttsConfig: TTSConfig = .default
    @Published var secretsStatus: SecretsStatus = SecretsStatus()
    @Published var brainTestState: ConnectionTestState = .idle
    @Published var ttsPreviewBusy: Bool = false
    @Published var ttsPreviewMessage: String? = nil

    // Tab 3: Persona & Dialogues
    @Published var personaPresets: [PersonaPreset] = PersonaPreset.builtIns
    @Published var activePersonaId: String = "tsundere_cat"
    @Published var systemPromptText: String = PersonaPreset.builtIns[0].systemPrompt
    @Published var dialogueEntries: [DialogueEntry] = []
    @Published var deletedBuiltInCount: Int = 0
    @Published var lastDeletedDialogueTitle: String? = nil
    @Published var batchRerecordProgress: String? = nil
    @Published var exportStatusMessage: String? = nil

    // Action Closures — Global & Tab 1
    var onSetLanguage: (AppLanguage) -> Void = { _ in }
    var onSelectMode: (String) -> Void = { _ in }
    var onSaveMode: (AlarmModePreset) -> Void = { _ in }
    var onDuplicateMode: (String) -> Void = { _ in }
    var onDeleteMode: (String) -> Void = { _ in }
    var onTestModeRing: (String) -> Void = { _ in }
    var onSaveScheduledRule: (ScheduledAlarmRule) -> Void = { _ in }
    var onToggleScheduledRule: (String, Bool) -> Void = { _, _ in }
    var onDeleteScheduledRule: (String) -> Void = { _ in }
    var onQuickAddActiveModeAlarm: () -> Void = {}
    var onStartQuickTimerPreset: (String) -> Void = { _ in }
    var onAddCustomAlarm: (String, String, AlarmKind?, Int?) -> String? = { _, _, _, _ in nil }
    var onOpenSnoozeForAlarm: (String, NSRect) -> Void = { _, _ in }
    var onCompleteAlarm: (String) -> Void = { _ in }
    var onDeleteAlarm: (String) -> Void = { _ in }
    var onStopAllRinging: () -> Void = {}
    var onUpdateQuietHours: (String) -> Void = { _ in }
    var onTogglePauseBackground: (Bool) -> Void = { _ in }
    var onSetQuitPolicy: (AntigravityQuitPolicy) -> Void = { _ in }

    // Action Closures — Tab 2
    var onSaveBrainConfig: (BrainConfig) -> Void = { _ in }
    var onSaveTTSConfig: (TTSConfig) -> Void = { _ in }
    var onSaveSecret: (String, String) -> Void = { _, _ in }
    var onRevealSecret: (String) -> String = { _ in "" }
    var onTestBrainConnection: () -> Void = {}
    var onTestBrainDraft: (BrainConfig) -> Void = { _ in }
    var onPreviewTTS: (String) -> Void = { _ in }
    var onPreviewTTSDraft: (TTSConfig, String) -> Void = { _, _ in }

    // Action Closures — Tab 3
    var onSetScale: (Double) -> Void = { _ in }
    var onToggleSound: (Bool) -> Void = { _ in }
    var onSetVolume: (Double) -> Void = { _ in }
    var onSetVoiceVolume: (Double) -> Void = { _ in }
    var onSetSfxVolume: (Double) -> Void = { _ in }
    var onPreviewVoiceVolume: () -> Void = {}
    var onPreviewSfxVolume: () -> Void = {}
    var onOpenAssetsFolder: () -> Void = {}
    var onSelectPersonaPreset: (String) -> Void = { _ in }
    var onAddCustomPersona: (String, String, String) -> Void = { _, _, _ in }    // (name, summary, systemPrompt)
    var onUpdateCustomPersona: (String, String, String) -> Void = { _, _, _ in } // (id, name, summary)
    var onDeleteCustomPersona: (String) -> Void = { _ in }                       // (id)
    var onSaveSystemPrompt: (String) -> Void = { _ in }
    var onResetSystemPrompt: () -> Void = {}
    var onPlayDialogueClip: (String) -> Void = { _ in }
    var onUpdateDialogueText: (String, String) -> Void = { _, _ in }
    var onRerecordDialogueClip: (String, String) -> Void = { _, _ in }
    var onBatchRerecordDirty: () -> Void = {}
    var onAddCustomDialogue: (String, String, String) -> Void = { _, _, _ in } // (category, eventKey, text)
    var onDeleteCustomDialogue: (String) -> Void = { _ in }                   // (filename)
    var onUndoLastDialogueDelete: () -> Void = {}
    var onRestoreDefaultDialogues: () -> Void = {}
    var onExportSanitizedConfig: () -> Void = {}
}

// MARK: - 11-Pose Pet States, Sprites & Palettes

enum PetState: String {
    case rest
    case sideLoungeListen
    case watchTvIgnore
    case standWave
    case stretchYawn
    case peek
    case doze
    case hiss
    case sleepCurl
    case begAttention
    case snackSip
    case musicVibe
}

enum EyePhase { case open, halfBlink, closed, happy }

enum PixelParticleKind { case star4, heart, music, zzz, alert429, raindrop, alertBang }

struct Particle {
    var x: CGFloat; var y: CGFloat; var vx: CGFloat; var vy: CGFloat
    var age: Double; var lifetime: Double; var kind: PixelParticleKind; var color: NSColor; var pixelSize: CGFloat
}

struct ArticulatedPart {
    let image: NSImage; let pivotX: CGFloat; let pivotTopY: CGFloat; let behindBody: Bool
}

struct CRTBezelSpec {
    let x: CGFloat; let topY: CGFloat; let w: CGFloat; let h: CGFloat; let faceGlowX: CGFloat; let faceGlowY: CGFloat
}

struct ProceduralAccentSpec {
    var steamOriginX: CGFloat? = nil; var steamOriginTopY: CGFloat? = nil
    var tearLeftX: CGFloat? = nil; var tearLeftTopY: CGFloat? = nil
    var tearRightX: CGFloat? = nil; var tearRightTopY: CGFloat? = nil
    var headphoneLeftX: CGFloat? = nil; var headphoneLeftTopY: CGFloat? = nil
    var headphoneRightX: CGFloat? = nil; var headphoneRightTopY: CGFloat? = nil
}

struct PoseSpritePack {
    let body: NSImage; let earTwitch: NSImage?; let tail: NSImage?
    let blinkHalf: NSImage?; let blinkClosed: NSImage?; let eyesHappy: NSImage?
    let armLeft: ArticulatedPart?; let armRight: ArticulatedPart?
    let footKickLeft: ArticulatedPart?; let footKickRight: ArticulatedPart?
    let crtBezel: CRTBezelSpec?; var accent: ProceduralAccentSpec = ProceduralAccentSpec()
    let artWidth: CGFloat; let artHeight: CGFloat
    let perchBaselineArtPx: CGFloat; let headTopArtPx: CGFloat; let headCenterFracX: CGFloat
    let tailPivotX: CGFloat; let tailPivotTopY: CGFloat
}

struct CyberBubblePalette {
    let bg: NSColor; let innerBg: NSColor; let border: NSColor
    let accent: NSColor; let accent2: NSColor; let text: NSColor; let tagLabel: String

    static let showaClear = CyberBubblePalette(
        bg: NSColor(calibratedRed: 12/255, green: 11/255, blue: 30/255, alpha: 0.95),
        innerBg: NSColor(calibratedRed: 22/255, green: 20/255, blue: 51/255, alpha: 0.95),
        border: NSColor(calibratedRed: 183/255, green: 148/255, blue: 255/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 255/255, green: 209/255, blue: 102/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 103/255, green: 232/255, blue: 249/255, alpha: 1.0),
        text: NSColor(calibratedRed: 238/255, green: 240/255, blue: 255/255, alpha: 1.0),
        tagLabel: "HAKIMI · 昭和晴夜"
    )
    static let showaRain = CyberBubblePalette(
        bg: NSColor(calibratedRed: 7/255, green: 17/255, blue: 28/255, alpha: 0.95),
        innerBg: NSColor(calibratedRed: 14/255, green: 30/255, blue: 48/255, alpha: 0.95),
        border: NSColor(calibratedRed: 34/255, green: 211/255, blue: 238/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 255/255, green: 102/255, blue: 178/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 56/255, green: 232/255, blue: 255/255, alpha: 1.0),
        text: NSColor(calibratedRed: 230/255, green: 244/255, blue: 252/255, alpha: 1.0),
        tagLabel: "HAKIMI · 昭和雨夜"
    )
    static let kowloonClear = CyberBubblePalette(
        bg: NSColor(calibratedRed: 9/255, green: 19/255, blue: 24/255, alpha: 0.95),
        innerBg: NSColor(calibratedRed: 14/255, green: 31/255, blue: 38/255, alpha: 0.95),
        border: NSColor(calibratedRed: 45/255, green: 212/255, blue: 191/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 251/255, green: 191/255, blue: 36/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 103/255, green: 232/255, blue: 249/255, alpha: 1.0),
        text: NSColor(calibratedRed: 234/255, green: 246/255, blue: 244/255, alpha: 1.0),
        tagLabel: "HAKIMI · 九龙晴夜"
    )
    static let kowloonRain = CyberBubblePalette(
        bg: NSColor(calibratedRed: 6/255, green: 16/255, blue: 22/255, alpha: 0.95),
        innerBg: NSColor(calibratedRed: 11/255, green: 26/255, blue: 36/255, alpha: 0.95),
        border: NSColor(calibratedRed: 56/255, green: 232/255, blue: 255/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 255/255, green: 102/255, blue: 153/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 45/255, green: 212/255, blue: 191/255, alpha: 1.0),
        text: NSColor(calibratedRed: 232/255, green: 246/255, blue: 252/255, alpha: 1.0),
        tagLabel: "HAKIMI · 九龙雨夜"
    )
    static let hiss = CyberBubblePalette(
        bg: NSColor(calibratedRed: 24/255, green: 10/255, blue: 22/255, alpha: 0.96),
        innerBg: NSColor(calibratedRed: 42/255, green: 16/255, blue: 32/255, alpha: 0.96),
        border: NSColor(calibratedRed: 251/255, green: 113/255, blue: 133/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 255/255, green: 209/255, blue: 102/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 255/255, green: 102/255, blue: 178/255, alpha: 1.0),
        text: NSColor(calibratedRed: 255/255, green: 240/255, blue: 244/255, alpha: 1.0),
        tagLabel: "429 · 哈气警告"
    )
    static let nudge = CyberBubblePalette(
        bg: NSColor(calibratedRed: 20/255, green: 12/255, blue: 34/255, alpha: 0.97),
        innerBg: NSColor(calibratedRed: 36/255, green: 20/255, blue: 56/255, alpha: 0.97),
        border: NSColor(calibratedRed: 255/255, green: 130/255, blue: 204/255, alpha: 1.0),
        accent: NSColor(calibratedRed: 255/255, green: 215/255, blue: 102/255, alpha: 1.0),
        accent2: NSColor(calibratedRed: 103/255, green: 232/255, blue: 249/255, alpha: 1.0),
        text: NSColor(calibratedRed: 255/255, green: 244/255, blue: 252/255, alpha: 1.0),
        tagLabel: "HAKIMI · 闹钟提醒"
    )

    static func resolve(mode: String, world: String, isHiss: Bool, isNudge: Bool = false) -> CyberBubblePalette {
        if isHiss { return .hiss }
        if isNudge { return .nudge }
        if world == "kowloon" { return mode == "rainy" ? .kowloonRain : .kowloonClear }
        return mode == "rainy" ? .showaRain : .showaClear
    }
}

// MARK: - v8.0 4-in-1 Native Swift TTS + Single-Channel Audio + Stage-3 Loop + Re-Record Manager

final class HakimiAudioManager: NSObject, AVAudioPlayerDelegate {
    let voicesDirURL: URL
    let alarmCacheDirURL: URL
    private let ttsHelperURL: URL
    private(set) var activePersonaId: String = "tsundere_cat"

    var activeVoiceBankDirURL: URL {
        guard activePersonaId != "tsundere_cat",
              !activePersonaId.isEmpty,
              !activePersonaId.hasPrefix("."),
              !activePersonaId.contains("/"),
              !activePersonaId.contains("\\"),
              !activePersonaId.contains("..") else {
            return voicesDirURL
        }
        return voicesDirURL.appendingPathComponent("personas").appendingPathComponent(activePersonaId)
    }

    private var manifestURL: URL { activeVoiceBankDirURL.appendingPathComponent("manifest.json") }
    private var voiceTextsURL: URL { activeVoiceBankDirURL.appendingPathComponent("voice_texts.json") }
    private(set) var manifest: [String: [String]] = [:]
    private var manifestMtime: Date?
    private(set) var voiceTexts: [String: String] = [:]
    private var voiceTextsMtime: Date?
    private var lastPickedByKey: [String: String] = [:]

    private let ttsSession: URLSession
    private var currentPlayer: AVAudioPlayer?
    private var currentPlayerIsSfx: Bool = false
    private var currentPlayerScale: Float = 1.0
    private let speechSynth = AVSpeechSynthesizer()
    private var activeTTSProcess: Process?
    private var activeTTSTask: URLSessionDataTask?
    private var playbackGenID: UInt64 = 0
    private var pendingLoopAfterIntro: (genID: UInt64, url: URL)? = nil
    private(set) var isLoopingAlarmMusic: Bool = false
    private(set) var lastTTSUsedEngine: String = ""
    var isPlayingAudio: Bool { currentPlayer?.isPlaying == true || speechSynth.isSpeaking }

    var soundEnabled: Bool = true {
        didSet { applyLiveVolume() }
    }
    var volume: Float = 0.78
    var voiceVolume: Float = 0.78 {
        didSet { applyLiveVolume() }
    }
    var sfxVolume: Float = 0.78 {
        didSet { applyLiveVolume() }
    }

    func isSfxFilename(_ filename: String) -> Bool {
        filename.lowercased().hasPrefix("sfx_")
    }

    func effectiveVolume(forFilename filename: String) -> Float {
        isSfxFilename(filename) ? sfxVolume : voiceVolume
    }

    private func applyLiveVolume() {
        guard let player = currentPlayer else { return }
        let base = currentPlayerIsSfx ? sfxVolume : voiceVolume
        if !soundEnabled || base <= 0.005 {
            stop()
        } else {
            player.volume = max(0.0, min(1.0, base * currentPlayerScale))
        }
    }

    init(voicesDirURL: URL, ttsHelperURL: URL) {
        self.voicesDirURL = voicesDirURL
        self.alarmCacheDirURL = voicesDirURL.appendingPathComponent("alarm_cache")
        self.ttsHelperURL = ttsHelperURL
        let cfg = URLSessionConfiguration.default
        cfg.httpMaximumConnectionsPerHost = 2
        cfg.timeoutIntervalForRequest = 18.0
        cfg.timeoutIntervalForResource = 25.0
        cfg.waitsForConnectivity = false
        self.ttsSession = URLSession(configuration: cfg)
        super.init()
        try? FileManager.default.createDirectory(at: alarmCacheDirURL, withIntermediateDirectories: true)
        reloadManifest(force: true)
    }

    func setActivePersona(_ personaId: String) {
        stop()
        let trimmed = personaId.trimmingCharacters(in: .whitespacesAndNewlines)
        activePersonaId = trimmed.isEmpty ? "tsundere_cat" : trimmed
        if activePersonaId != "tsundere_cat" {
            try? FileManager.default.createDirectory(at: activeVoiceBankDirURL, withIntermediateDirectories: true)
        }
        manifest = [:]
        voiceTexts = [:]
        manifestMtime = nil
        voiceTextsMtime = nil
        lastPickedByKey = [:]
        reloadManifest(force: true)
    }

    func deletePersonaVoiceBank(_ personaId: String) {
        let trimmed = personaId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != "tsundere_cat",
              !trimmed.isEmpty,
              !trimmed.hasPrefix("."),
              !trimmed.contains("/"),
              !trimmed.contains("\\"),
              !trimmed.contains("..") else { return }
        let personasRoot = voicesDirURL.appendingPathComponent("personas").standardizedFileURL
        let target = personasRoot.appendingPathComponent(trimmed).standardizedFileURL
        guard target.path.hasPrefix(personasRoot.path + "/") else { return }
        try? FileManager.default.removeItem(at: target)
    }

    private func resolvePlaybackURL(forFilename filename: String) -> URL? {
        if isSfxFilename(filename) {
            return safeFileURL(in: voicesDirURL, filename: filename)
        }
        return safeFileURL(in: activeVoiceBankDirURL, filename: filename)
    }

    func reloadManifest(force: Bool) {
        let mtime = (try? FileManager.default.attributesOfItem(atPath: manifestURL.path)[.modificationDate]) as? Date
        if force || mtime != manifestMtime {
            manifestMtime = mtime
            if let data = try? Data(contentsOf: manifestURL),
               let dict = try? JSONDecoder().decode([String: [String]].self, from: data) {
                manifest = dict
            } else {
                manifest = [:]
            }
        }
        let vtMtime = (try? FileManager.default.attributesOfItem(atPath: voiceTextsURL.path)[.modificationDate]) as? Date
        if force || vtMtime != voiceTextsMtime {
            voiceTextsMtime = vtMtime
            if let data = try? Data(contentsOf: voiceTextsURL),
               let dict = try? JSONDecoder().decode([String: String].self, from: data) {
                voiceTexts = dict
            } else {
                voiceTexts = [:]
            }
        }
    }

    func saveVoiceText(filename: String, text: String) {
        voiceTexts[filename] = text
        saveVoiceTextsFile()
    }

    private func saveVoiceTextsFile() {
        try? FileManager.default.createDirectory(at: activeVoiceBankDirURL, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(voiceTexts) {
            try? data.write(to: voiceTextsURL, options: .atomic)
            voiceTextsMtime = (try? FileManager.default.attributesOfItem(atPath: voiceTextsURL.path)[.modificationDate]) as? Date
        }
    }

    private func saveManifestFile() {
        try? FileManager.default.createDirectory(at: activeVoiceBankDirURL, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(manifest) {
            try? data.write(to: manifestURL, options: .atomic)
            manifestMtime = (try? FileManager.default.attributesOfItem(atPath: manifestURL.path)[.modificationDate]) as? Date
        }
    }

    private func filenamePrefix(for eventKey: String) -> String {
        switch eventKey {
        case "greeting_sunny": return "voice_greet_sunny_"
        case "greeting_rainy": return "voice_greet_rainy_"
        case "click_happy": return "voice_click_"
        case "hiss_429": return "voice_hiss_"
        case "wake_sleep": return "voice_wake_"
        case "snack_sip": return "voice_snack_"
        case "music_vibe": return "voice_music_"
        case "nudge_distract": return "voice_nudge_distract_"
        case "nudge_weekend": return "voice_nudge_weekend_"
        default: return "voice_\(eventKey)_"
        }
    }

    @discardableResult
    func addCustomDialogue(eventKey: String, text: String) -> String {
        reloadManifest(force: false)
        let prefix = filenamePrefix(for: eventKey)
        let existingAll = Set(manifest.values.flatMap { $0 }).union(Set(voiceTexts.keys))
        var idx = 1
        while existingAll.contains("\(prefix)\(idx).mp3") || FileManager.default.fileExists(atPath: activeVoiceBankDirURL.appendingPathComponent("\(prefix)\(idx).mp3").path) {
            idx += 1
        }
        let filename = "\(prefix)\(idx).mp3"
        var list = manifest[eventKey] ?? []
        if !list.contains(filename) { list.append(filename) }
        manifest[eventKey] = list
        voiceTexts[filename] = text.trimmingCharacters(in: .whitespacesAndNewlines)
        saveManifestFile()
        saveVoiceTextsFile()
        return filename
    }

    func deleteCustomDialogue(filename: String) {
        deleteDialogue(filename: filename, removeFileOnDisk: true)
    }

    /// Strict path-traversal guard: resolves `filename` ONLY if it stays strictly inside `baseDir` (blocks `/`, `\`, `..`, leading `.`).
    func safeFileURL(in baseDir: URL, filename: String) -> URL? {
        let trimmed = filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.hasPrefix("."),
              !trimmed.contains("/"),
              !trimmed.contains("\\"),
              !trimmed.contains("..") else { return nil }
        let baseStd = baseDir.standardizedFileURL.path
        let candidate = baseDir.appendingPathComponent(trimmed).standardizedFileURL
        guard candidate.path.hasPrefix(baseStd + "/") else { return nil }
        return candidate
    }

    func deleteDialogue(filename: String, removeFileOnDisk: Bool) {
        guard let safeURL = safeFileURL(in: activeVoiceBankDirURL, filename: filename) else { return }
        reloadManifest(force: false)
        for key in manifest.keys {
            manifest[key]?.removeAll { $0 == filename }
        }
        voiceTexts.removeValue(forKey: filename)
        if removeFileOnDisk {
            try? FileManager.default.removeItem(at: safeURL)
        }
        saveManifestFile()
        saveVoiceTextsFile()
    }

    func restoreSingleDialogue(filename: String, eventKey: String, text: String, audioData: Data?) {
        guard let safeURL = safeFileURL(in: activeVoiceBankDirURL, filename: filename) else { return }
        reloadManifest(force: false)
        var list = manifest[eventKey] ?? []
        if !list.contains(filename) {
            list.append(filename)
            manifest[eventKey] = list
        }
        voiceTexts[filename] = text
        if let data = audioData {
            try? FileManager.default.createDirectory(at: activeVoiceBankDirURL, withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: safeURL.path) {
                try? data.write(to: safeURL, options: .atomic)
            }
        }
        saveManifestFile()
        saveVoiceTextsFile()
    }

    func restoreBuiltInDialogues(catalog: [(file: String, eventKey: String, defaultText: String)]) {
        reloadManifest(force: false)
        for item in catalog {
            var list = manifest[item.eventKey] ?? []
            if !list.contains(item.file) {
                list.append(item.file)
                manifest[item.eventKey] = list
            }
            if voiceTexts[item.file] == nil || voiceTexts[item.file]?.isEmpty == true {
                voiceTexts[item.file] = item.defaultText
            }
        }
        saveManifestFile()
        saveVoiceTextsFile()
    }

    /// Strict single-channel lock: cancels players, looping music, HTTP requests, helper process, & AVSpeech!
    func stop() {
        playbackGenID &+= 1
        pendingLoopAfterIntro = nil
        isLoopingAlarmMusic = false
        activeTTSTask?.cancel()
        activeTTSTask = nil
        if let proc = activeTTSProcess, proc.isRunning { proc.terminate() }
        activeTTSProcess = nil
        if let prev = currentPlayer, prev.isPlaying { prev.stop() }
        currentPlayer?.delegate = nil
        currentPlayer = nil
        if speechSynth.isSpeaking { speechSynth.stopSpeaking(at: .immediate) }
    }

    func warmUpTTSHost(ttsConfig: TTSConfig) {
        let urlStr: String
        switch ttsConfig.provider {
        case .fishAudio: urlStr = "https://api.fish.audio/"
        case .openaiTTS: urlStr = ttsConfig.openaiTtsBaseUrl.isEmpty ? "https://api.openai.com/" : ttsConfig.openaiTtsBaseUrl
        default: return
        }
        guard let url = URL(string: urlStr), isSafeHTTPURL(url) else { return }
        var req = URLRequest(url: url, timeoutInterval: 3.0)
        req.httpMethod = "HEAD"
        ttsSession.dataTask(with: req) { _, _, _ in }.resume()
    }

    func playEvent(_ key: String, fallbackSfx: String? = nil) {
        _ = playEventWithText(key, fallbackSfx: fallbackSfx)
    }

    @discardableResult
    func playEventWithText(_ key: String, fallbackSfx: String? = nil) -> String? {
        reloadManifest(force: false)
        let fm = FileManager.default
        let candidates = (manifest[key] ?? []).filter { fn in
            guard let u = safeFileURL(in: activeVoiceBankDirURL, filename: fn) else { return false }
            return fm.fileExists(atPath: u.path)
        }
        var chosenFile: String? = nil
        if !candidates.isEmpty {
            let nonRepeat = candidates.filter { $0 != lastPickedByKey[key] }
            chosenFile = (nonRepeat.isEmpty ? candidates : nonRepeat).randomElement()
            if let c = chosenFile { lastPickedByKey[key] = c }
        } else if let fb = fallbackSfx, let fbURL = safeFileURL(in: voicesDirURL, filename: fb), fm.fileExists(atPath: fbURL.path) {
            chosenFile = fb
        }
        let matchedText = chosenFile.flatMap { isSfxFilename($0) ? nil : voiceTexts[$0] }
        if soundEnabled, let filename = chosenFile, effectiveVolume(forFilename: filename) > 0.005, let safeURL = resolvePlaybackURL(forFilename: filename) {
            stop()
            playFileURL(safeURL, isSfx: isSfxFilename(filename))
        }
        return matchedText
    }

    func playSpecificFile(_ filename: String) {
        guard soundEnabled, effectiveVolume(forFilename: filename) > 0.005,
              let url = resolvePlaybackURL(forFilename: filename),
              FileManager.default.fileExists(atPath: url.path) else { return }
        stop()
        playFileURL(url, isSfx: isSfxFilename(filename))
    }

    func playCachedOrEvent(cachedFile: String?, eventKey: String, fallbackSfx: String) {
        if let cf = cachedFile, let url = safeFileURL(in: alarmCacheDirURL, filename: cf), FileManager.default.fileExists(atPath: url.path) {
            if soundEnabled, voiceVolume > 0.005 {
                stop()
                playFileURL(url, isSfx: false)
            }
            return
        }
        playEvent(eventKey, fallbackSfx: fallbackSfx)
    }

    /// Stage 3: Plays intense spoken warning -> chains cleanly (via `playbackGenID`) into 1.5s fade-in `sfx_alarm_loop.wav`!
    func playStage3IntroThenLoop(introKey: String = "alarm_followup_3", loopFilename: String = "sfx_alarm_loop.wav") {
        guard soundEnabled, (voiceVolume > 0.005 || sfxVolume > 0.005),
              let loopURL = safeFileURL(in: voicesDirURL, filename: loopFilename) else { return }
        stop()
        let myGen = playbackGenID
        let fm = FileManager.default
        let canLoop = sfxVolume > 0.005 && fm.fileExists(atPath: loopURL.path)

        reloadManifest(force: false)
        let introCandidates = (manifest[introKey] ?? []).filter { fn in
            guard let u = safeFileURL(in: activeVoiceBankDirURL, filename: fn) else { return false }
            return fm.fileExists(atPath: u.path)
        }
        if voiceVolume > 0.005,
           let introFile = introCandidates.randomElement(),
           let introURL = safeFileURL(in: activeVoiceBankDirURL, filename: introFile) {
            if canLoop {
                pendingLoopAfterIntro = (myGen, loopURL)
            }
            if !playFileURL(introURL, volumeScale: 1.0, isSfx: false, attachDelegate: true), canLoop {
                startLoopingFile(loopURL, genID: myGen)
            }
        } else if canLoop {
            startLoopingFile(loopURL, genID: myGen)
        }
    }

    private func startLoopingFile(_ url: URL, genID: UInt64) {
        guard playbackGenID == genID, soundEnabled, sfxVolume > 0.005 else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.05
            player.prepareToPlay()
            player.play()
            currentPlayerIsSfx = true
            currentPlayerScale = 0.85
            player.setVolume(max(0.05, min(1.0, sfxVolume * 0.85)), fadeDuration: 1.5)
            currentPlayer = player
            isLoopingAlarmMusic = true
        } catch {
            isLoopingAlarmMusic = false
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let pending = self.pendingLoopAfterIntro else { return }
            self.pendingLoopAfterIntro = nil
            guard pending.genID == self.playbackGenID else { return }
            self.startLoopingFile(pending.url, genID: pending.genID)
        }
    }

    /// Quiet keyboard-chat cue (ONLY when NOT speaking reply out loud!).
    func playChatCue(mood: PetState, ttsForChat: String) {
        guard soundEnabled, sfxVolume > 0.005, ttsForChat.lowercased() == "sfx" else { return }
        let fn = (mood == .hiss) ? "sfx_hiss.wav" : "sfx_chat_reply.wav"
        let url = voicesDirURL.appendingPathComponent(fn)
        if FileManager.default.fileExists(atPath: url.path) {
            stop()
            playFileURL(url, volumeScale: 0.72, isSfx: true)
        }
    }

    // MARK: - 4-in-1 Native Swift TTS Synthesis (`Fish Audio` | `OpenAI TTS` | `Edge` | `macOS`)

    /// Audio-Synced Reply Speech (NO 150ms chime!): invokes `onPlaybackStarted` when audio starts OR at 3.5s safety cap!
    func speakDynamicReply(_ text: String, ttsConfig: TTSConfig, secrets: SecretsData, language: AppLanguage = .zh, onPlaybackStarted: @escaping () -> Void) {
        let cleaned = cleanForSpeech(text)
        guard soundEnabled, voiceVolume > 0.005, !cleaned.isEmpty else {
            onPlaybackStarted()
            return
        }

        stop()
        let myGen = playbackGenID
        var didReveal = false
        func revealOnce() {
            if !didReveal { didReveal = true; onPlaybackStarted() }
        }

        // 12.0s safety reveal timeout so Fish Audio s3-pro-free (~5-7s) reveals text & voice together in sync!
        DispatchQueue.main.asyncAfter(deadline: .now() + 12.0) { [weak self] in
            guard let self = self, self.playbackGenID == myGen else { return }
            revealOnce()
        }

        synthesizeAudioData(text: cleaned, ttsConfig: ttsConfig, secrets: secrets, language: language, genID: myGen) { [weak self] data, engineUsed in
            DispatchQueue.main.async {
                guard let self = self, self.playbackGenID == myGen else { return }
                if let audioData = data, self.playAudioData(audioData) {
                    self.lastTTSUsedEngine = engineUsed
                    revealOnce()
                } else {
                    self.lastTTSUsedEngine = (ttsConfig.provider == .macosSpeech) ? "macOS Speech" : "macOS Speech (fallback)"
                    revealOnce()
                    self.speakWithAVSpeech(cleaned, pitch: Float(ttsConfig.macosPitch), language: language, genID: myGen)
                }
            }
        }
    }

    /// Re-records a single dialogue clip directly into the active persona's voice bank and syncs `voice_texts.json` 1:1!
    func rerecordClip(filename: String, text: String, ttsConfig: TTSConfig, secrets: SecretsData, language: AppLanguage = .zh, completion: @escaping (Bool, String) -> Void) {
        let bankDir = activeVoiceBankDirURL
        guard let target = safeFileURL(in: bankDir, filename: filename) else {
            completion(false, "Invalid filename")
            return
        }
        let cleaned = cleanForSpeech(text)
        guard !cleaned.isEmpty else { completion(false, "台词为空"); return }
        synthesizeAudioData(text: cleaned, ttsConfig: ttsConfig, secrets: secrets, language: language, genID: nil) { [weak self] data, engineUsed in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.lastTTSUsedEngine = engineUsed
                guard let audioData = data, audioData.count > 1024 else {
                    completion(false, "TTS 合成失败（检查 API Key 或网络）")
                    return
                }
                do {
                    try FileManager.default.createDirectory(at: bankDir, withIntermediateDirectories: true)
                    try audioData.write(to: target, options: .atomic)
                    self.saveVoiceText(filename: filename, text: text)
                    completion(true, "重录成功")
                } catch {
                    completion(false, "写入文件失败")
                }
            }
        }
    }

    /// Background pre-synthesis of custom alarm T+0 reminder into `voices/alarm_cache/<alarmId>.mp3` (0.00s fire lag!).
    func preSynthAlarmAudio(alarmId: String, text: String, ttsConfig: TTSConfig, secrets: SecretsData, completion: @escaping (String?) -> Void) {
        let fn = "\(alarmId).mp3"
        guard let url = safeFileURL(in: alarmCacheDirURL, filename: fn) else { completion(nil); return }
        let cleaned = cleanForSpeech(text)
        guard !cleaned.isEmpty, ttsConfig.provider == .fishAudio || ttsConfig.provider == .openaiTTS else {
            completion(nil); return
        }
        synthesizeAudioData(text: cleaned, ttsConfig: ttsConfig, secrets: secrets, genID: nil) { [weak self] data, _ in
            DispatchQueue.main.async {
                guard self != nil, let audioData = data, audioData.count > 1024 else { completion(nil); return }
                do {
                    try audioData.write(to: url, options: .atomic)
                    completion(fn)
                } catch {
                    completion(nil)
                }
            }
        }
    }

    func removeCachedAlarmAudio(_ filename: String?) {
        guard let fn = filename, let url = safeFileURL(in: alarmCacheDirURL, filename: fn) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// Core 4-in-1 synthesis dispatcher (`Fish Audio` / `OpenAI TTS` / `Edge-TTS`; returns `nil` to trigger macOS `AVSpeechSynthesizer`).
    private func synthesizeAudioData(text: String, ttsConfig: TTSConfig, secrets: SecretsData, language: AppLanguage = .zh, genID: UInt64?, completion: @escaping (Data?, String) -> Void) {
        let effectiveEdgeVoice = ttsConfig.edgeVoice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? L10n.defaultEdgeVoice(language)
            : ttsConfig.edgeVoice
        switch ttsConfig.provider {
        case .fishAudio:
            let key = secrets.fishApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty {
                synthFishNative(text: text, apiKey: key, model: ttsConfig.fishModel.isEmpty ? "s3-pro-free" : ttsConfig.fishModel,
                                refId: ttsConfig.fishReferenceId, speed: ttsConfig.fishSpeed, includeProsody: true, genID: genID) { [weak self] data in
                    if let d = data { completion(d, "Fish Audio") }
                    else { self?.synthEdgeFallback(text: text, voice: effectiveEdgeVoice, genID: genID) { ed in completion(ed, "Edge-TTS (fallback)") } }
                }
            } else {
                synthEdgeFallback(text: text, voice: effectiveEdgeVoice, genID: genID) { ed in completion(ed, "Edge-TTS (no key)") }
            }

        case .openaiTTS:
            let key = secrets.openaiTtsApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty {
                synthOpenAITTSNative(text: text, apiKey: key, baseUrl: ttsConfig.openaiTtsBaseUrl,
                                     model: ttsConfig.openaiTtsModel, voice: ttsConfig.openaiTtsVoice, genID: genID) { [weak self] data in
                    if let d = data { completion(d, "OpenAI TTS") }
                    else { self?.synthEdgeFallback(text: text, voice: effectiveEdgeVoice, genID: genID) { ed in completion(ed, "Edge-TTS (fallback)") } }
                }
            } else {
                synthEdgeFallback(text: text, voice: effectiveEdgeVoice, genID: genID) { ed in completion(ed, "Edge-TTS (no key)") }
            }

        case .edgeTTS:
            synthEdgeFallback(text: text, voice: effectiveEdgeVoice, genID: genID) { ed in completion(ed, "Edge-TTS") }

        case .macosSpeech:
            completion(nil, "macOS Speech")
        }
    }

    private func synthFishNative(text: String, apiKey: String, model: String, refId: String, speed: Double, includeProsody: Bool, genID: UInt64?, completion: @escaping (Data?) -> Void) {
        guard let url = URL(string: "https://api.fish.audio/v1/tts") else { completion(nil); return }
        var payload: [String: Any] = ["text": text, "reference_id": refId, "format": "mp3"]
        if includeProsody { payload["prosody"] = ["speed": speed, "volume": 0] }
        var req = URLRequest(url: url, timeoutInterval: 18.0)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(model, forHTTPHeaderField: "model")
        req.setValue("HakimiPet/8.0", forHTTPHeaderField: "User-Agent")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        let task = ttsSession.dataTask(with: req) { [weak self] data, response, error in
            if let g = genID, let self = self, self.playbackGenID != g { return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let ct = ((response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type") ?? "").lowercased()
            if error == nil, code == 200, let d = data, !ct.contains("application/json"), d.count > 1024 {
                completion(d)
                return
            }
            if includeProsody && (code == 400 || code == 422) {
                self?.synthFishNative(text: text, apiKey: apiKey, model: model, refId: refId, speed: speed, includeProsody: false, genID: genID, completion: completion)
                return
            }
            completion(nil)
        }
        if genID != nil { activeTTSTask = task }
        task.resume()
    }

    private func synthOpenAITTSNative(text: String, apiKey: String, baseUrl: String, model: String, voice: String, genID: UInt64?, completion: @escaping (Data?) -> Void) {
        let trimmedBase = baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        let base = trimmedBase.isEmpty ? "https://api.openai.com/v1" : trimmedBase
        let endpoint = base.hasSuffix("/audio/speech") ? base : "\(base)/audio/speech"
        guard let url = URL(string: endpoint), isSafeHTTPURL(url) else { completion(nil); return }

        let payload: [String: Any] = [
            "model": model.isEmpty ? "tts-1" : model,
            "voice": voice.isEmpty ? "nova" : voice,
            "input": text,
            "response_format": "mp3"
        ]
        var req = URLRequest(url: url, timeoutInterval: 15.0)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        let task = ttsSession.dataTask(with: req) { [weak self] data, response, error in
            if let g = genID, let self = self, self.playbackGenID != g { return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if error == nil, code == 200, let d = data, d.count > 1024 {
                completion(d)
            } else {
                completion(nil)
            }
        }
        if genID != nil { activeTTSTask = task }
        task.resume()
    }

    private func resolvePython3URL() -> URL {
        let fm = FileManager.default
        var candidates: [String] = []
        if let pathEnv = ProcessInfo.processInfo.environment["PATH"] {
            for dir in pathEnv.split(separator: ":") {
                let p = String(dir) + "/python3"
                if !candidates.contains(p) { candidates.append(p) }
            }
        }
        for fixed in ["/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"] {
            if !candidates.contains(fixed) { candidates.append(fixed) }
        }
        for path in candidates where fm.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return URL(fileURLWithPath: "/usr/bin/python3")
    }

    private func synthEdgeFallback(text: String, voice: String, genID: UInt64?, completion: @escaping (Data?) -> Void) {
        let helperPath = ttsHelperURL.path
        guard FileManager.default.fileExists(atPath: helperPath) else { completion(nil); return }
        let outMP3 = "/tmp/hakimi_edge_\(UUID().uuidString).mp3"
        let pyURL = resolvePython3URL()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let proc = Process()
            proc.executableURL = pyURL
            proc.arguments = [helperPath, "--edge-only", text, outMP3, voice.isEmpty ? "zh-CN-XiaoyiNeural" : voice]
            proc.standardOutput = Pipe(); proc.standardError = Pipe()
            if let g = genID {
                DispatchQueue.main.async { if self?.playbackGenID == g { self?.activeTTSProcess = proc } }
            }
            var data: Data? = nil
            do {
                try proc.run()
                let deadline = Date().addingTimeInterval(4.5)
                while proc.isRunning && Date() < deadline { usleep(35_000) }
                if proc.isRunning { proc.terminate() }
                if proc.terminationStatus == 0, let d = try? Data(contentsOf: URL(fileURLWithPath: outMP3)), d.count > 512 {
                    data = d
                }
            } catch {}
            try? FileManager.default.removeItem(atPath: outMP3)
            if genID != nil { DispatchQueue.main.async { self?.activeTTSProcess = nil } }
            completion(data)
        }
    }

    private func speakWithAVSpeech(_ text: String, pitch: Float, language: AppLanguage = .zh, genID: UInt64) {
        guard playbackGenID == genID, soundEnabled, voiceVolume > 0.005 else { return }
        let utt = AVSpeechUtterance(string: text)
        let localeId = L10n.speechLocale(language)
        utt.voice = AVSpeechSynthesisVoice(language: localeId) ?? AVSpeechSynthesisVoice(language: "zh-CN")
        utt.pitchMultiplier = max(0.8, min(1.6, pitch))
        utt.rate = 0.53
        utt.volume = max(0.0, min(1.0, voiceVolume))
        speechSynth.speak(utt)
    }

    /// Full `cleanForSpeech()` parity with `tts_speak.py` (strips stage parens, tags, emojis, and maps 429 -> 四二九)!
    func cleanForSpeech(_ text: String) -> String {
        var s = text
        for pat in [#"\[mood:[^\]]*\]"#, #"\[alarm:[^\]]*\]"#, #"（[^）]*）"#, #"\([^)]*\)"#] {
            if let rx = try? NSRegularExpression(pattern: pat) {
                s = rx.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
            }
        }
        let drop = CharacterSet(charactersIn: "✨💦📺🛋️☕️💬🎤🎙️⏰🔊🔇🔑♪♫🐾👋👀🎮💼🌴😴⚡🐱🔌📤✏️⏸🟢🟡🔴🔄")
        s = s.components(separatedBy: drop).joined()
        s = s.replacingOccurrences(of: "429", with: "四二九")
        return s.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }

    @discardableResult
    private func playAudioData(_ data: Data, volumeScale: Float = 1.0, isSfx: Bool = false) -> Bool {
        let base = isSfx ? sfxVolume : voiceVolume
        do {
            let player = try AVAudioPlayer(data: data)
            currentPlayerIsSfx = isSfx
            currentPlayerScale = volumeScale
            player.volume = max(0.0, min(1.0, base * volumeScale))
            player.prepareToPlay()
            player.play()
            currentPlayer = player
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    private func playFileURL(_ url: URL, volumeScale: Float = 1.0, isSfx: Bool = false, attachDelegate: Bool = false) -> Bool {
        let base = isSfx ? sfxVolume : voiceVolume
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            currentPlayerIsSfx = isSfx
            currentPlayerScale = volumeScale
            player.volume = max(0.0, min(1.0, base * volumeScale))
            if attachDelegate { player.delegate = self }
            player.prepareToPlay()
            player.play()
            currentPlayer = player
            return true
        } catch {
            return false
        }
    }
}
