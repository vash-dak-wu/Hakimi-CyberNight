import AppKit
import CoreGraphics
import Foundation

// MARK: - Alarm Events Emitted to HakimiAppDelegate

enum AlarmEngineEvent {
    case preReminder(AlarmRecord, String)
    case stageFire(AlarmRecord, stage: Int, text: String, voiceKey: String, loopMusic: Bool)
    case earlyReturnPraise(AlarmRecord, String)
    case randomCheckIn(AlarmRecord, String)
    case surpriseCheckPassed(AlarmRecord, String)
    case stage3VerifyPassed(AlarmRecord, String)
    case catchUpNotice(AlarmRecord, String)
    case passiveCompanionNudge(reason: String, text: String, voiceKey: String)
    case stopAudioNow
    case stateChanged
}

// MARK: - v8.0 Unified Smart Alarm & Multi-Mode Preset Engine

final class AlarmEngine {
    let storeURL: URL
    private(set) var data: AlarmStoreData

    var onEvent: ((AlarmEngineEvent) -> Void)?
    var onRequestPreSynth: ((String, String) -> Void)? // (alarmId, text)
    var onCleanupCachedAudio: ((String?) -> Void)?

    // Runtime tracking
    private var lastAntigravityFrontmostDate: Date = Date()
    private var agContinuousFocusStart: Date? = nil
    private var lastPassiveNudgeDate: Date? = nil
    private var lastScheduledSlotKey: String? = nil
    private var stage3LoopStartedAt: Date? = nil
    private var stage3LastInputSeenAt: Date = Date()
    private var deferredVoiceEvent: (event: AlarmEngineEvent, queuedAt: Date)? = nil

    var currentLanguage: AppLanguage = .zh
    var isSnoozePopoverOpen: Bool = false
    var isMicListening: Bool = false {
        didSet {
            if !isMicListening, let pending = deferredVoiceEvent {
                deferredVoiceEvent = nil
                if Date().timeIntervalSince(pending.queuedAt) <= 12.0 {
                    onEvent?(pending.event)
                }
            }
        }
    }

    init(storeURL: URL, legacyNudgeConfig: NudgeConfig) {
        self.storeURL = storeURL
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let raw = try? Data(contentsOf: storeURL),
           let loaded = try? dec.decode(AlarmStoreData.self, from: raw),
           !loaded.alarmModes.isEmpty {
            self.data = loaded
            var needsSave = false
            if self.data.scheduledRules == nil {
                self.data.scheduledRules = ScheduledAlarmRule.starterExamples()
                needsSave = true
            }
            // One-time schemaVersion 2 -> 3 migration: unify AlarmKind into orthogonal knobs!
            if self.data.schemaVersion < 3 {
                for i in self.data.alarmModes.indices {
                    let m = self.data.alarmModes[i]
                    if m.defaultKind == .general {
                        self.data.alarmModes[i].enableRandomCheckIn = false
                        self.data.alarmModes[i].enableSurpriseCheck = false
                        self.data.alarmModes[i].stage3VerifyMin = 0
                        if m.id == "mode_power_nap" && m.followUpIntervalMin == 5 && m.maxSnoozeMinutes == 10 {
                            self.data.alarmModes[i].followUpIntervalMin = 0
                            self.data.alarmModes[i].followUpEnabled = false
                            self.data.alarmModes[i].maxSnoozeMinutes = 0
                        }
                    }
                    if !self.data.alarmModes[i].followUpEnabled {
                        self.data.alarmModes[i].followUpIntervalMin = 0
                    }
                    self.data.alarmModes[i].followUpIntervalMin = max(0, min(60, self.data.alarmModes[i].followUpIntervalMin))
                    self.data.alarmModes[i].followUpEnabled = (self.data.alarmModes[i].followUpIntervalMin > 0)
                    self.data.alarmModes[i].stage3VerifyMin = max(0, min(60, self.data.alarmModes[i].stage3VerifyMin))
                    self.data.alarmModes[i].defaultKind = nil
                }
                for i in self.data.alarms.indices {
                    if self.data.alarms[i].kind == .general {
                        self.data.alarms[i].enableRandomCheckIn = false
                        self.data.alarms[i].enableSurpriseCheck = false
                        self.data.alarms[i].stage3VerifyMin = 0
                    }
                    if !self.data.alarms[i].followUpEnabled {
                        self.data.alarms[i].followUpIntervalMin = 0
                    }
                    self.data.alarms[i].followUpIntervalMin = max(0, min(60, self.data.alarms[i].followUpIntervalMin))
                    self.data.alarms[i].followUpEnabled = (self.data.alarms[i].followUpIntervalMin > 0)
                    self.data.alarms[i].stage3VerifyMin = max(0, min(60, self.data.alarms[i].stage3VerifyMin))
                    self.data.alarms[i].kind = nil
                }
                if var rules = self.data.scheduledRules {
                    for i in rules.indices {
                        if rules[i].kind == .general {
                            rules[i].enableRandomCheckIn = false
                            rules[i].enableSurpriseCheck = false
                        }
                        if !rules[i].followUpEnabled {
                            rules[i].followUpIntervalMin = 0
                        }
                        rules[i].followUpIntervalMin = max(0, min(60, rules[i].followUpIntervalMin))
                        rules[i].followUpEnabled = (rules[i].followUpIntervalMin > 0)
                        rules[i].kind = nil
                    }
                    self.data.scheduledRules = rules
                }
                self.data.schemaVersion = 3
                needsSave = true
            }
            if needsSave { save() }
        } else {
            // One-time clean import of legacy nudge.json times/away-minutes into starter modes!
            let modes = AlarmModePreset.builtInStarterModes(
                importedAwayMin: legacyNudgeConfig.awayMinutes,
                importedWeekday: legacyNudgeConfig.weekdayTimes,
                importedWeekend: legacyNudgeConfig.weekendTimes
            )
            self.data = AlarmStoreData(
                schemaVersion: 3,
                activeModeId: modes[0].id,
                quietHours: legacyNudgeConfig.quietHours.isEmpty ? "23:30-09:00" : legacyNudgeConfig.quietHours,
                backgroundSchedulesPaused: !legacyNudgeConfig.enabled,
                quitPolicy: .silenceAndPause,
                alarmModes: modes,
                alarms: [],
                recentHistory: [],
                scheduledRules: ScheduledAlarmRule.starterExamples()
            )
            save()
        }
    }

    var scheduledRules: [ScheduledAlarmRule] {
        data.scheduledRules ?? []
    }

    var activeMode: AlarmModePreset {
        data.alarmModes.first(where: { $0.id == data.activeModeId }) ?? data.alarmModes[0]
    }

    var activeAlarms: [AlarmRecord] {
        data.alarms.filter { $0.status.isActive }.sorted { $0.triggerAt < $1.triggerAt }
    }

    var currentlyRingingAlarm: AlarmRecord? {
        data.alarms.first { $0.status == .ringing }
    }

    var awayElapsedMinutes: Int {
        max(0, Int(Date().timeIntervalSince(lastAntigravityFrontmostDate) / 60.0))
    }

    func save() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let encoded = try? enc.encode(data) {
            try? encoded.write(to: storeURL, options: .atomic)
        }
        onEvent?(.stateChanged)
    }

    func appendHistory(kind: String, reason: String, outcome: String) {
        let entry = AlarmHistoryEntry(id: UUID().uuidString, time: Date(), kind: kind, reason: reason, outcome: outcome)
        data.recentHistory.insert(entry, at: 0)
        if data.recentHistory.count > 15 { data.recentHistory = Array(data.recentHistory.prefix(15)) }
    }

    // MARK: - Ephemeral Context for Single-Pass LLM Prompt (~70 tokens!)

    func buildEphemeralLLMContext(now: Date = Date()) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.dateFormat = "yyyy-MM-dd HH:mm (EEE)"
        let tf = DateFormatter()
        tf.dateFormat = "HH:mm"
        let modeNames = data.alarmModes.map { $0.name }.joined(separator: "/")
        let act = activeAlarms.prefix(5).map { a -> String in
            "[\(a.id.prefix(6)):\"\(a.label)\"@\(tf.string(from: a.triggerAt)) status=\(a.status.rawValue)]"
        }.joined(separator: "; ")
        return "[当前时钟] \(df.string(from: now)) | 当前闹钟模式: \(activeMode.name) (可选: \(modeNames)) | 活跃闹钟: \(act.isEmpty ? "无" : act)"
    }

    // MARK: - Mode Management CRUD

    func selectMode(id: String) {
        guard data.alarmModes.contains(where: { $0.id == id }) else { return }
        data.activeModeId = id
        appendHistory(kind: "mode_switch", reason: "切换模式为「\(activeMode.name)」", outcome: "已生效")
        save()
    }

    func selectModeByName(_ query: String) -> AlarmModePreset? {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return nil }
        if let exact = data.alarmModes.first(where: { $0.name.lowercased() == q || $0.id.lowercased() == q }) {
            selectMode(id: exact.id); return exact
        }
        if let partial = data.alarmModes.first(where: { $0.name.lowercased().contains(q) || q.contains($0.name.lowercased()) }) {
            selectMode(id: partial.id); return partial
        }
        return nil
    }

    func saveMode(_ preset: AlarmModePreset) {
        var clean = preset
        clean.defaultKind = nil
        clean.defaultDurationMin = max(1, min(1440, clean.defaultDurationMin))
        clean.followUpIntervalMin = max(0, min(60, clean.followUpIntervalMin))
        clean.followUpEnabled = (clean.followUpIntervalMin > 0)
        clean.stage3VerifyMin = max(0, min(60, clean.stage3VerifyMin))
        clean.distractionAwayMin = max(0, min(240, clean.distractionAwayMin))
        clean.maxSnoozeMinutes = clean.maxSnoozeMinutes <= 0 ? 0 : max(1, min(180, clean.maxSnoozeMinutes))
        clean.preReminderMinutes = max(0, min(43200, clean.preReminderMinutes))
        if let idx = data.alarmModes.firstIndex(where: { $0.id == clean.id }) {
            data.alarmModes[idx] = clean
        } else {
            data.alarmModes.append(clean)
            data.activeModeId = clean.id
        }
        save()
    }

    func duplicateMode(id: String) -> AlarmModePreset? {
        guard var copy = data.alarmModes.first(where: { $0.id == id }) else { return nil }
        copy.id = "mode_\(Int(Date().timeIntervalSince1970))_\(Int.random(in: 100...999))"
        copy.name = "\(copy.name) 副本"
        data.alarmModes.append(copy)
        data.activeModeId = copy.id
        save()
        return copy
    }

    /// Guarded delete: NEVER deletes the last remaining mode; switches active mode cleanly if deleting active!
    @discardableResult
    func deleteMode(id: String) -> Bool {
        guard data.alarmModes.count > 1, let idx = data.alarmModes.firstIndex(where: { $0.id == id }) else { return false }
        data.alarmModes.remove(at: idx)
        if data.activeModeId == id {
            data.activeModeId = data.alarmModes[0].id
        }
        save()
        return true
    }

    func updateQuietHours(_ range: String) { data.quietHours = range.trimmingCharacters(in: .whitespacesAndNewlines); save() }
    func setBackgroundPaused(_ paused: Bool) { data.backgroundSchedulesPaused = paused; save() }
    func setQuitPolicy(_ policy: AntigravityQuitPolicy) { data.quitPolicy = policy; save() }

    // MARK: - Independent Multi-Switch Weekly Scheduled Alarms

    func saveScheduledRule(_ rule: ScheduledAlarmRule) {
        var clean = rule
        clean.kind = nil
        clean.label = clean.label.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.label.isEmpty { clean.label = "定时提醒" }
        let trimmedDate = clean.specificDateYMD?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        clean.specificDateYMD = trimmedDate.isEmpty ? nil : trimmedDate
        clean.maxSnoozeMinutes = clean.maxSnoozeMinutes <= 0 ? 0 : max(1, min(180, clean.maxSnoozeMinutes))
        clean.followUpIntervalMin = max(0, min(60, clean.followUpIntervalMin))
        clean.followUpEnabled = (clean.followUpIntervalMin > 0)
        clean.preReminderMinutes = max(0, min(43200, clean.preReminderMinutes))
        clean.weekdays = Array(Set(clean.weekdays.filter { (1...7).contains($0) })).sorted()
        var list = data.scheduledRules ?? []
        if let idx = list.firstIndex(where: { $0.id == clean.id }) {
            let prev = list[idx]
            if prev.timeHHMM != clean.timeHHMM || Set(prev.weekdays) != Set(clean.weekdays) || prev.specificDateYMD != clean.specificDateYMD || prev.preReminderMinutes != clean.preReminderMinutes {
                clean.lastTriggeredDateKey = nil
                clean.lastPreReminderDateKey = nil
            }
            list[idx] = clean
            appendHistory(kind: "sched_edit", reason: "更新定时闹钟「\(clean.label)」(\(clean.timeHHMM))", outcome: clean.enabled ? "已开启" : "已关闭")
        } else {
            clean.lastTriggeredDateKey = nil
            clean.lastPreReminderDateKey = nil
            list.append(clean)
            appendHistory(kind: "sched_add", reason: "新建定时闹钟「\(clean.label)」(\(clean.timeHHMM))", outcome: clean.enabled ? "已开启" : "已关闭")
        }
        data.scheduledRules = list
        save()
    }

    func toggleScheduledRule(id: String, enabled: Bool) {
        guard var list = data.scheduledRules, let idx = list.firstIndex(where: { $0.id == id }) else { return }
        list[idx].enabled = enabled
        let label = list[idx].label
        let hhmm = list[idx].timeHHMM
        data.scheduledRules = list
        appendHistory(kind: "sched_toggle", reason: "定时闹钟「\(label)」(\(hhmm))", outcome: enabled ? "已开启" : "已关闭")
        save()
    }

    func deleteScheduledRule(id: String) {
        guard var list = data.scheduledRules, let idx = list.firstIndex(where: { $0.id == id }) else { return }
        let removed = list.remove(at: idx)
        data.scheduledRules = list
        appendHistory(kind: "sched_delete", reason: "删除定时闹钟「\(removed.label)」(\(removed.timeHHMM))", outcome: "已移除")
        save()
    }

    func nextOccurrence(for rule: ScheduledAlarmRule, after now: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard let mins = parseHHMM(rule.timeHHMM.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        let hour = mins / 60
        let minute = mins % 60

        // One-shot calendar specific-date alarm (`yyyy-MM-dd`)
        if let ymd = rule.specificDateYMD?.trimmingCharacters(in: .whitespacesAndNewlines), !ymd.isEmpty {
            let parts = ymd.split(separator: "-")
            guard parts.count == 3,
                  let y = Int(parts[0]), let mo = Int(parts[1]), let d = Int(parts[2]) else { return nil }
            var comps = DateComponents()
            comps.year = y; comps.month = mo; comps.day = d
            comps.hour = hour; comps.minute = minute; comps.second = 0
            guard let candidate = calendar.date(from: comps) else { return nil }
            if candidate <= now.addingTimeInterval(-55.0) { return nil }
            let slotKey = slotKeyString(for: candidate, calendar: calendar)
            return (rule.lastTriggeredDateKey == slotKey) ? nil : candidate
        }

        // Weekly repeating alarm
        let allowed = Set(rule.weekdays.filter { (1...7).contains($0) })
        let startDay = calendar.startOfDay(for: now)

        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            var comps = calendar.dateComponents([.year, .month, .day], from: day)
            comps.hour = hour
            comps.minute = minute
            comps.second = 0
            guard let candidate = calendar.date(from: comps) else { continue }
            let wd = calendar.component(.weekday, from: candidate)
            if !allowed.isEmpty && !allowed.contains(wd) { continue }
            if candidate <= now.addingTimeInterval(-55.0) { continue }
            let slotKey = slotKeyString(for: candidate, calendar: calendar)
            if rule.lastTriggeredDateKey == slotKey { continue }
            return candidate
        }
        return nil
    }

    func nextUpcomingScheduledRule(now: Date = Date(), calendar: Calendar = .current) -> (rule: ScheduledAlarmRule, fireDate: Date)? {
        var best: (ScheduledAlarmRule, Date)? = nil
        for rule in scheduledRules where rule.enabled {
            guard let d = nextOccurrence(for: rule, after: now, calendar: calendar) else { continue }
            if let cur = best {
                if d < cur.1 { best = (rule, d) }
            } else {
                best = (rule, d)
            }
        }
        return best
    }

    private func slotKeyString(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return String(format: "%04d-%02d-%02d %02d:%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0)
    }

    func evaluateScheduledRules(now: Date, calendar: Calendar = .current) {
        guard !data.backgroundSchedulesPaused else { return }
        guard let list = data.scheduledRules, !list.isEmpty else { return }
        var changed = false
        for idx in list.indices {
            guard let rule = data.scheduledRules?[idx], rule.enabled else { continue }
            guard let fireDate = nextOccurrence(for: rule, after: now, calendar: calendar) else { continue }
            let slotKey = slotKeyString(for: fireDate, calendar: calendar)
            let delta = fireDate.timeIntervalSince(now)

            // 1) Independent Pre-Reminder (NEVER hijacks top flip-clock early; directly respects rule.quietHoursOverride!)
            if rule.preReminderEnabled && rule.preReminderMinutes > 0 && rule.lastPreReminderDateKey != slotKey {
                let preAt = fireDate.addingTimeInterval(-Double(rule.preReminderMinutes) * 60.0)
                if now >= preAt && now < fireDate.addingTimeInterval(-60.0) {
                    if rule.quietHoursOverride || !isInQuietHours(data.quietHours, now: now) {
                        data.scheduledRules?[idx].lastPreReminderDateKey = slotKey
                        let leadText = L10n.preReminderDurationHuman(rule.preReminderMinutes, currentLanguage)
                        let msg = L10n.preReminderBubble(label: rule.label, leadText: leadText, currentLanguage)
                        appendHistory(kind: "pre_reminder", reason: "「\(rule.label)」提前 \(leadText) 提醒", outcome: "已轻声提示")
                        let syntheticRec = AlarmRecord(
                            id: "pre_\(rule.id)_\(Int(now.timeIntervalSince1970))",
                            label: rule.label, source: "scheduled", modeId: activeMode.id,
                            kind: nil, status: .scheduled, createdAt: now, triggerAt: fireDate,
                            preReminderEnabled: true, preReminderMinutes: rule.preReminderMinutes, preReminderFired: true,
                            followUpEnabled: false, followUpIntervalMin: max(0, min(60, rule.followUpIntervalMin)), maxFollowUps: 0,
                            escalationStep: 1, maxSnoozeMinutes: rule.maxSnoozeMinutes, snoozeCount: 0, lastSnoozeMinutes: nil,
                            enableRandomCheckIn: false, enableSurpriseCheck: false,
                            surpriseCheckDelayMin: activeMode.surpriseCheckDelayMin, stage3VerifyMin: 0,
                            quietHoursOverride: rule.quietHoursOverride, toneStyle: activeMode.toneStyle,
                            customMessage: nil, cachedAudioFile: nil, lastFiredAt: nil, nextFollowUpAt: nil,
                            provisionalStartAt: nil, checkInAt: nil, checkInConfirmed: false,
                            surpriseCheckAt: nil, stage3VerifyAt: nil
                        )
                        changed = true
                        emitRespectingMic(.preReminder(syntheticRec, msg))
                    }
                }
            }

            // 2) Materialize real AlarmRecord onto top flip-clock ONLY within final 15 minutes (or right at due time)!
            guard delta <= 900.0 && delta >= -55.0 else { continue }
            if delta <= 0 && !rule.quietHoursOverride && isInQuietHours(data.quietHours, now: now) { continue }

            data.scheduledRules?[idx].lastTriggeredDateKey = slotKey
            // One-shot calendar alarms auto-disable upon materialization so they don't stay falsely ON
            if rule.specificDateYMD != nil {
                data.scheduledRules?[idx].enabled = false
            }

            let id = "sched_fire_\(Int(now.timeIntervalSince1970))_\(Int.random(in: 100...999))"
            let ruleFollowUpMin = (rule.followUpEnabled && rule.followUpIntervalMin > 0) ? min(60, rule.followUpIntervalMin) : 0
            let ruleStage3VerifyMin = (ruleFollowUpMin > 0 && (rule.enableRandomCheckIn || rule.enableSurpriseCheck))
                ? max(0, min(60, activeMode.stage3VerifyMin))
                : 0
            let rec = AlarmRecord(
                id: id,
                label: rule.label,
                source: "scheduled",
                modeId: activeMode.id,
                kind: nil,
                status: .scheduled,
                createdAt: now,
                triggerAt: fireDate,
                preReminderEnabled: rule.preReminderEnabled && rule.preReminderMinutes > 0,
                preReminderMinutes: rule.preReminderMinutes,
                preReminderFired: true, // Handled independently above!
                followUpEnabled: ruleFollowUpMin > 0,
                followUpIntervalMin: ruleFollowUpMin,
                maxFollowUps: max(0, rule.maxFollowUps),
                escalationStep: 1,
                maxSnoozeMinutes: rule.maxSnoozeMinutes <= 0 ? 0 : max(1, min(180, rule.maxSnoozeMinutes)),
                snoozeCount: 0,
                lastSnoozeMinutes: nil,
                enableRandomCheckIn: rule.enableRandomCheckIn,
                enableSurpriseCheck: rule.enableSurpriseCheck,
                surpriseCheckDelayMin: max(1, activeMode.surpriseCheckDelayMin),
                stage3VerifyMin: ruleStage3VerifyMin,
                quietHoursOverride: rule.quietHoursOverride,
                toneStyle: activeMode.toneStyle,
                customMessage: nil,
                cachedAudioFile: nil,
                lastFiredAt: nil,
                nextFollowUpAt: nil,
                provisionalStartAt: nil,
                checkInAt: nil,
                checkInConfirmed: false,
                surpriseCheckAt: nil,
                stage3VerifyAt: nil,
                afterMaxMode: activeMode.afterMaxMode,
                provisionalFocusSec: activeMode.provisionalFocusSec,
                pauseFollowUpIfMacIdleMin: activeMode.pauseFollowUpIfMacIdleMin,
                surpriseIdleThresholdSec: activeMode.surpriseIdleThresholdSec,
                stage3VerifyIdleThresholdSec: activeMode.stage3VerifyIdleThresholdSec
            )
            data.alarms.append(rec)
            appendHistory(kind: "sched_fire", reason: "定时闹钟「\(rule.label)」(\(rule.timeHHMM))", outcome: "已进入待响")
            let t0Text = "叮咚～说好的「\(rule.label)」时间到啦，慢慢收个尾回来找本大小姐吧✨"
            onRequestPreSynth?(id, t0Text)
            changed = true
        }
        if changed { save() }
    }

    // MARK: - Creating, Snoozing, Completing & Canceling Alarms (Snapshot-on-Creation!)

    @discardableResult
    func createAlarm(
        label: String,
        delayMin: Int?,
        atHHMM: String?,
        source: String,
        kindOverride: AlarmKind? = nil,
        simpleOverride: Bool = false,
        preReminderOverride: Int? = nil,
        customMessage: String? = nil,
        now: Date = Date()
    ) -> Result<AlarmRecord, NSError> {
        let mode = activeMode
        let triggerDate: Date
        if let mins = delayMin {
            guard (1...1440).contains(mins) else {
                return .failure(NSError(domain: "Alarm", code: 1, userInfo: [NSLocalizedDescriptionKey: L10n.alarmErrRange(currentLanguage)]))
            }
            triggerDate = now.addingTimeInterval(Double(mins) * 60.0)
        } else if let hhmm = atHHMM, let resolved = resolveWallClockTime(hhmm, now: now) {
            triggerDate = resolved
        } else {
            return .failure(NSError(domain: "Alarm", code: 2, userInfo: [NSLocalizedDescriptionKey: L10n.alarmErrFormat(currentLanguage)]))
        }

        let isSimple = simpleOverride || (kindOverride == .general)
        let followUpMin = isSimple ? 0 : (mode.followUpEnabled ? max(0, min(60, mode.followUpIntervalMin)) : 0)
        let enableCheck = isSimple ? false : mode.enableRandomCheckIn
        let enableSurprise = isSimple ? false : mode.enableSurpriseCheck
        let verifyMin = isSimple ? 0 : max(0, min(60, mode.stage3VerifyMin))
        let preMin = preReminderOverride ?? (mode.preReminderEnabled ? mode.preReminderMinutes : 0)
        let preEnabled = preMin > 0
        // Skip pre-reminder cleanly if alarm duration <= preReminderMinutes!
        let skipPre = !preEnabled || triggerDate.timeIntervalSince(now) <= Double(preMin) * 60.0

        let cleanLabel = label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? mode.defaultLabel : label.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = "alm_\(Int(now.timeIntervalSince1970))_\(Int.random(in: 100...999))"

        let rec = AlarmRecord(
            id: id,
            label: cleanLabel,
            source: source,
            modeId: mode.id,
            kind: nil,
            status: .scheduled,
            createdAt: now,
            triggerAt: triggerDate,
            preReminderEnabled: preEnabled,
            preReminderMinutes: preMin,
            preReminderFired: skipPre,
            followUpEnabled: followUpMin > 0,
            followUpIntervalMin: followUpMin,
            maxFollowUps: max(0, mode.maxFollowUps),
            escalationStep: 1,
            maxSnoozeMinutes: mode.maxSnoozeMinutes <= 0 ? 0 : max(1, min(180, mode.maxSnoozeMinutes)),
            snoozeCount: 0,
            lastSnoozeMinutes: nil,
            enableRandomCheckIn: enableCheck,
            enableSurpriseCheck: enableSurprise,
            surpriseCheckDelayMin: max(1, mode.surpriseCheckDelayMin),
            stage3VerifyMin: verifyMin,
            quietHoursOverride: mode.quietHoursOverride,
            toneStyle: mode.toneStyle,
            customMessage: customMessage,
            cachedAudioFile: nil,
            lastFiredAt: nil,
            nextFollowUpAt: nil,
            provisionalStartAt: nil,
            checkInAt: nil,
            checkInConfirmed: false,
            surpriseCheckAt: nil,
            stage3VerifyAt: nil,
            afterMaxMode: mode.afterMaxMode,
            provisionalFocusSec: mode.provisionalFocusSec,
            pauseFollowUpIfMacIdleMin: mode.pauseFollowUpIfMacIdleMin,
            surpriseIdleThresholdSec: mode.surpriseIdleThresholdSec,
            stage3VerifyIdleThresholdSec: mode.stage3VerifyIdleThresholdSec
        )

        data.alarms.append(rec)
        let tf = DateFormatter(); tf.dateFormat = "HH:mm"
        appendHistory(kind: "alarm_create", reason: "设定「\(cleanLabel)」(\(tf.string(from: triggerDate)))", outcome: source == "llm" ? "对话设定" : "手动设定")
        save()

        // Background 0.00s pre-synthesis for custom T+0 reminder!
        let t0Text = customMessage ?? "叮咚～说好的「\(cleanLabel)」时间到啦，慢慢收个尾回来找本大小姐吧✨"
        onRequestPreSynth?(id, t0Text)
        return .success(rec)
    }

    func attachCachedAudio(alarmId: String, filename: String) {
        if let idx = data.alarms.firstIndex(where: { $0.id == alarmId }) {
            data.alarms[idx].cachedAudioFile = filename
            save()
        }
    }

    func createQuickActiveModeAlarm() -> AlarmRecord? {
        let mode = activeMode
        switch createAlarm(label: mode.defaultLabel, delayMin: mode.defaultDurationMin, atHHMM: nil, source: "manual") {
        case .success(let r): return r
        case .failure: return nil
        }
    }

    @discardableResult
    func createAlarmFromPreset(modeId: String, source: String = "manual", now: Date = Date()) -> Result<AlarmRecord, NSError> {
        guard let mode = data.alarmModes.first(where: { $0.id == modeId }) else {
            return .failure(NSError(domain: "Alarm", code: 3, userInfo: [NSLocalizedDescriptionKey: L10n.alarmErrFormat(currentLanguage)]))
        }
        let prevModeId = data.activeModeId
        data.activeModeId = mode.id
        let res = createAlarm(
            label: mode.defaultLabel,
            delayMin: mode.defaultDurationMin,
            atHHMM: nil,
            source: source,
            now: now
        )
        if case .failure = res {
            data.activeModeId = prevModeId
        }
        return res
    }

    func triggerTestRing(modeId: String) {
        let mode = data.alarmModes.first(where: { $0.id == modeId }) ?? activeMode
        let now = Date()
        let followUpMin = mode.followUpEnabled ? max(0, min(60, mode.followUpIntervalMin)) : 0
        let rec = AlarmRecord(
            id: "test_\(Int(now.timeIntervalSince1970))",
            label: "试响测试 · \(mode.defaultLabel)",
            source: "manual",
            modeId: mode.id,
            kind: nil,
            status: .ringing,
            createdAt: now,
            triggerAt: now,
            preReminderEnabled: false, preReminderMinutes: 0, preReminderFired: true,
            followUpEnabled: followUpMin > 0, followUpIntervalMin: followUpMin, maxFollowUps: mode.maxFollowUps,
            escalationStep: 1, maxSnoozeMinutes: mode.maxSnoozeMinutes <= 0 ? 0 : max(1, min(180, mode.maxSnoozeMinutes)), snoozeCount: 0, lastSnoozeMinutes: nil,
            enableRandomCheckIn: mode.enableRandomCheckIn,
            enableSurpriseCheck: mode.enableSurpriseCheck,
            surpriseCheckDelayMin: mode.surpriseCheckDelayMin, stage3VerifyMin: max(0, min(60, mode.stage3VerifyMin)),
            quietHoursOverride: true, toneStyle: mode.toneStyle,
            customMessage: nil, cachedAudioFile: nil, lastFiredAt: now, nextFollowUpAt: nil,
            provisionalStartAt: nil, checkInAt: nil, checkInConfirmed: false, surpriseCheckAt: nil, stage3VerifyAt: nil,
            afterMaxMode: mode.afterMaxMode, provisionalFocusSec: mode.provisionalFocusSec,
            pauseFollowUpIfMacIdleMin: mode.pauseFollowUpIfMacIdleMin, surpriseIdleThresholdSec: mode.surpriseIdleThresholdSec,
            stage3VerifyIdleThresholdSec: mode.stage3VerifyIdleThresholdSec
        )
        data.alarms.append(rec)
        appendHistory(kind: "test_ring", reason: "试响模式「\(mode.name)」", outcome: "已触发 Stage 1")
        save()
        let testText = rec.hasActiveChecksNow
            ? "叮咚～这是「\(mode.name)」模式试响哦！现在可以点我回来了、延长、或者结束试试✨"
            : "叮咚～这是「\(mode.name)」模式试响哦！现在可以点收到或延长试试✨"
        emitRespectingMic(.stageFire(rec, stage: 1, text: testText, voiceKey: "alarm_t0", loopMusic: false))
    }

    enum SnoozeResult {
        case ok(AlarmRecord, Int)
        case overCap(AlarmRecord, requested: Int, cap: Int)
        case notFound
    }

    func snoozeAlarm(id: String?, minutes: Int, now: Date = Date()) -> SnoozeResult {
        guard let idx = resolveAlarmIndex(id: id, preferRinging: true) else { return .notFound }
        let cap = data.alarms[idx].maxSnoozeMinutes // 0 = unlimited, >0 = hard cap in minutes
        if cap > 0 && minutes > cap {
            return .overCap(data.alarms[idx], requested: minutes, cap: cap)
        }
        let clamped = (cap == 0) ? max(1, min(720, minutes)) : max(1, minutes)
        let hasFollowUp = data.alarms[idx].followUpEnabled && data.alarms[idx].followUpIntervalMin > 0
        data.alarms[idx].snoozeCount += 1
        data.alarms[idx].lastSnoozeMinutes = clamped
        if hasFollowUp {
            data.alarms[idx].escalationStep = min(3, data.alarms[idx].escalationStep + 1)
        } else {
            data.alarms[idx].escalationStep = 1
        }
        data.alarms[idx].triggerAt = now.addingTimeInterval(Double(clamped) * 60.0)
        data.alarms[idx].nextFollowUpAt = nil
        data.alarms[idx].status = .snoozed
        stage3LoopStartedAt = nil
        onEvent?(.stopAudioNow)
        let rec = data.alarms[idx]
        appendHistory(kind: "snooze", reason: "「\(rec.label)」延长 \(clamped) 分钟", outcome: hasFollowUp ? "下次进入第 \(rec.escalationStep) 阶段" : "延长后单次提醒")
        save()
        return .ok(rec, clamped)
    }

    /// User clicked `我回来啦 ✨` / `收到 ✨` or returned actively to Antigravity!
    func acknowledgeReturn(id: String?, explicitGeneralDone: Bool = false, now: Date = Date()) -> AlarmRecord? {
        guard let idx = resolveAlarmIndex(id: id, preferRinging: true) else { return nil }
        let rec = data.alarms[idx]
        stage3LoopStartedAt = nil
        onEvent?(.stopAudioNow)

        // Explicit finish (Console "完成" or popup "结束") ends immediately!
        if explicitGeneralDone {
            data.alarms[idx].status = .acknowledged
            clearCheckpoints(at: idx)
            onCleanupCachedAudio?(rec.cachedAudioFile)
            appendHistory(kind: "ack", reason: "「\(rec.label)」已确认", outcome: "完成")
            save()
            return data.alarms[idx]
        }

        // Stage 3 alarm with Stage 3 verification enabled -> `verifying_stage3`!
        // If `stage3VerifyMin == 0`, falls through to check-in/surprise toggles below before `.acknowledged`.
        if rec.escalationStep >= 3 && rec.stage3VerifyMin > 0 && (rec.status == .ringing || rec.status == .awaitingFollowup) {
            data.alarms[idx].status = .verifyingStage3
            data.alarms[idx].nextFollowUpAt = nil
            data.alarms[idx].checkInAt = nil
            data.alarms[idx].surpriseCheckAt = nil
            data.alarms[idx].stage3VerifyAt = now.addingTimeInterval(Double(rec.stage3VerifyMin) * 60.0)
            appendHistory(kind: "verify_start", reason: "「\(rec.label)」停止循环铃声", outcome: "进入 \(rec.stage3VerifyMin) 分钟活跃复核")
            save()
            return data.alarms[idx]
        }

        // Post-ack checks enabled -> `provisional_working` (Random Check-In and/or 15m Surprise Check)!
        if rec.hasAnyPostAckCheck {
            data.alarms[idx].status = .provisionalWorking
            data.alarms[idx].nextFollowUpAt = nil
            data.alarms[idx].provisionalStartAt = now
            data.alarms[idx].checkInConfirmed = false
            data.alarms[idx].checkInAt = rec.enableRandomCheckIn ? now.addingTimeInterval(Double.random(in: 150.0 ... 390.0)) : nil
            data.alarms[idx].surpriseCheckAt = rec.enableSurpriseCheck ? now.addingTimeInterval(Double(max(1, rec.surpriseCheckDelayMin)) * 60.0) : nil
            lastAntigravityFrontmostDate = now
            appendHistory(kind: "provisional", reason: "「\(rec.label)」确认回到工作台", outcome: "进入观察期（\(rec.surpriseCheckDelayMin)分突击检查）")
            save()
            return data.alarms[idx]
        }

        // Zero post-ack checks -> immediate ack!
        data.alarms[idx].status = .acknowledged
        clearCheckpoints(at: idx)
        onCleanupCachedAudio?(rec.cachedAudioFile)
        appendHistory(kind: "ack", reason: "「\(rec.label)」已确认", outcome: "完成")
        save()
        return data.alarms[idx]
    }

    func confirmRandomCheckIn(alarmId: String?) {
        guard let idx = data.alarms.firstIndex(where: { (alarmId == nil || $0.id == alarmId) && $0.status == .provisionalWorking }) else { return }
        data.alarms[idx].checkInConfirmed = true
        data.alarms[idx].checkInAt = nil
        if data.alarms[idx].surpriseCheckAt == nil {
            let cached = data.alarms[idx].cachedAudioFile
            data.alarms[idx].status = .acknowledged
            clearCheckpoints(at: idx)
            onCleanupCachedAudio?(cached)
            appendHistory(kind: "checkin_ok", reason: "「\(data.alarms[idx].label)」随机抽查", outcome: "已回应「是的」· 完成")
        } else {
            appendHistory(kind: "checkin_ok", reason: "「\(data.alarms[idx].label)」随机抽查", outcome: "已回应「是的」（突击检查继续待命）")
        }
        save()
    }

    func caughtSlackingOnCheckIn(alarmId: String?, now: Date = Date()) {
        guard let idx = data.alarms.firstIndex(where: { (alarmId == nil || $0.id == alarmId) && $0.status == .provisionalWorking }) else { return }
        data.alarms[idx].checkInAt = nil
        data.alarms[idx].surpriseCheckAt = nil
        data.alarms[idx].status = .ringing
        data.alarms[idx].lastFiredAt = now
        let rec = data.alarms[idx]
        appendHistory(kind: "checkin_caught", reason: "「\(rec.label)」抽查自首被抓到", outcome: "重新拉回提醒")
        save()
        emitRespectingMic(.stageFire(rec, stage: rec.escalationStep, text: "嘿嘿被我抓个正着吧！赶紧坐回屏幕前干活，别想蒙混过关哦💦", voiceKey: "alarm_checkin_caught", loopMusic: false))
    }

    /// Hard close / cancel: stops audio & cleanly disarms ALL checkpoints (Check-In, Surprise Check, 5m Verify)!
    @discardableResult
    func cancelOrCloseAlarm(id: String? = nil, target: String = "latest", match: String? = nil) -> AlarmRecord? {
        if target == "all" {
            let actives = data.alarms.indices.filter { data.alarms[$0].status.isActive }
            guard !actives.isEmpty else { return nil }
            for i in actives {
                onCleanupCachedAudio?(data.alarms[i].cachedAudioFile)
                data.alarms[i].status = .canceled
                clearCheckpoints(at: i)
            }
            stage3LoopStartedAt = nil
            onEvent?(.stopAudioNow)
            appendHistory(kind: "cancel", reason: "关闭全部活跃闹钟 (\(actives.count)个)", outcome: "已全部解除")
            save()
            return data.alarms[actives[0]]
        }

        let idx: Int?
        if let exactId = id, !exactId.isEmpty {
            idx = data.alarms.firstIndex(where: { $0.id == exactId && $0.status.isActive })
        } else if let m = match, !m.isEmpty {
            idx = data.alarms.lastIndex(where: { $0.status.isActive && $0.label.localizedCaseInsensitiveContains(m) })
        } else {
            idx = data.alarms.lastIndex(where: { $0.status.isActive })
        }
        guard let found = idx else { return nil }
        let rec = data.alarms[found]
        data.alarms[found].status = .canceled
        clearCheckpoints(at: found)
        onCleanupCachedAudio?(rec.cachedAudioFile)
        if currentlyRingingAlarm == nil { stage3LoopStartedAt = nil; onEvent?(.stopAudioNow) }
        appendHistory(kind: "cancel", reason: "彻底关闭「\(rec.label)」", outcome: "已解除全部追催与检查")
        save()
        return rec
    }

    func emergencyStopAllRinging() {
        stage3LoopStartedAt = nil
        onEvent?(.stopAudioNow)
        var changed = false
        for i in data.alarms.indices where data.alarms[i].status == .ringing || data.alarms[i].status == .verifyingStage3 {
            onCleanupCachedAudio?(data.alarms[i].cachedAudioFile)
            data.alarms[i].status = .canceled
            clearCheckpoints(at: i)
            changed = true
        }
        if changed {
            appendHistory(kind: "emergency_stop", reason: "紧急停止当前响铃", outcome: "已彻底静音并关闭")
            save()
        }
    }

    // MARK: - Single-Pass LLM Directive Execution (With Truthful Result Chips!)

    func executeDirectives(_ directives: [ParsedAlarmDirective]) -> (chips: [String], refusedSnooze: (String, Int, Int)?) {
        var chips: [String] = []
        var refused: (String, Int, Int)? = nil
        let tf = DateFormatter(); tf.dateFormat = "HH:mm"

        for d in directives {
            switch d {
            case .set(let delayMin, let atHHMM, let label, let kind, let preMin, let simple):
                switch createAlarm(label: label, delayMin: delayMin, atHHMM: atHHMM, source: "llm", kindOverride: kind, simpleOverride: simple, preReminderOverride: preMin) {
                case .success(let rec):
                    chips.append("⏰ 已设 \(tf.string(from: rec.triggerAt)) · \(rec.label)")
                case .failure(let err):
                    chips.append("⚠️ 设闹钟失败：\(err.localizedDescription)")
                }
            case .cancel(let target, let id, let match):
                if let rec = cancelOrCloseAlarm(id: id, target: target, match: match) {
                    chips.append("🗑️ 已取消：\(rec.label)")
                } else {
                    chips.append("⚠️ 未找到匹配闹钟")
                }
            case .snooze(let mins, let id):
                switch snoozeAlarm(id: id, minutes: mins) {
                case .ok(let rec, let granted):
                    chips.append("⏰ 已延长 \(granted) 分钟 → \(tf.string(from: rec.triggerAt))")
                case .overCap(let rec, let req, let cap):
                    refused = (rec.id, req, cap)
                    chips.append("🚫 最多只能延长 \(cap) 分钟哦")
                case .notFound:
                    chips.append("⚠️ 当前没有可延长的闹钟")
                }
            case .ack(let id):
                if let rec = acknowledgeReturn(id: id) {
                    chips.append(rec.status == .provisionalWorking ? "✨ 已回工（\(rec.surpriseCheckDelayMin)分突击检查已就绪）" : "✅ 已确认：\(rec.label)")
                }
            case .switchMode(let name):
                if let m = selectModeByName(name) {
                    chips.append("🎛️ 已切换模式：\(m.icon) \(m.name)")
                } else {
                    chips.append("⚠️ 未找到闹钟模式「\(name)」")
                }
            }
        }
        return (chips, refused)
    }

    // MARK: - 1-Second Heartbeat Tick (Alarms + Pre-Reminders + Escalation + Provisional/Stage3 + Passive Mode Schedule!)

    func tick(antigravityIsActive: Bool, antigravityIsRunning: Bool, now: Date = Date()) {
        let idleSec = systemIdleSeconds()

        // Track Antigravity continuous active focus (for automatic 10s / 5s return detection!)
        if antigravityIsActive {
            lastAntigravityFrontmostDate = now
            if idleSec < 10.0 {
                if agContinuousFocusStart == nil { agContinuousFocusStart = now }
            } else {
                agContinuousFocusStart = nil
            }
        } else {
            agContinuousFocusStart = nil
        }

        // AG-Quit Silent-Dormant Binding!
        if data.quitPolicy == .silenceAndPause && !antigravityIsRunning {
            pauseAllForAntigravityClosed()
            return
        }

        // Stage 3 10-min Empty-Room Safety Cap (never blasts music for hours if user walked out!)
        if let loopStart = stage3LoopStartedAt {
            if idleSec < 15.0 { stage3LastInputSeenAt = now }
            let silentDuration = min(now.timeIntervalSince(loopStart), now.timeIntervalSince(stage3LastInputSeenAt))
            if silentDuration >= 600.0 && idleSec >= 600.0 {
                stage3LoopStartedAt = nil
                onEvent?(.stopAudioNow)
                for i in data.alarms.indices where data.alarms[i].status == .ringing && data.alarms[i].escalationStep >= 3 {
                    data.alarms[i].status = .deferredUntilReturn
                    data.alarms[i].lastFiredAt = now
                }
                appendHistory(kind: "safety_pause", reason: "三级响铃已持续 10 分钟无键鼠活动", outcome: "自动静音待你归座")
                save()
            }
        }

        // Implicit AG Focus Auto-Return (ZERO voice/text required; only for alarms with active post-ack checks!)
        if let focusStart = agContinuousFocusStart, !isSnoozePopoverOpen {
            let focusDur = now.timeIntervalSince(focusStart)
            for rec in data.alarms where rec.hasActiveChecksNow && (rec.status == .ringing || rec.status == .awaitingFollowup) {
                let snapFocusSec = rec.provisionalFocusSec ?? activeMode.provisionalFocusSec
                let needed: Double = (rec.escalationStep >= 3) ? 5.0 : Double(max(5, snapFocusSec))
                if focusDur >= needed {
                    _ = acknowledgeReturn(id: rec.id, now: now)
                    break
                }
            }
        }

        // Evaluate independent weekly scheduled rules right BEFORE active alarm loop so due alarms fire immediately!
        evaluateScheduledRules(now: now)

        // Process each active alarm
        for idx in data.alarms.indices {
            let status = data.alarms[idx].status
            guard status.isActive else { continue }
            let rec = data.alarms[idx]

            // 1) Pre-Reminder (custom duration before triggerAt; respects rec.quietHoursOverride!)
            if (status == .scheduled || status == .snoozed), rec.preReminderEnabled, !rec.preReminderFired, rec.preReminderMinutes > 0 {
                let preAt = rec.triggerAt.addingTimeInterval(-Double(rec.preReminderMinutes) * 60.0)
                if now >= preAt && now < rec.triggerAt.addingTimeInterval(-60.0) {
                    if rec.quietHoursOverride || !isInQuietHours(data.quietHours, now: now) {
                        data.alarms[idx].preReminderFired = true
                        let leadText = L10n.preReminderDurationHuman(rec.preReminderMinutes, currentLanguage)
                        let msg = L10n.preReminderBubble(label: rec.label, leadText: leadText, currentLanguage)
                        appendHistory(kind: "pre_reminder", reason: "「\(rec.label)」提前 \(leadText) 提醒", outcome: "已轻声提示")
                        save()
                        emitRespectingMic(.preReminder(data.alarms[idx], msg))
                    }
                }
            }

            // 2) Main Alarm Fire (`scheduled` or `snoozed` reached `triggerAt`)
            if (status == .scheduled || status == .snoozed), now >= rec.triggerAt {
                if !rec.quietHoursOverride && isInQuietHours(data.quietHours, now: now) { continue }
                // Early return check (Stage 1 with post-ack checks while ALREADY actively working in Antigravity!)
                if rec.hasAnyPostAckCheck && rec.escalationStep == 1 && antigravityIsActive && idleSec < 20.0 {
                    data.alarms[idx].status = .provisionalWorking
                    data.alarms[idx].provisionalStartAt = now
                    data.alarms[idx].checkInAt = rec.enableRandomCheckIn ? now.addingTimeInterval(Double.random(in: 150.0 ... 390.0)) : nil
                    data.alarms[idx].surpriseCheckAt = rec.enableSurpriseCheck ? now.addingTimeInterval(Double(max(1, rec.surpriseCheckDelayMin)) * 60.0) : nil
                    appendHistory(kind: "early_return", reason: "「\(rec.label)」到点时已提前回到工作台", outcome: "夸夸并进入观察期")
                    save()
                    emitRespectingMic(.earlyReturnPraise(data.alarms[idx], "咦？你居然提前回来啦✨ 算你乖哦，不过待会儿本大小姐还是会偷偷抽查一下的～"))
                    continue
                }
                fireStage(at: idx, now: now)
                continue
            }

            // 3) Escalation Follow-Up (`ringing` ignored past popup -> `awaitingFollowup` -> next stage!)
            if status == .ringing, rec.followUpEnabled, rec.followUpIntervalMin > 0, rec.escalationStep < 3, !isSnoozePopoverOpen {
                if let fired = rec.lastFiredAt, now.timeIntervalSince(fired) >= 20.0 {
                    data.alarms[idx].status = .awaitingFollowup
                    data.alarms[idx].nextFollowUpAt = now.addingTimeInterval(Double(rec.followUpIntervalMin) * 60.0)
                    save()
                }
            } else if status == .awaitingFollowup, !isSnoozePopoverOpen, let nextAt = rec.nextFollowUpAt, now >= nextAt {
                let snapIdleMin = rec.pauseFollowUpIfMacIdleMin ?? activeMode.pauseFollowUpIfMacIdleMin
                let emptyRoomLimit = Double(max(10, snapIdleMin)) * 60.0
                if idleSec >= emptyRoomLimit {
                    data.alarms[idx].status = .deferredUntilReturn
                    data.alarms[idx].nextFollowUpAt = nil
                    appendHistory(kind: "empty_room_defer", reason: "「\(rec.label)」离座超 \(snapIdleMin) 分钟", outcome: "暂停催促，归座后补提示")
                    save()
                } else {
                    data.alarms[idx].escalationStep = min(3, rec.escalationStep + 1)
                    data.alarms[idx].lastSnoozeMinutes = nil
                    fireStage(at: idx, now: now)
                }
                continue
            }

            // 4) `provisional_working` Checkpoints A (Random Check-In) & B (15-Min Surprise Check!)
            if status == .provisionalWorking {
                if let ciAt = rec.checkInAt, !rec.checkInConfirmed, now >= ciAt {
                    data.alarms[idx].checkInAt = nil
                    appendHistory(kind: "random_checkin", reason: "「\(rec.label)」随机短抽查", outcome: "已探头询问")
                    save()
                    emitRespectingMic(.randomCheckIn(data.alarms[idx], "偷偷探头～喂，刚才回来了之后，是不是真的在认真工作呀？👀"))
                    continue
                }
                if let surAt = rec.surpriseCheckAt, now >= surAt {
                    let idleLimit = Double(max(30, rec.surpriseIdleThresholdSec ?? activeMode.surpriseIdleThresholdSec))
                    let emptyLimit = Double(max(10, rec.pauseFollowUpIfMacIdleMin ?? activeMode.pauseFollowUpIfMacIdleMin)) * 60.0
                    if idleSec < idleLimit {
                        data.alarms[idx].status = .acknowledged
                        clearCheckpoints(at: idx)
                        onCleanupCachedAudio?(rec.cachedAudioFile)
                        appendHistory(kind: "surprise_pass", reason: "「\(rec.label)」15分钟突击检查", outcome: "活跃在线 · 通过✨")
                        save()
                        emitRespectingMic(.surpriseCheckPassed(data.alarms[idx], "突击检查通过！今天也稳稳在线呢✨ 本大小姐放心去摇尾巴啦～"))
                    } else if idleSec >= emptyLimit {
                        data.alarms[idx].status = .deferredUntilReturn
                        clearCheckpoints(at: idx)
                        appendHistory(kind: "surprise_defer", reason: "「\(rec.label)」突击检查时已离座", outcome: "暂缓至归座")
                        save()
                    } else {
                        // Caught sneaking away -> escalate Stage 1->2 or Stage 2->3!
                        data.alarms[idx].checkInAt = nil
                        data.alarms[idx].surpriseCheckAt = nil
                        data.alarms[idx].escalationStep = min(3, rec.escalationStep + 1)
                        data.alarms[idx].lastSnoozeMinutes = nil
                        fireStage(at: idx, now: now, isSurpriseCaught: true)
                    }
                    continue
                }
            }

            // 5) `verifying_stage3` (5-Min Mac-Activity Verification Loop — ANY Mac app counts!)
            if status == .verifyingStage3, let vAt = rec.stage3VerifyAt, now >= vAt {
                let threshold = Double(max(30, rec.stage3VerifyIdleThresholdSec ?? activeMode.stage3VerifyIdleThresholdSec))
                if idleSec < threshold {
                    data.alarms[idx].status = .acknowledged
                    clearCheckpoints(at: idx)
                    onCleanupCachedAudio?(rec.cachedAudioFile)
                    appendHistory(kind: "stage3_pass", reason: "「\(rec.label)」5分钟活跃复核", outcome: "通过 · 闹钟正式结束✨")
                    save()
                    emitRespectingMic(.stage3VerifyPassed(data.alarms[idx], "哼哼，\(rec.stage3VerifyMin)分钟稳稳在线，总算安心啦✨ 本次闹钟正式收工咯！"))
                } else {
                    // Inactive -> Re-trigger Stage 3 looping alarm music!
                    data.alarms[idx].stage3VerifyAt = nil
                    data.alarms[idx].escalationStep = 3
                    fireStage(at: idx, now: now, isStage3LoopFail: true)
                }
                continue
            }

            // 6) `deferred_until_return`: User touched keyboard/mouse again!
            if status == .deferredUntilReturn && idleSec < 15.0 {
                let refTime = rec.lastFiredAt ?? rec.triggerAt
                if now.timeIntervalSince(refTime) <= 7200.0 {
                    data.alarms[idx].status = .acknowledged
                    clearCheckpoints(at: idx)
                    appendHistory(kind: "catchup", reason: "归座补提醒「\(rec.label)」", outcome: "已轻声提示")
                    save()
                    emitRespectingMic(.catchUpNotice(data.alarms[idx], "你终于回电脑前啦！刚才「\(rec.label)」到点时你不在哦，下次别把本大小姐晾着啦～"))
                } else {
                    data.alarms[idx].status = .exhausted
                    clearCheckpoints(at: idx)
                    save()
                }
            }
        }

        // 7) Active Mode Passive Schedule & Distraction Away-Guard (Zero Double-Nagging!)
        evaluateActiveModeBackgroundRules(antigravityIsActive: antigravityIsActive, idleSec: idleSec, now: now)
    }

    private func fireStage(at idx: Int, now: Date, isSurpriseCaught: Bool = false, isStage3LoopFail: Bool = false) {
        data.alarms[idx].status = .ringing
        data.alarms[idx].lastFiredAt = now
        let rec = data.alarms[idx]
        let stage = max(1, min(3, rec.escalationStep))

        let text: String
        let voiceKey: String
        let loopMusic: Bool

        if isStage3LoopFail {
            text = "才过 \(rec.stage3VerifyMin) 分钟就没动静啦！抓包——闹钟音乐继续放起来咯！！"
            voiceKey = "alarm_followup_3"
            loopMusic = true
        } else if isSurpriseCaught {
            text = "突击检查！抓到啦——怎么没动静了呀？是不是又偷偷溜走摸鱼啦？💦"
            voiceKey = "alarm_surprise_caught"
            loopMusic = (stage >= 3)
        } else {
            switch stage {
            case 1:
                text = rec.customMessage ?? "叮咚～说好的「\(rec.label)」时间到啦，慢慢收个尾回来找本大小姐吧✨"
                voiceKey = "alarm_t0"
                loopMusic = false
            case 2:
                if let sn = rec.lastSnoozeMinutes, sn > 0 {
                    text = "刚才你自己说好再延长 \(sn) 分钟的，时间又到啦！赶紧回来吧，总不想违背跟自己的约定吧？💦"
                    voiceKey = "alarm_followup_2_snooze"
                } else {
                    text = "喂——已经过去 \(rec.followUpIntervalMin) 分钟啦！刚才约好的「\(rec.label)」你是不是故意装没听见呀？赶紧回来嘛💦"
                    voiceKey = "alarm_followup_2"
                }
                loopMusic = false
            default:
                let shouldLoop = ((rec.afterMaxMode ?? activeMode.afterMaxMode) == .loopStage3)
                if shouldLoop {
                    text = "哈——！第三次警告啦！！再不回来，本大小姐就一直放闹钟音乐吵你咯！！"
                    voiceKey = "alarm_followup_3"
                    loopMusic = true
                } else {
                    data.alarms[idx].status = .exhausted
                    text = "哼，连叫三次都不理我……本小姐宣布暂时休眠，等你忙完自己来哄我吧！"
                    voiceKey = "alarm_followup_3"
                    loopMusic = false
                }
            }
        }

        if loopMusic {
            stage3LoopStartedAt = now
            stage3LastInputSeenAt = now
        }
        appendHistory(kind: "alarm_stage_\(stage)", reason: "「\(rec.label)」第 \(stage)/3 阶段响铃", outcome: loopMusic ? "循环铃声中" : "等待回应")
        save()
        emitRespectingMic(.stageFire(data.alarms[idx], stage: stage, text: text, voiceKey: voiceKey, loopMusic: loopMusic))
    }

    // MARK: - Passive Mode Rules (Strictly Suppressed During Active Breaks!)

    private func evaluateActiveModeBackgroundRules(antigravityIsActive: Bool, idleSec: Double, now: Date) {
        guard !data.backgroundSchedulesPaused else { return }
        guard !isInQuietHours(data.quietHours, now: now) else { return }
        // Suppress passive nudges during ANY active alarm (within 4h) or ringing/provisional/verifying alarm!
        let hasActiveWorkBreak = data.alarms.contains { a in
            guard a.status.isActive else { return false }
            if a.status == .ringing || a.status == .awaitingFollowup || a.status == .provisionalWorking || a.status == .verifyingStage3 { return true }
            if (a.status == .scheduled || a.status == .snoozed) && a.triggerAt.timeIntervalSince(now) <= 14400.0 { return true }
            return false
        }
        guard !hasActiveWorkBreak else { return }
        if let lastP = lastPassiveNudgeDate, now.timeIntervalSince(lastP) < 3600.0 { return }

        let mode = activeMode
        // Note: Legacy `mode.scheduledTimes` retired in v1.0 — weekly `ScheduledAlarmRule` is the single recurring schedule engine!
        // Mode distractionAwayMin (`0` = off)
        if mode.distractionAwayMin > 0 && !antigravityIsActive {
            let awaySec = now.timeIntervalSince(lastAntigravityFrontmostDate)
            if awaySec >= Double(mode.distractionAwayMin) * 60.0 && idleSec < 120.0 {
                lastPassiveNudgeDate = now
                appendHistory(kind: "distraction_away", reason: "离开 Antigravity 达 \(mode.distractionAwayMin) 分钟", outcome: "已轻声唤回")
                save()
                emitRespectingMic(.passiveCompanionNudge(
                    reason: "离开 AG \(mode.distractionAwayMin)m",
                    text: "喂——你都在别的窗口逛了 \(mode.distractionAwayMin) 分钟啦，眼里还有没有本哈基米呀💦",
                    voiceKey: "nudge_distract"
                ))
            }
        }
    }

    // MARK: - Mac Sleep / Wake / Screen Lock / Antigravity Quit Lifecycle Handlers

    func handleSystemSleepOrLock(reason: String) {
        if stage3LoopStartedAt != nil || currentlyRingingAlarm != nil {
            stage3LoopStartedAt = nil
            onEvent?(.stopAudioNow)
            appendHistory(kind: "sleep_silence", reason: reason, outcome: "已自动静音")
            save()
        }
    }

    func handleSystemWake(now: Date = Date()) {
        var changed = false
        for i in data.alarms.indices where data.alarms[i].status == .scheduled || data.alarms[i].status == .snoozed {
            let pastSec = now.timeIntervalSince(data.alarms[i].triggerAt)
            if pastSec > 1800.0 {
                data.alarms[i].status = .missedDuringSleep
                clearCheckpoints(at: i)
                appendHistory(kind: "missed_sleep", reason: "休眠期间错过了「\(data.alarms[i].label)」", outcome: "已跳过防惊吓")
                changed = true
            } else if pastSec > 30.0 {
                if !data.alarms[i].quietHoursOverride && isInQuietHours(data.quietHours, now: now) {
                    data.alarms[i].status = .missedDuringSleep
                    clearCheckpoints(at: i)
                    appendHistory(kind: "missed_sleep", reason: "休眠期间错过「\(data.alarms[i].label)」（免打扰时段已静音跳过）", outcome: "已跳过防惊吓")
                    changed = true
                } else {
                    data.alarms[i].status = .ringing
                    data.alarms[i].lastFiredAt = now
                    changed = true
                    let rec = data.alarms[i]
                    appendHistory(kind: "wake_catchup", reason: "唤醒补响「\(rec.label)」", outcome: "轻声补提醒")
                    emitRespectingMic(.catchUpNotice(rec, "刚才电脑睡着啦！原本的「\(rec.label)」刚错过了几分钟，现在轻声补叫你哦～"))
                }
            }
        }
        if changed { save() }
    }

    func handleAntigravityTerminated() {
        guard data.quitPolicy == .silenceAndPause else { return }
        pauseAllForAntigravityClosed()
    }

    func handleAntigravityLaunched(now: Date = Date()) {
        var changed = false
        for i in data.alarms.indices {
            let st = data.alarms[i].status
            guard st == .pausedAgClosed || st == .scheduled || st == .snoozed else { continue }
            if now.timeIntervalSince(data.alarms[i].triggerAt) > 1800.0 {
                data.alarms[i].status = .missedWhileAgClosed
                clearCheckpoints(at: i)
                onCleanupCachedAudio?(data.alarms[i].cachedAudioFile)
                appendHistory(kind: "missed_ag_closed", reason: "Antigravity 关闭期间错过了「\(data.alarms[i].label)」", outcome: "超 30 分钟已归档")
                changed = true
            } else if st == .pausedAgClosed {
                data.alarms[i].status = .scheduled
                changed = true
            }
        }
        if changed { save() }
    }

    private func pauseAllForAntigravityClosed() {
        var changed = false
        if stage3LoopStartedAt != nil { stage3LoopStartedAt = nil; onEvent?(.stopAudioNow) }
        for i in data.alarms.indices {
            let st = data.alarms[i].status
            if st == .ringing || st == .awaitingFollowup || st == .provisionalWorking || st == .verifyingStage3
                || st == .scheduled || st == .snoozed {
                data.alarms[i].status = .pausedAgClosed
                changed = true
            }
        }
        if changed {
            onEvent?(.stopAudioNow)
            appendHistory(kind: "ag_closed_pause", reason: "Antigravity 已退出", outcome: "闹钟已静音休眠")
            save()
        }
    }

    // MARK: - Helpers

    private func emitRespectingMic(_ event: AlarmEngineEvent) {
        if isMicListening {
            deferredVoiceEvent = (event, Date())
        } else {
            onEvent?(event)
        }
    }

    private func resolveAlarmIndex(id: String?, preferRinging: Bool) -> Int? {
        if let exact = id, !exact.isEmpty, exact != "all", exact != "latest" {
            return data.alarms.firstIndex(where: { $0.id == exact && $0.status.isActive })
        }
        if preferRinging {
            if let r = data.alarms.firstIndex(where: { $0.status == .ringing }) { return r }
            if let a = data.alarms.firstIndex(where: { $0.status == .awaitingFollowup }) { return a }
        }
        return data.alarms.lastIndex(where: { $0.status.isActive })
    }

    private func clearCheckpoints(at idx: Int) {
        data.alarms[idx].nextFollowUpAt = nil
        data.alarms[idx].checkInAt = nil
        data.alarms[idx].surpriseCheckAt = nil
        data.alarms[idx].stage3VerifyAt = nil
    }

    private func systemIdleSeconds() -> Double {
        let anyInput = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    func isInQuietHours(_ quietRange: String, now: Date = Date()) -> Bool {
        let parts = quietRange.split(separator: "-").map { String($0).trimmingCharacters(in: .whitespaces) }
        guard parts.count == 2, let s = parseHHMM(parts[0]), let e = parseHHMM(parts[1]) else { return false }
        let cal = Calendar.current
        let cur = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        return s <= e ? (cur >= s && cur < e) : (cur >= s || cur < e)
    }

    private func parseHHMM(_ s: String) -> Int? {
        let p = s.split(separator: ":")
        guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]), (0..<24).contains(h), (0..<60).contains(m) else { return nil }
        return h * 60 + m
    }

    private func resolveWallClockTime(_ raw: String, now: Date) -> Date? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "：", with: ":")
        guard let mins = parseHHMM(cleaned) else { return nil }
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: now)
        comps.hour = mins / 60; comps.minute = mins % 60; comps.second = 0
        guard var target = cal.date(from: comps) else { return nil }
        if target <= now.addingTimeInterval(15.0) {
            target = cal.date(byAdding: .day, value: 1, to: target) ?? target
        }
        return target
    }
}
