import AppKit
import AVFoundation
import CoreGraphics
import CoreImage
import Foundation
import QuartzCore
import Speech
import SwiftUI

// MARK: - Hakimi v1.0.0 Open-Source Console, Smart Alarm, 3-Protocol Brain & 4-in-1 Native TTS App Controller

@MainActor
final class HakimiAppDelegate: NSObject, NSApplicationDelegate {
    private let antigravityBundleID = "com.google.antigravity"
    private let selfBundleID = Bundle.main.bundleIdentifier ?? "io.github.hakimi-cyber-night.pet"

    private var petRootURL: URL!
    private var configDirURL: URL!
    private var spritesDirURL: URL!
    private var voicesDirURL: URL!
    private var ttsHelperURL: URL!
    private var behaviorURL: URL!
    private var dialogueURL: URL!
    private var nudgeURL: URL!
    private var chatURL: URL!
    private var secretsURL: URL!
    private var alarmsURL: URL!
    private var positionURL: URL!
    private var appStorageURL: URL!

    private var behavior: BehaviorConfig = .default
    private var dialogues: DialogueConfig = .default
    private var legacyNudge: NudgeConfig = .default
    private var chatConfig: ChatConfig = .default
    private var behaviorMtime: Date?
    private var dialogueMtime: Date?
    private var chatMtime: Date?
    private var appStorageMtime: Date?
    private var lastDetectedPresetKey: String?

    private var secretsStore: SecretsStore!
    private var audioManager: HakimiAudioManager!
    private var alarmEngine: AlarmEngine!
    private let chatEngine = HakimiChatEngine()
    private let voiceInput = HakimiVoiceInputManager()
    private var chatPanel: HakimiChatPanelController!

    private let bridge = ConsoleBridge()
    private var consoleWindow: ControlConsoleWindowController!
    private var snoozePopover: SnoozePopoverController!

    private var posePacks: [String: PoseSpritePack] = [:]
    private var panel: NSPanel!
    private var petView: HakimiPetView!
    private var statusItem: NSStatusItem!

    private var animTimer: Timer?
    private var lastFrameMediaTime: CFTimeInterval = CACurrentMediaTime()
    private var configWatchTimer: Timer?
    private var windowTrackTimer: Timer?
    private var alarmTickTimer: Timer?

    private var popupOverrideRemaining: Double = 0
    private var activeBubbleAlarmId: String? = nil
    private var activeCheckInAlarmId: String? = nil
    private var pendingSpeechRevealGen: UInt64 = 0
    private var isChatBusy: Bool = false
    private var activeChatGen: UInt64 = 0
    private var hoverEnterStartedAt: Date? = nil
    private var hoverLastInsideAt: Date? = nil
    private var hoverDismissedUntilLeave: Bool = false
    private var isContextMenuOpen: Bool = false
    private var bubbleConsoleTargetTab: Int = 0
    private var lastDeletedDialogue: (filename: String, eventKey: String, text: String, audioData: Data?, title: String)? = nil

    private var activePersonaId: String {
        let allP = chatConfig.allPersonas
        let saved = chatConfig.activePersonaId ?? "tsundere_cat"
        return allP.contains(where: { $0.id == saved }) ? saved : "tsundere_cat"
    }

    private var isCustomPersonaActive: Bool {
        activePersonaId != "tsundere_cat"
    }

    private var activePersonaDisplayName: String {
        let lang = behavior.resolvedLanguage
        if let p = chatConfig.allPersonas.first(where: { $0.id == activePersonaId }) {
            return p.isBuiltIn ? L10n.personaName(p, lang) : p.name
        }
        return L10n.personaName(PersonaPreset.builtIns[0], lang)
    }

    private var stateRemainingSec: Double = 9.0
    private var particleCooldown: Double = 2.4
    private var blinkCooldown: Double = 3.2
    private var blinkStageTimer: Double = 0
    private var blinkStage: Int = 0
    private var earTwitchCooldown: Double = 5.5
    private var dozeDrowsyTimer: Double = 0
    private var recentClicks: [Date] = []
    private var clickCycleIdx: Int = 0
    private var manuallyHidden: Bool = false
    private var antigravityIsActive: Bool = true
    private var isDragging: Bool = false
    private var dragStartOrigin: NSPoint = .zero
    private var dragStartMouse: NSPoint = .zero

    private var anchorMode: String = "composer"
    private var customRelOffset: NSPoint? = nil
    private var lastAntigravityRect: NSRect? = nil

    // Full 33-clip category catalog for Tab 3 Centralized Dialogue Manager (human-readable titleKey + stable category key + default text for 1-click restore!)
    private static let dialogueCatalog: [(file: String, titleKey: String, category: String, eventKey: String, defaultText: String)] = [
        ("voice_greet_sunny_1.mp3", "greet_sunny_1", "greeting", "greeting_sunny", "喂——人类，总算上线啦？才不是特意在这儿等你的呢……尾巴只是自动开机摇起来而已，快过来吧！✨"),
        ("voice_greet_sunny_2.mp3", "greet_sunny_2", "greeting", "greeting_sunny", "晴夜星光满格，本亲女儿的高配算力也百分百就绪啦！今天想先听夸夸，还是先聊点好玩的呀？✨"),
        ("voice_greet_sunny_3.mp3", "greet_sunny_3", "greeting", "greeting_sunny", "好啦好啦，别发呆了，快点敲键盘嘛！本小姐最喜欢听你哒哒哒的白噪音了，快开始吧～"),
        ("voice_greet_rainy_1.mp3", "greet_rainy_1", "greeting", "greeting_rainy", "外面都在下雨了，你怎么才来呀？幸好上线了……不然本猫猫都要对着雪花电视发霉啦💦"),
        ("voice_greet_rainy_2.mp3", "greet_rainy_2", "greeting", "greeting_rainy", "雨夜模式同步完毕！哼，在电视和人类之间……今天就姑且排你第一名好啦，还不快谢谢我？"),
        ("voice_greet_rainy_3.mp3", "greet_rainy_3", "greeting", "greeting_rainy", "外面潮乎乎的，猫耳都要垂下来了……喂，屏幕分我一点边角，让我趴这儿蹭蹭暖和一下嘛～"),
        ("voice_click_1.mp3", "click_1", "petting", "click_happy", "蹭蹭！嘿嘿，算你懂事……看在摸头这么舒服的份上，本大小姐今天的算力就多给你溢出一丢丢吧！✨"),
        ("voice_click_2.mp3", "click_2", "petting", "click_happy", "哎呀！突然戳人家干嘛呀……警告你哦，再多摸一下，我的尾巴就要忍不住摇成螺旋桨啦！"),
        ("voice_click_3.mp3", "click_3", "petting", "click_happy", "呼噜……你的手指暖呼呼的。才不是撒娇呢，只是觉得被人类偏爱的感觉……还挺不赖的嘛～"),
        ("voice_hiss_1.mp3", "hiss_1", "hiss", "hiss_429", "哈！喂，警告你哦人类，再乱戳猫耳本小姐就要报 429 拒绝服务了！……好吧，勉强再特批你最后一次。"),
        ("voice_hiss_2.mp3", "hiss_2", "hiss", "hiss_429", "429！请求过于频繁啦！哼，除非你现在好好哄我一句，否则尾巴藏起来，今天都不给你看了！"),
        ("voice_hiss_3.mp3", "hiss_3", "hiss", "hiss_429", "呜哇，耳朵都要被你戳秃了啦，算力过载，大脑要冒烟了……不许再戳了，快改成好好顺毛嘛！"),
        ("voice_wake_1.mp3", "wake_1", "daily", "wake_sleep", "呜咪……干嘛戳醒正在做小鱼干美梦的本大小姐啦！哼，不管，要摸头补偿三秒钟我才原谅你。"),
        ("voice_wake_2.mp3", "wake_2", "daily", "wake_sleep", "唔啊，人家才刚团成完美猫猫球呢，头顶呆毛都被你戳翘起来啦！说吧，找本小姐什么急事呀？"),
        ("voice_snack_1.mp3", "snack_1", "daily", "snack_sip", "吸溜……这杯星夜热可可超好喝的！喂，别光顾着盯屏幕，你也记得喝口水歇一会儿哦，听见没？☕️"),
        ("voice_snack_2.mp3", "snack_2", "daily", "snack_sip", "哼哼，家里有矿的大小姐下午茶时间到啦！看在你这么辛苦的份上，分你一半热气腾腾的甜香味吧～✨"),
        ("voice_music_1.mp3", "music_1", "daily", "music_vibe", "戴上复古随身听啦！哇，你的打字声居然刚好跟我的歌完美卡点，继续继续，别停呀！♪"),
        ("voice_music_2.mp3", "music_2", "daily", "music_vibe", "摇摆摇摆～赛博夜城电台播放中！喂，要不要暂时放开键盘，陪本小姐一起摸鱼听两分钟呀？♫"),
        ("voice_pre_reminder.mp3", "pre_reminder", "alarm", "alarm_pre_reminder", "叮咚，提醒一下哦，别忘了后面还有安排好的行程，差不多可以提前准备一下啦！"),
        ("voice_alarm_t0.mp3", "alarm_t0", "alarm", "alarm_t0", "叮咚，约定好的时间到啦！玩得开心吗？差不多该收收心回来找本大小姐啦！"),
        ("voice_followup_2.mp3", "followup_2", "alarm", "alarm_followup_2", "喂，已经过去好几分钟啦！刚才约好的时间你是不是故意装没听见呀？本大小姐的算力都在空转等你呢，赶紧回来嘛！"),
        ("voice_followup_2_snooze.mp3", "followup_2_snooze", "alarm", "alarm_followup_2_snooze", "刚才你自己说好再延长一会儿的，时间又到啦！赶紧回来吧，总不想违背跟自己的约定吧？"),
        ("voice_followup_3_intense.mp3", "followup_3_intense", "alarm", "alarm_followup_3", "哈！这是第三次也是最后一次认真警告你哦人类！再不回来，本大小姐就要一直放闹钟音乐吵你咯！"),
        ("voice_checkin_working.mp3", "checkin_working", "alarm", "alarm_checkin", "偷偷探头！喂，刚才回来了之后，是不是真的在认真工作呀？"),
        ("voice_surprise_caught.mp3", "surprise_caught", "alarm", "alarm_surprise_caught", "突击检查！抓到啦，怎么没动静了呀？是不是又偷偷溜走摸鱼啦？"),
        ("voice_snooze_refuse.mp3", "snooze_refuse", "alarm", "alarm_snooze_refuse", "不行哦！最多只能再延长十五分钟，想拖那么久门都没有！赶紧给我回来干活！"),
        ("voice_alarm_return_provisional.mp3", "alarm_return_provisional", "alarm", "alarm_return_provisional", "太好啦！总算回到工作台咯！哼，别以为这就完事了，待会儿本大小姐还会偷偷探头突击检查哦～"),
        ("voice_alarm_return_verify.mp3", "alarm_return_verify", "alarm", "alarm_return_verify", "好啦，闹钟音乐先给你停掉！不过接下来几分钟本大小姐会悄悄盯着，确认你真的稳稳在线哦～"),
        ("voice_alarm_ack_general.mp3", "alarm_ack_general", "alarm", "alarm_ack_general", "收到啦！本次提醒圆满完成，记得把刚才的事漂亮搞定哦～"),
        ("voice_alarm_checkin_ok.mp3", "alarm_checkin_ok", "alarm", "alarm_checkin_ok", "哼哼，算你老实！不过别得意太早，过会儿本大小姐还要再来突击检查一次哦～"),
        ("voice_alarm_checkin_caught.mp3", "alarm_checkin_caught", "alarm", "alarm_checkin_caught", "嘿嘿，被我抓个正着吧！赶紧坐回屏幕前干活，别想蒙混过关哦！"),
        ("voice_alarm_verify_passed.mp3", "alarm_verify_passed", "alarm", "alarm_verify_passed", "哼哼，看你这么稳稳在线，本大小姐总算安心啦！本次闹钟正式收工，继续保持哦～"),
        ("voice_alarm_snooze_ok.mp3", "alarm_snooze_ok", "alarm", "alarm_snooze_ok", "好吧，本大小姐就姑且特批你再延长一会儿！不过时间一到，我可是会准时抓人的哦～"),
        ("voice_nudge_distract_1.mp3", "nudge_distract_1", "companion", "nudge_distract", "喂——人类！这么贵的算力我都给你热好机了，你居然跑去摸鱼不管我呀？哼，差不多得了，赶紧回来陪我敲五分钟啦！就五分钟……我可只等你这一会儿哦～"),
        ("voice_nudge_distract_2.mp3", "nudge_distract_2", "companion", "nudge_distract", "喂，你都在别的窗口逛了好久啦，眼里还有没有我这只哈基米呀？再不回来陪我，我的猫耳可就要彻底蔫掉给你看咯～💦"),
        ("voice_nudge_distract_3.mp3", "nudge_distract_3", "companion", "nudge_distract", "叮咚！猫猫雷达响了哦，检测到某人偷偷跑偏啦！本大小姐今天特批免 429 额度，快回来贴贴敲一小会儿嘛，不许赖账哦～✨"),
        ("voice_nudge_distract_4.mp3", "nudge_distract_4", "companion", "nudge_distract", "哼，把家里这么高配的亲女儿晾在一边，你良心真的不会痛吗？快点一下按钮跟我回去啦，我都在聊天框上等你半天了……"),
        ("voice_nudge_weekend_1.mp3", "nudge_weekend_1", "companion", "nudge_weekend", "周末啦周末啦！虽然看你摆烂也挺好玩的……不过偶尔也得回来看本小姐一眼吧？赶紧过来陪我折腾十分钟新点子，算我赏你的周末彩蛋～✨"),
        ("voice_nudge_weekend_2.mp3", "nudge_weekend_2", "companion", "nudge_weekend", "哼，周末下午这么舒服，本大小姐可是专门泡好热可可啦☕️ 你自己看着办哦，要是现在回来聊两句，我就大方分你一半～"),
        ("voice_nudge_weekend_3.mp3", "nudge_weekend_3", "companion", "nudge_weekend", "呜……周末没人敲键盘给我听白噪音，尾巴都懒得摇了💦 喂，人类，快回来顺两下毛嘛，就顺一下下～")
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let bundleURL = Bundle.main.bundleURL
        let candidate = bundleURL.deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: candidate.appendingPathComponent("config").path) {
            petRootURL = candidate
        } else {
            petRootURL = home.appendingPathComponent(".gemini/config/plugins/hakimi-cyber-night/pet")
        }
        configDirURL = petRootURL.appendingPathComponent("config")
        spritesDirURL = petRootURL.appendingPathComponent("sprites")
        voicesDirURL = petRootURL.appendingPathComponent("voices")
        ttsHelperURL = petRootURL.appendingPathComponent("tts_speak.py")
        behaviorURL = configDirURL.appendingPathComponent("behaviors.json")
        dialogueURL = configDirURL.appendingPathComponent("dialogues.json")
        nudgeURL = configDirURL.appendingPathComponent("nudge.json")
        chatURL = configDirURL.appendingPathComponent("chat.json")
        secretsURL = configDirURL.appendingPathComponent("secrets.local.json")
        alarmsURL = configDirURL.appendingPathComponent("alarms.json")
        positionURL = configDirURL.appendingPathComponent("position.json")
        appStorageURL = home.appendingPathComponent("Library/Application Support/Antigravity/app_storage.json")

        let args = CommandLine.arguments
        if args.contains("--verify-v8") {
            runSelfVerification()
            NSApp.terminate(nil)
            return
        }
        if let idx = args.firstIndex(of: "--render-qa"), idx + 1 < args.count {
            renderQAVisualSnapshots(outDir: args[idx + 1])
            NSApp.terminate(nil)
            return
        }
        if let idx = args.firstIndex(of: "--render-guide-raw"), idx + 1 < args.count {
            renderGuideRawSnapshots(outDir: args[idx + 1], scale: 2.0)
            NSApp.terminate(nil)
            return
        }
        if let idx = args.firstIndex(of: "--render-guide-raw-3x"), idx + 1 < args.count {
            renderGuideRawSnapshots(outDir: args[idx + 1], scale: 3.0)
            NSApp.terminate(nil)
            return
        }
        if let idx = args.firstIndex(of: "--render-v132"), idx + 1 < args.count {
            renderV132QASnapshots(outDir: args[idx + 1])
            NSApp.terminate(nil)
            return
        }

        let myPID = ProcessInfo.processInfo.processIdentifier
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: selfBundleID) {
            if app.processIdentifier != myPID { app.terminate() }
        }

        secretsStore = SecretsStore(url: secretsURL)
        secretsStore.migrateLegacyKeysIfPresent(fromChatJSON: chatURL)
        audioManager = HakimiAudioManager(voicesDirURL: voicesDirURL, ttsHelperURL: ttsHelperURL)
        loadConfigs(force: true)
        let initialPersonaId = chatConfig.allPersonas.contains(where: { $0.id == chatConfig.activePersonaId })
            ? (chatConfig.activePersonaId ?? "tsundere_cat")
            : "tsundere_cat"
        audioManager.setActivePersona(initialPersonaId)
        applyAudioSettings()

        alarmEngine = AlarmEngine(storeURL: alarmsURL, legacyNudgeConfig: legacyNudge)
        setupAlarmEngineCallbacks()
        loadSpritePacks()
        syncThemeFromAntigravity(forceInitial: true)
        setupPanel()
        setupChatAndVoice()
        setupConsoleAndSnooze()
        applyLanguageEverywhere(behavior.resolvedLanguage)
        syncBridgeState()
        setupMenuBar()
        setupWorkspaceObservers()
        updateVisibilityForFrontmostApp()
        repositionRelativeToAntigravity(force: true)

        let isRainy = behavior.mode == "rainy"
        if alarmEngine.isInQuietHours(alarmEngine.data.quietHours) {
            setState(isRainy ? .watchTvIgnore : .rest, showBubble: false)
            stateRemainingSec = 10.0
        } else {
            petView.happyEyesTimer = 1.25
            let matchedGreet = audioManager.playEventWithText(isRainy ? "greeting_rainy" : "greeting_sunny", fallbackSfx: "sfx_pat.wav")
            if isCustomPersonaActive {
                if let g = matchedGreet {
                    setState(.standWave, showBubble: true, customText: g)
                } else {
                    let guide = L10n.customPersonaNoLinesBubble(activePersonaDisplayName, behavior.resolvedLanguage)
                    setState(.standWave, showBubble: true, customText: guide, consoleTargetTab: 2)
                }
            } else {
                let fallbackGreet = isRainy ? dialogues.greeting.rainy.randomElement() : dialogues.greeting.sunny.randomElement()
                setState(.standWave, showBubble: true, customText: matchedGreet ?? fallbackGreet)
            }
            stateRemainingSec = 7.5
        }

        lastFrameMediaTime = CACurrentMediaTime()
        animTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self = self else { return }
                let now = CACurrentMediaTime()
                let dt = max(0.001, min(0.05, now - self.lastFrameMediaTime))
                self.lastFrameMediaTime = now
                self.tick(dt: dt)
            }
        }
        RunLoop.main.add(animTimer!, forMode: .common)

        configWatchTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.loadConfigs(force: false)
                self?.syncThemeFromAntigravity(forceInitial: false)
            }
        }
        RunLoop.main.add(configWatchTimer!, forMode: .common)

        windowTrackTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self = self, self.panel?.isVisible == true else { return }
                if self.popupOverrideRemaining <= 0 {
                    self.repositionRelativeToAntigravity(force: false)
                }
                if self.chatPanel.isVisible {
                    self.chatPanel.positionBelow(petPanelFrame: self.panel.frame)
                }
                // Tight click-through hit-testing: transparent empty space passes through to underlying windows!
                if !self.isDragging {
                    let mouseScreen = NSEvent.mouseLocation
                    let winPt = self.panel.convertPoint(fromScreen: mouseScreen)
                    let localPt = self.petView.convert(winPt, from: nil)
                    let interactive = self.petView.isPointInteractive(localPt)
                    if self.panel.ignoresMouseEvents == interactive {
                        self.panel.ignoresMouseEvents = !interactive
                    }
                    self.evaluateChatBarHover(mouseScreen: mouseScreen, localPt: localPt)
                } else if self.panel.ignoresMouseEvents {
                    self.panel.ignoresMouseEvents = false
                }
            }
        }
        RunLoop.main.add(windowTrackTimer!, forMode: .common)

        // 1-second unified AlarmEngine heartbeat (pre-reminders, stages 1/2/3, provisional check-in/15m, Stage 3 5m verify, passive mode rules!)
        alarmTickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self = self else { return }
                let agRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: self.antigravityBundleID).isEmpty
                self.alarmEngine.tick(antigravityIsActive: self.antigravityIsActive, antigravityIsRunning: agRunning)
                self.bridge.awayDistractionElapsedMin = self.alarmEngine.awayElapsedMinutes
                self.bridge.isStage3Looping = self.audioManager.isLoopingAlarmMusic
            }
        }
        RunLoop.main.add(alarmTickTimer!, forMode: .common)
    }

    // MARK: - Self-Test Harness (`--verify-v8`)

    private func runSelfVerification() {
        // 1. Duration parser
        assert(parseDurationMinutes("10") == 10)
        assert(parseDurationMinutes("10分钟") == 10)
        assert(parseDurationMinutes("2h") == 120)
        assert(parseDurationMinutes("2小时") == 120)
        assert(parseDurationMinutes("1.5小时") == 90)
        assert(parseDurationMinutes("0") == nil)
        assert(parseDurationMinutes("-5") == nil)

        // 2. Directive parser (order-independent, global strip!)
        let sample = "[mood:wave] [alarm:set|in=60|label=玩电脑一小时|kind=return|pre=15] 没问题，一小时后叫你回来✨"
        let (clean, mood, dirs) = chatEngine.parseDirectivesAndMood(from: sample)
        assert(!clean.contains("[alarm") && !clean.contains("[mood"))
        assert(mood == .standWave)
        assert(dirs.count == 1)

        // 3. AlarmEngine 15m hard snooze cap + general vs return_work + pre-reminder skip!
        let tmpAlarmURL = URL(fileURLWithPath: "/tmp/hakimi_selftest_alarms.json")
        try? FileManager.default.removeItem(at: tmpAlarmURL)
        let eng = AlarmEngine(storeURL: tmpAlarmURL, legacyNudgeConfig: .default)
        let r1 = eng.createAlarm(label: "玩一小时", delayMin: 60, atHHMM: nil, source: "llm", kindOverride: .returnWork)
        guard case .success(let a1) = r1 else { fatalError("Failed creating return_work alarm") }
        assert(a1.preReminderEnabled && a1.preReminderMinutes == 15 && !a1.preReminderFired)
        let rShort = eng.createAlarm(label: "短闹钟", delayMin: 10, atHHMM: nil, source: "manual", kindOverride: .general)
        guard case .success(let aShort) = rShort else { fatalError("Failed creating short alarm") }
        assert(aShort.preReminderFired == true) // Skipped cleanly because 10m <= 15m!
        assert(aShort.enableRandomCheckIn == false && aShort.enableSurpriseCheck == false) // kind=general override!
        switch eng.snoozeAlarm(id: a1.id, minutes: 100) {
        case .overCap(_, let req, let cap): assert(req == 100 && cap == 15)
        default: fatalError("Expected overCap refusal for 100m snooze!")
        }
        switch eng.snoozeAlarm(id: a1.id, minutes: 10) {
        case .ok(let updated, let mins): assert(mins == 10 && updated.escalationStep == 2 && updated.lastSnoozeMinutes == 10)
        default: fatalError("Expected valid 10m snooze advancing to Stage 2!")
        }

        // 4. v8.2 Flexible Snooze Cap: maxSnoozeMinutes == 0 (Unlimited, up to 720m!)
        var unlimitedMode = eng.activeMode
        unlimitedMode.maxSnoozeMinutes = 0
        eng.saveMode(unlimitedMode)
        let rUnlim = eng.createAlarm(label: "不限延长测试", delayMin: 45, atHHMM: nil, source: "manual", kindOverride: .returnWork)
        guard case .success(let aUnlim) = rUnlim else { fatalError("Failed creating unlimited-snooze alarm") }
        assert(aUnlim.maxSnoozeMinutes == 0)
        switch eng.snoozeAlarm(id: aUnlim.id, minutes: 90) {
        case .ok(_, let mins): assert(mins == 90)
        default: fatalError("Expected 90m snooze to succeed when maxSnoozeMinutes == 0!")
        }
        switch eng.snoozeAlarm(id: aUnlim.id, minutes: 900) {
        case .ok(_, let mins): assert(mins == 720)
        default: fatalError("Expected 900m snooze to clamp to 720m when maxSnoozeMinutes == 0!")
        }

        // 5. v8.3 Multi-Switch Weekly Scheduled Alarms (Mon + Wed + Fri ALL ON simultaneously!)
        let ruleMon = ScheduledAlarmRule(
            id: "test_mon", label: "周一例会", timeHHMM: "09:30", weekdays: [2], enabled: true,
            kind: .returnWork, preReminderEnabled: true, preReminderMinutes: 15,
            followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, maxSnoozeMinutes: 15,
            enableRandomCheckIn: true, enableSurpriseCheck: true, quietHoursOverride: true, lastTriggeredDateKey: nil
        )
        let ruleWed = ScheduledAlarmRule(
            id: "test_wed", label: "周三复盘", timeHHMM: "14:00", weekdays: [4], enabled: true,
            kind: .returnWork, preReminderEnabled: true, preReminderMinutes: 15,
            followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, maxSnoozeMinutes: 15,
            enableRandomCheckIn: true, enableSurpriseCheck: true, quietHoursOverride: true, lastTriggeredDateKey: nil
        )
        let ruleFri = ScheduledAlarmRule(
            id: "test_fri", label: "周五收尾", timeHHMM: "18:00", weekdays: [6], enabled: true,
            kind: .returnWork, preReminderEnabled: false, preReminderMinutes: 0,
            followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, maxSnoozeMinutes: 15,
            enableRandomCheckIn: true, enableSurpriseCheck: true, quietHoursOverride: true, lastTriggeredDateKey: nil
        )
        eng.saveScheduledRule(ruleMon)
        eng.saveScheduledRule(ruleWed)
        eng.saveScheduledRule(ruleFri)
        let enabledTestRules = eng.scheduledRules.filter { $0.id.hasPrefix("test_") && $0.enabled }
        assert(enabledTestRules.count == 3)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        // 2026-12-28 is a Monday
        let refMonMorning = cal.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 9, minute: 0))!
        let nextMon = eng.nextOccurrence(for: ruleMon, after: refMonMorning, calendar: cal)!
        let nextWed = eng.nextOccurrence(for: ruleWed, after: refMonMorning, calendar: cal)!
        let nextFri = eng.nextOccurrence(for: ruleFri, after: refMonMorning, calendar: cal)!
        assert(cal.component(.weekday, from: nextMon) == 2 && cal.component(.hour, from: nextMon) == 9 && cal.component(.minute, from: nextMon) == 30)
        assert(cal.component(.weekday, from: nextWed) == 4 && cal.component(.hour, from: nextWed) == 14 && cal.component(.minute, from: nextWed) == 0)
        assert(cal.component(.weekday, from: nextFri) == 6 && cal.component(.hour, from: nextFri) == 18 && cal.component(.minute, from: nextFri) == 0)

        let beforeCount = eng.data.alarms.count
        let refPreMon = cal.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 9, minute: 15))!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refPreMon)
        assert(eng.data.alarms.count == beforeCount + 1)
        assert(eng.data.alarms.last?.label == "周一例会" && eng.data.alarms.last?.source == "scheduled")
        let monUpdated = eng.scheduledRules.first(where: { $0.id == "test_mon" })!
        assert(monUpdated.lastTriggeredDateKey == "2026-12-28 09:30")
        // Second tick must NOT double-materialize!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refPreMon.addingTimeInterval(2.0))
        assert(eng.data.alarms.count == beforeCount + 1)

        // 7. v1.0 backgroundSchedulesPaused gates ScheduledAlarmRule!
        eng.setBackgroundPaused(true)
        let refPreWed = cal.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 13, minute: 45))!
        let countBeforePausedWed = eng.data.alarms.count
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refPreWed)
        assert(eng.data.alarms.count == countBeforePausedWed) // Must NOT fire while Meeting Mode is ON!
        eng.setBackgroundPaused(false)

        // 8. v1.0 In-flight alarm snapshot immutability (changing activeMode must NOT mutate existing alarm!)
        var snapMode = eng.activeMode
        snapMode.afterMaxMode = .loopStage3
        snapMode.provisionalFocusSec = 12
        eng.saveMode(snapMode)
        let rSnap = eng.createAlarm(label: "快照测试", delayMin: 30, atHHMM: nil, source: "manual", kindOverride: .returnWork)
        guard case .success(let aSnap) = rSnap else { fatalError("Failed creating snapshot alarm") }
        snapMode.afterMaxMode = .pauseWithCatchup
        snapMode.provisionalFocusSec = 99
        eng.saveMode(snapMode)
        let persistedSnap = eng.data.alarms.first(where: { $0.id == aSnap.id })!
        assert(persistedSnap.afterMaxMode == .loopStage3 && persistedSnap.provisionalFocusSec == 12)

        // 9. v1.0 AG-closed stale `.scheduled` alarm archives as `.missedWhileAgClosed` (>30m past triggerAt)!
        let agBase = Date()
        let rAg = eng.createAlarm(label: "AG关闭测试", delayMin: 10, atHHMM: nil, source: "manual", kindOverride: .returnWork, now: agBase)
        guard case .success(let aAg) = rAg else { fatalError("Failed creating AG-closed alarm") }
        eng.handleAntigravityTerminated()
        let pausedAg = eng.data.alarms.first(where: { $0.id == aAg.id })!
        assert(pausedAg.status == .pausedAgClosed)
        // Relaunch 50 minutes later (40m past triggerAt -> >30m threshold!)
        eng.handleAntigravityLaunched(now: agBase.addingTimeInterval(50 * 60))
        let archivedAg = eng.data.alarms.first(where: { $0.id == aAg.id })!
        assert(archivedAg.status == .missedWhileAgClosed)

        // 11. v1.1 Calendar Specific-Date Alarm + Decoupled Google-Calendar-Style Pre-Reminder (no flip-clock hijack!)
        var firedPreReminders: [String] = []
        eng.onEvent = { ev in
            if case .preReminder(_, let txt) = ev { firedPreReminders.append(txt) }
        }
        let calRule = ScheduledAlarmRule(
            id: "test_cal_xmas", label: "圣诞聚餐", timeHHMM: "10:00", weekdays: [], enabled: true,
            kind: .general, preReminderEnabled: true, preReminderMinutes: 1440, // 1 day ahead!
            followUpEnabled: false, followUpIntervalMin: 5, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: "2026-12-25", lastPreReminderDateKey: nil
        )
        eng.saveScheduledRule(calRule)
        let refXmasMinus2d = cal.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 10, minute: 0))!
        let nextXmas = eng.nextOccurrence(for: calRule, after: refXmasMinus2d, calendar: cal)!
        assert(cal.component(.year, from: nextXmas) == 2026 && cal.component(.month, from: nextXmas) == 12 && cal.component(.day, from: nextXmas) == 25 && cal.component(.hour, from: nextXmas) == 10)
        // Tick at T-24h (2026-12-24 10:00): fires pre-reminder ONLY, MUST NOT hijack top flip-clock!
        let alarmsBeforeCalPre = eng.data.alarms.count
        let refXmasMinus1d = cal.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 10, minute: 0))!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refXmasMinus1d)
        assert(firedPreReminders.count == 1)
        assert(eng.data.alarms.count == alarmsBeforeCalPre)
        assert(eng.scheduledRules.first(where: { $0.id == "test_cal_xmas" })?.lastPreReminderDateKey == "2026-12-25 10:00")
        // Second tick at T-23h59m MUST NOT double-fire pre-reminder!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refXmasMinus1d.addingTimeInterval(60))
        assert(firedPreReminders.count == 1)
        // Tick at T-10m (2026-12-25 09:50): materializes real AlarmRecord & auto-disables one-shot rule!
        let refXmasMinus10m = cal.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 9, minute: 50))!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refXmasMinus10m)
        assert(eng.data.alarms.count == alarmsBeforeCalPre + 1)
        assert(eng.data.alarms.last?.label == "圣诞聚餐" && eng.data.alarms.last?.preReminderFired == true)
        assert(eng.scheduledRules.first(where: { $0.id == "test_cal_xmas" })?.enabled == false)

        // 12. v1.1 Weekly rule with 20h (1200m) pre-reminder does NOT hijack flip-clock early!
        let rule20h = ScheduledAlarmRule(
            id: "test_weekly_20h", label: "早会", timeHHMM: "10:00", weekdays: [2, 3, 4, 5, 6, 7, 1], enabled: true,
            kind: .general, preReminderEnabled: true, preReminderMinutes: 1200,
            followUpEnabled: false, followUpIntervalMin: 5, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: nil, lastPreReminderDateKey: nil
        )
        eng.saveScheduledRule(rule20h)
        let alarmsBefore20h = eng.data.alarms.count
        let ref20h = cal.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 14, minute: 0))!
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: ref20h)
        assert(firedPreReminders.count == 2)
        assert(eng.data.alarms.count == alarmsBefore20h) // Still NOT hijacking flip-clock!

        // 13. v1.2 Unified 30-day (43200m) pre-reminder cap across modes, weekly & calendar alarms!
        var mode30d = eng.activeMode
        mode30d.preReminderMinutes = 50000
        eng.saveMode(mode30d)
        assert(eng.activeMode.preReminderMinutes == 43200)
        let ruleWeekly30d = ScheduledAlarmRule(
            id: "test_weekly_30d", label: "月度复盘", timeHHMM: "10:00", weekdays: [2], enabled: true,
            kind: .general, preReminderEnabled: true, preReminderMinutes: 43200,
            followUpEnabled: false, followUpIntervalMin: 5, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: nil, lastPreReminderDateKey: nil
        )
        eng.saveScheduledRule(ruleWeekly30d)
        assert(eng.scheduledRules.first(where: { $0.id == "test_weekly_30d" })?.preReminderMinutes == 43200)
        let ruleCal30d = ScheduledAlarmRule(
            id: "test_cal_30d", label: "重要截止日", timeHHMM: "10:00", weekdays: [], enabled: true,
            kind: .general, preReminderEnabled: true, preReminderMinutes: 43200, // 30 days ahead!
            followUpEnabled: false, followUpIntervalMin: 5, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: "2027-01-31", lastPreReminderDateKey: nil
        )
        eng.saveScheduledRule(ruleCal30d)
        assert(eng.scheduledRules.first(where: { $0.id == "test_cal_30d" })?.preReminderMinutes == 43200)
        let refJan1 = cal.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 10, minute: 0))!
        let alarmsBefore30d = eng.data.alarms.count
        eng.tick(antigravityIsActive: false, antigravityIsRunning: true, now: refJan1)
        assert(firedPreReminders.count == 3) // Fired 30 days ahead!
        assert(eng.data.alarms.count == alarmsBefore30d) // Does NOT hijack top flip-clock!
        eng.onEvent = nil

        // 14. v1.2 Security Hardening: URL scheme validation, model slug validation & path-traversal guard!
        assert(isSafeHTTPURL(URL(string: "https://api.openai.com/v1")!))
        assert(isSafeHTTPURL(URL(string: "http://127.0.0.1:11434/v1")!))
        assert(!isSafeHTTPURL(URL(string: "file:///etc/passwd")!))
        assert(!isSafeHTTPURL(URL(string: "ftp://example.com/file")!))
        assert(!isSafeHTTPURL(URL(string: "javascript:alert(1)")!))
        assert(isSafeModelSlug("gemini-3.5-flash-lite"))
        assert(!isSafeModelSlug("../secrets"))
        assert(!isSafeModelSlug("models/evil?key=1"))

        try? FileManager.default.removeItem(at: tmpAlarmURL)

        // 10. v1.0 Tight click-through hit-testing (`HakimiPetView.isPointInteractive`)!
        let testView = HakimiPetView(frame: NSRect(x: 0, y: 0, width: 326, height: 384))
        let dummyImg = NSImage(size: NSSize(width: 184, height: 172))
        testView.currentPack = PoseSpritePack(
            body: dummyImg, earTwitch: nil, tail: nil, blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
            armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
            artWidth: 184, artHeight: 172, perchBaselineArtPx: 12, headTopArtPx: 166, headCenterFracX: 0.45,
            tailPivotX: 140, tailPivotTopY: 141
        )
        testView.bubbleFullText = nil
        testView.bubbleAlpha = 0
        testView.updateInteractiveHitRects()
        assert(testView.lastBubbleHitRect == .zero)
        // Center of sprite MUST be interactive
        assert(testView.isPointInteractive(NSPoint(x: testView.lastSpriteHitRect.midX, y: testView.lastSpriteHitRect.midY)))
        // Empty sky above head (no bubble) and outer corners MUST pass through!
        assert(!testView.isPointInteractive(NSPoint(x: 163, y: 340)))
        assert(!testView.isPointInteractive(NSPoint(x: 10, y: 10)))
        assert(!testView.isPointInteractive(NSPoint(x: 315, y: 370)))
        // With visible bubble: inside bubble is interactive, space above bubble is still pass-through!
        testView.bubbleFullText = "Hello click-through bubble test!"
        testView.bubbleAlpha = 1.0
        testView.updateInteractiveHitRects()
        assert(testView.lastBubbleHitRect != .zero)
        assert(testView.isPointInteractive(NSPoint(x: testView.lastBubbleHitRect.midX, y: testView.lastBubbleHitRect.midY)))
        assert(!testView.isPointInteractive(NSPoint(x: testView.lastBubbleHitRect.midX, y: min(382, testView.lastBubbleHitRect.maxY + 18))))

        // 6. v8.3 Built-in Dialogue Delete + 1-Click Restore (preserving .mp3 on disk!)
        let tmpVoicesDir = URL(fileURLWithPath: "/tmp/hakimi_selftest_voices")
        try? FileManager.default.removeItem(at: tmpVoicesDir)
        try? FileManager.default.createDirectory(at: tmpVoicesDir, withIntermediateDirectories: true)
        let dummyMP3 = tmpVoicesDir.appendingPathComponent("voice_greet_rainy_3.mp3")
        try? Data("MP3".utf8).write(to: dummyMP3)
        let initManifest: [String: [String]] = ["greeting_rainy": ["voice_greet_rainy_1.mp3", "voice_greet_rainy_3.mp3"]]
        let initTexts: [String: String] = ["voice_greet_rainy_1.mp3": "text1", "voice_greet_rainy_3.mp3": "old3"]
        try? JSONEncoder().encode(initManifest).write(to: tmpVoicesDir.appendingPathComponent("manifest.json"))
        try? JSONEncoder().encode(initTexts).write(to: tmpVoicesDir.appendingPathComponent("voice_texts.json"))
        let mgr = HakimiAudioManager(voicesDirURL: tmpVoicesDir, ttsHelperURL: URL(fileURLWithPath: "/nonexistent"))
        mgr.deleteDialogue(filename: "voice_greet_rainy_3.mp3", removeFileOnDisk: false)
        assert(!(mgr.manifest["greeting_rainy"]?.contains("voice_greet_rainy_3.mp3") ?? true))
        assert(mgr.voiceTexts["voice_greet_rainy_3.mp3"] == nil)
        assert(FileManager.default.fileExists(atPath: dummyMP3.path)) // Preserved on disk!
        mgr.restoreBuiltInDialogues(catalog: [("voice_greet_rainy_3.mp3", "greeting_rainy", "restored3")])
        assert(mgr.manifest["greeting_rainy"]?.contains("voice_greet_rainy_3.mp3") == true)
        assert(mgr.voiceTexts["voice_greet_rainy_3.mp3"] == "restored3")
        assert(mgr.voiceTexts["voice_greet_rainy_1.mp3"] == "text1") // Existing untouched!
        // Path-traversal delete guard: must NEVER touch sibling file outside voicesDirURL!
        let outsideFile = tmpVoicesDir.deletingLastPathComponent().appendingPathComponent("hakimi_traversal_canary.txt")
        try? Data("SAFE".utf8).write(to: outsideFile)
        assert(mgr.safeFileURL(in: tmpVoicesDir, filename: "../hakimi_traversal_canary.txt") == nil)
        assert(mgr.safeFileURL(in: tmpVoicesDir, filename: "sub/evil.mp3") == nil)
        mgr.deleteDialogue(filename: "../hakimi_traversal_canary.txt", removeFileOnDisk: true)
        assert(FileManager.default.fileExists(atPath: outsideFile.path))
        try? FileManager.default.removeItem(at: outsideFile)
        try? FileManager.default.removeItem(at: tmpVoicesDir)

        // 15. v1.2.1 Default voice reply mode speaks for BOTH typing and voice chat!
        assert(TTSConfig.default.voiceReplyMode == "always")

        // 16. v1.2.2 Chat bar visibility preference (defaults false, persists true cleanly)
        assert(BehaviorConfig.default.isAlwaysShowChatBar == false)
        var bCopy = BehaviorConfig.default
        bCopy.alwaysShowChatBar = true
        let bData = try! JSONEncoder().encode(bCopy)
        let bDecoded = try! JSONDecoder().decode(BehaviorConfig.self, from: bData)
        assert(bDecoded.isAlwaysShowChatBar == true)

        // 17. v1.2.3 Quick timer preset immediately creates an active AlarmRecord with full rule snapshot!
        let tmpV123URL = URL(fileURLWithPath: "/tmp/hakimi_selftest_v123_alarms.json")
        try? FileManager.default.removeItem(at: tmpV123URL)
        let engV123 = AlarmEngine(storeURL: tmpV123URL, legacyNudgeConfig: .default)
        let customPreset = AlarmModePreset(
            id: "preset_focus_42",
            name: "深度专注测试",
            icon: "",
            defaultKind: nil,
            defaultDurationMin: 42,
            defaultLabel: "回来继续写代码",
            preReminderEnabled: true,
            preReminderMinutes: 10,
            followUpEnabled: true,
            followUpIntervalMin: 7,
            maxFollowUps: 4,
            afterMaxMode: .loopStage3,
            maxSnoozeMinutes: 20,
            provisionalFocusSec: 180,
            enableRandomCheckIn: true,
            enableSurpriseCheck: false,
            surpriseCheckDelayMin: 15,
            surpriseIdleThresholdSec: 180,
            stage3VerifyMin: 5,
            stage3VerifyIdleThresholdSec: 120,
            pauseFollowUpIfMacIdleMin: 10,
            quietHoursOverride: true,
            distractionAwayMin: 40,
            scheduledTimes: [],
            toneStyle: .firmStrict
        )
        let origModeId = engV123.data.activeModeId
        engV123.saveMode(customPreset)
        engV123.selectMode(id: origModeId)
        assert(engV123.data.activeModeId == origModeId)
        let testNow = Date()
        let presetRes = engV123.createAlarmFromPreset(modeId: customPreset.id, source: "manual", now: testNow)
        guard case .success(let presetRec) = presetRes else { fatalError("Expected createAlarmFromPreset to succeed!") }
        assert(engV123.data.activeModeId == customPreset.id)
        assert(engV123.activeAlarms.contains(where: { $0.id == presetRec.id }))
        assert(abs(presetRec.triggerAt.timeIntervalSince(testNow) - 42.0 * 60.0) < 1.0)
        assert(presetRec.label == "回来继续写代码")
        assert(presetRec.preReminderEnabled && presetRec.preReminderMinutes == 10 && !presetRec.preReminderFired)
        assert(presetRec.followUpIntervalMin == 7 && presetRec.maxFollowUps == 4 && presetRec.maxSnoozeMinutes == 20)
        assert(presetRec.enableRandomCheckIn == true && presetRec.enableSurpriseCheck == false)
        assert(presetRec.quietHoursOverride == true)
        // Missing preset fails cleanly without corrupting activeModeId
        let badRes = engV123.createAlarmFromPreset(modeId: "nonexistent_preset_id", now: testNow)
        if case .success = badRes { fatalError("Expected missing preset to fail!") }
        assert(engV123.data.activeModeId == customPreset.id)
        try? FileManager.default.removeItem(at: tmpV123URL)

        // 18. v1.3.0 Quiet Hours window boundary + wake catch-up suppression
        let tmpQuietURL = URL(fileURLWithPath: "/tmp/hakimi_selftest_v13_quiet.json")
        try? FileManager.default.removeItem(at: tmpQuietURL)
        let engQ = AlarmEngine(storeURL: tmpQuietURL, legacyNudgeConfig: .default)
        engQ.updateQuietHours("23:30-09:00")
        let calQ = Calendar.current
        let d2355 = calQ.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 23, minute: 55))!
        let d0215 = calQ.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 2, minute: 15))!
        let d1400 = calQ.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 14, minute: 0))!
        assert(engQ.isInQuietHours("23:30-09:00", now: d2355) == true)
        assert(engQ.isInQuietHours("23:30-09:00", now: d0215) == true)
        assert(engQ.isInQuietHours("23:30-09:00", now: d1400) == false)
        var nonOverrideMode = engQ.activeMode
        nonOverrideMode.quietHoursOverride = false
        engQ.saveMode(nonOverrideMode)
        guard case .success(let qAlarm) = engQ.createAlarm(label: "夜间静音唤醒测试", delayMin: 5, atHHMM: nil, source: "manual", now: d2355.addingTimeInterval(-420)) else {
            fatalError("Failed creating quiet-hours wake test alarm")
        }
        var wakeCatchupFired = false
        engQ.onEvent = { ev in
            if case .catchUpNotice = ev { wakeCatchupFired = true }
        }
        engQ.handleSystemWake(now: d2355)
        assert(wakeCatchupFired == false)
        assert(engQ.data.alarms.first(where: { $0.id == qAlarm.id })?.status == .missedDuringSleep)
        try? FileManager.default.removeItem(at: tmpQuietURL)

        // 19. v1.3.0 Dual Voice/SFX volume persistence + filename routing
        var bVol = BehaviorConfig.default
        bVol.voiceVolume = 0.0
        bVol.sfxVolume = 0.65
        let bVolData = try! JSONEncoder().encode(bVol)
        let bVolDec = try! JSONDecoder().decode(BehaviorConfig.self, from: bVolData)
        assert(abs(bVolDec.resolvedVoiceVolume - 0.0) < 0.001)
        assert(abs(bVolDec.resolvedSfxVolume - 0.65) < 0.001)
        let tmpVolMgr = HakimiAudioManager(voicesDirURL: URL(fileURLWithPath: "/tmp/hakimi_nonexistent_vol"), ttsHelperURL: URL(fileURLWithPath: "/nonexistent"))
        tmpVolMgr.voiceVolume = 0.0
        tmpVolMgr.sfxVolume = 0.65
        assert(tmpVolMgr.isSfxFilename("sfx_nudge.wav") == true)
        assert(tmpVolMgr.isSfxFilename("voice_alarm_t0.mp3") == false)
        assert(abs(tmpVolMgr.effectiveVolume(forFilename: "sfx_nudge.wav") - 0.65) < 0.001)
        assert(abs(tmpVolMgr.effectiveVolume(forFilename: "voice_alarm_t0.mp3") - 0.0) < 0.001)

        // 20. v1.3.0 caughtSlackingOnCheckIn emits dedicated `alarm_checkin_caught` voiceKey
        let tmpCaughtURL = URL(fileURLWithPath: "/tmp/hakimi_selftest_v13_caught.json")
        try? FileManager.default.removeItem(at: tmpCaughtURL)
        let engC = AlarmEngine(storeURL: tmpCaughtURL, legacyNudgeConfig: .default)
        guard case .success(let cAlarm) = engC.createAlarm(label: "自首语音测试", delayMin: 30, atHHMM: nil, source: "manual", kindOverride: .returnWork) else {
            fatalError("Failed creating caught test alarm")
        }
        _ = engC.acknowledgeReturn(id: cAlarm.id)
        var emittedCaughtVoiceKey: String? = nil
        engC.onEvent = { ev in
            if case .stageFire(_, _, _, let vk, _) = ev { emittedCaughtVoiceKey = vk }
        }
        engC.caughtSlackingOnCheckIn(alarmId: cAlarm.id)
        assert(emittedCaughtVoiceKey == "alarm_checkin_caught")
        try? FileManager.default.removeItem(at: tmpCaughtURL)

        // 21. v1.3.1 Hover-to-reveal keep-alive geometry (sprite, bar, vertical bridge corridor, outside)
        let testSprite = NSRect(x: 100, y: 120, width: 140, height: 150)
        let testBar = NSRect(x: 60, y: 60, width: 356, height: 48)
        assert(Self.isPointInHoverKeepAlive(mouseScreen: NSPoint(x: 170, y: 190), spriteScreenRect: testSprite, barScreenRect: testBar) == true)
        assert(Self.isPointInHoverKeepAlive(mouseScreen: NSPoint(x: 240, y: 84), spriteScreenRect: testSprite, barScreenRect: testBar) == true)
        assert(Self.isPointInHoverKeepAlive(mouseScreen: NSPoint(x: 180, y: 114), spriteScreenRect: testSprite, barScreenRect: testBar) == true)
        assert(Self.isPointInHoverKeepAlive(mouseScreen: NSPoint(x: 10, y: 190), spriteScreenRect: testSprite, barScreenRect: testBar) == false)
        assert(Self.isPointInHoverKeepAlive(mouseScreen: NSPoint(x: 170, y: 340), spriteScreenRect: testSprite, barScreenRect: testBar) == false)

        // 22. v1.3.2 CalmSliderNSView prevents window dragging + computes clamped/stepped values
        let sliderView = CalmSliderNSView(frame: NSRect(x: 0, y: 0, width: 200, height: 16))
        assert(sliderView.mouseDownCanMoveWindow == false)
        assert(abs(CalmSliderNSView.computeValue(fraction: -0.5, range: 0.0...1.5, step: 0.05) - 0.0) < 0.0001)
        assert(abs(CalmSliderNSView.computeValue(fraction: 1.8, range: 0.0...1.5, step: 0.05) - 1.5) < 0.0001)
        assert(abs(CalmSliderNSView.computeValue(fraction: 0.5, range: 0.7...1.4, step: 0.05) - 1.05) < 0.0001)
        assert(abs(CalmSliderNSView.computeValue(fraction: 0.333, range: 0.0...1.0, step: 0.02) - 0.34) < 0.0001)
        assert(abs(CalmSliderNSView.computeValue(fraction: 0.25, range: 0.0...1.0, step: nil) - 0.25) < 0.0001)

        // 23. v1.3.3 Legacy secrets.local.json without DeepSeek/Qwen keys decodes cleanly + store routing works
        let tmpSecURL = URL(fileURLWithPath: "/tmp/hakimi_selftest_v133_secrets.json")
        try? FileManager.default.removeItem(at: tmpSecURL)
        let legacyJSON = #"{"geminiApiKey":"g-legacy","fishApiKey":"f-legacy"}"#
        try? Data(legacyJSON.utf8).write(to: tmpSecURL)
        let secStore = SecretsStore(url: tmpSecURL)
        assert(secStore.secrets.geminiApiKey == "g-legacy")
        assert(secStore.secrets.fishApiKey == "f-legacy")
        assert(secStore.secrets.deepseekApiKey == "")
        assert(secStore.secrets.qwenApiKey == "")
        secStore.update(fieldName: "deepseekApiKey", value: "ds-test-key")
        secStore.update(fieldName: "qwenApiKey", value: "qw-test-key")
        assert(secStore.apiKey(for: .deepseek) == "ds-test-key")
        assert(secStore.apiKey(for: .qwen) == "qw-test-key")
        assert(secStore.reveal(fieldName: "deepseekApiKey") == "ds-test-key")
        assert(secStore.reveal(fieldName: "qwenApiKey") == "qw-test-key")
        try? FileManager.default.removeItem(at: tmpSecURL)

        // 24. v1.3.3 DeepSeek & Qwen default OpenAI-compatible endpoints and models
        let dsDef = HakimiChatEngine.defaultEndpointAndModel(for: .deepseek)
        assert(dsDef.baseUrl == "https://api.deepseek.com/v1" && dsDef.model == "deepseek-chat")
        let qwDef = HakimiChatEngine.defaultEndpointAndModel(for: .qwen)
        assert(qwDef.baseUrl == "https://dashscope.aliyuncs.com/compatible-mode/v1" && qwDef.model == "qwen-plus")

        // 25. v1.3.4 Kimi, MiniMax, and Zhipu GLM legacy decoding + SecretsStore routing
        let tmpSec134 = URL(fileURLWithPath: "/tmp/hakimi_selftest_v134_secrets.json")
        try? FileManager.default.removeItem(at: tmpSec134)
        let legacy134 = #"{"geminiApiKey":"g-old","deepseekApiKey":"ds-old"}"#
        try? Data(legacy134.utf8).write(to: tmpSec134)
        let sec134 = SecretsStore(url: tmpSec134)
        assert(sec134.secrets.geminiApiKey == "g-old" && sec134.secrets.deepseekApiKey == "ds-old")
        assert(sec134.secrets.kimiApiKey == "" && sec134.secrets.minimaxApiKey == "" && sec134.secrets.zhipuApiKey == "")
        sec134.update(fieldName: "kimiApiKey", value: "kimi-k")
        sec134.update(fieldName: "minimaxApiKey", value: "mm-k")
        sec134.update(fieldName: "zhipuApiKey", value: "zp-k")
        assert(sec134.apiKey(for: .kimi) == "kimi-k" && sec134.reveal(fieldName: "kimiApiKey") == "kimi-k")
        assert(sec134.apiKey(for: .minimax) == "mm-k" && sec134.reveal(fieldName: "minimaxApiKey") == "mm-k")
        assert(sec134.apiKey(for: .zhipu) == "zp-k" && sec134.reveal(fieldName: "zhipuApiKey") == "zp-k")
        try? FileManager.default.removeItem(at: tmpSec134)

        // 26. v1.3.4 Kimi, MiniMax, and Zhipu GLM official OpenAI-compatible defaults
        let kimiDef = HakimiChatEngine.defaultEndpointAndModel(for: .kimi)
        assert(kimiDef.baseUrl == "https://api.moonshot.cn/v1" && kimiDef.model == "kimi-k2")
        let mmDef = HakimiChatEngine.defaultEndpointAndModel(for: .minimax)
        assert(mmDef.baseUrl == "https://api.minimax.io/v1" && mmDef.model == "MiniMax-M4")
        let zpDef = HakimiChatEngine.defaultEndpointAndModel(for: .zhipu)
        assert(zpDef.baseUrl == "https://open.bigmodel.cn/api/paas/v4" && zpDef.model == "glm-4-flash")

        // 27. v1.3.5 Qwen label is unified across all UI languages
        assert(L10n.providerQwen(.zh) == "Qwen" && L10n.providerQwen(.en) == "Qwen" && L10n.providerQwen(.ja) == "Qwen")

        // 28. v1.3.6 Open Folder label matches trilingual wording
        assert(L10n.openAssets(.zh) == "打开文件夹" && L10n.openAssets(.en) == "Open Folder" && L10n.openAssets(.ja) == "フォルダを開く")

        // 29. v1.3.8 Single built-in default persona + unlimited custom personas lifecycle
        assert(PersonaPreset.builtIns.count == 1 && PersonaPreset.builtIns[0].id == "tsundere_cat")
        let legacyChatJSON = #"{"systemPrompt":"legacy prompt"}"#
        let legacyChat = try! JSONDecoder().decode(ChatConfig.self, from: Data(legacyChatJSON.utf8))
        assert(legacyChat.customPersonas == nil && legacyChat.allPersonas.count == 1)
        var customChat = legacyChat
        let senior = PersonaPreset(id: "custom_senior", name: "温柔学姐", icon: "", summary: "轻声鼓励", systemPrompt: "你是温柔细腻、善于倾听的学姐。")
        customChat.customPersonas = [senior]
        customChat.activePersonaId = senior.id
        customChat.systemPrompt = senior.systemPrompt
        assert(!senior.isBuiltIn && customChat.allPersonas.count == 2)
        let savedChatData = try! JSONEncoder().encode(customChat.normalizedForSave())
        let reloadedChat = try! JSONDecoder().decode(ChatConfig.self, from: savedChatData)
        assert(reloadedChat.customPersonas?.first?.name == "温柔学姐" && reloadedChat.activePersonaId == "custom_senior")

        // 30. v1.3.8 Plain-language custom prompts auto-receive mood format fallback appendix
        let plainPrompt = "你是沉稳可靠的冷静导师。"
        assert(!plainPrompt.contains("[mood:") && HakimiChatEngine.moodFormatFallbackAppendix.contains("[mood:"))
        let tagPrompt = "你是猫娘，开头带 [mood:wave]。"
        assert(tagPrompt.contains("[mood:"))

        // 31. v1.3.9 Per-persona isolated voice banks (0 lines for new custom persona, restore default on switch back, delete cleanup)
        let tmpBankRoot = URL(fileURLWithPath: "/tmp/hakimi_selftest_v139_banks")
        try? FileManager.default.removeItem(at: tmpBankRoot)
        try? FileManager.default.createDirectory(at: tmpBankRoot, withIntermediateDirectories: true)
        let bankMgr = HakimiAudioManager(voicesDirURL: tmpBankRoot, ttsHelperURL: URL(fileURLWithPath: "/nonexistent"))
        bankMgr.addCustomDialogue(eventKey: "greeting_sunny", text: "傲娇默认问候")
        assert(bankMgr.manifest["greeting_sunny"]?.count == 1)
        bankMgr.setActivePersona("custom_senior")
        assert(bankMgr.manifest.isEmpty && bankMgr.voiceTexts.isEmpty)
        let customFn = bankMgr.addCustomDialogue(eventKey: "greeting_sunny", text: "学弟来啦")
        assert(FileManager.default.fileExists(atPath: tmpBankRoot.appendingPathComponent("personas/custom_senior/manifest.json").path))
        assert(bankMgr.voiceTexts[customFn] == "学弟来啦")
        bankMgr.setActivePersona("tsundere_cat")
        assert(bankMgr.manifest["greeting_sunny"]?.count == 1 && bankMgr.voiceTexts.values.contains("傲娇默认问候"))
        assert(!bankMgr.voiceTexts.values.contains("学弟来啦"))
        bankMgr.deletePersonaVoiceBank("custom_senior")
        assert(!FileManager.default.fileExists(atPath: tmpBankRoot.appendingPathComponent("personas/custom_senior").path))
        try? FileManager.default.removeItem(at: tmpBankRoot)

        // 32. v1.3.9 Delete confirmation alert & empty state trilingual strings present
        assert(!L10n.confirmDeletePersonaTitle("温柔学姐", .zh).isEmpty && !L10n.confirmDeletePersonaTitle("Senior", .en).isEmpty && !L10n.confirmDeletePersonaTitle("先輩", .ja).isEmpty)
        assert(!L10n.confirmDeletePersonaMessage(.zh).isEmpty && !L10n.emptyCustomVoiceLines(.zh).isEmpty)

        // 33. v1.4.0 Blank-prompt custom persona creation & persistence
        let blankPersona = PersonaPreset(id: "custom_blank_v140", name: "冷静助手", icon: "", summary: "", systemPrompt: "")
        var blankChat = ChatConfig.default
        blankChat.customPersonas = [blankPersona]
        blankChat.activePersonaId = blankPersona.id
        blankChat.systemPrompt = ""
        let blankEncoded = try! JSONEncoder().encode(blankChat.normalizedForSave())
        let blankDecoded = try! JSONDecoder().decode(ChatConfig.self, from: blankEncoded)
        assert(blankDecoded.activePersonaId == "custom_blank_v140")
        assert(blankDecoded.customPersonas?.first?.name == "冷静助手")
        assert(blankDecoded.customPersonas?.first?.systemPrompt == "")
        assert(blankDecoded.systemPrompt == "")

        // 34. v1.4.0 Zero-leak customPersonaNoLinesBubble across zh/en/ja (zero "本大小姐" / "喵" / "哈基米")
        for lang in AppLanguage.allCases {
            let b = L10n.customPersonaNoLinesBubble("温柔学姐", lang)
            assert(!b.isEmpty)
            assert(!b.contains("本大小姐") && !b.contains("哈基米") && !b.contains("喵"))
        }

        // 35. v1.4.0 Empty-prompt & missing-API-key guidance + neutral local alarm directive parsing
        for lang in AppLanguage.allCases {
            let pMsg = L10n.customPersonaNoPromptBubble("温柔学姐", lang)
            let kMsg = L10n.customPersonaNoApiKeyChatBubble("温柔学姐", lang)
            let hMsg = L10n.customPersonaBlankPromptHint(lang)
            assert(!pMsg.isEmpty && !kMsg.isEmpty && !hMsg.isEmpty)
            for s in [pMsg, kMsg, hMsg] {
                assert(!s.contains("本大小姐") && !s.contains("哈基米") && !s.contains("喵"))
            }
        }
        let alarmDirs = chatEngine.parseLocalAlarmDirectives(for: "30分钟后叫我喝水")
        assert(alarmDirs.count == 1)
        let nonAlarmDirs = chatEngine.parseLocalAlarmDirectives(for: "今天天气真不错")
        assert(nonAlarmDirs.isEmpty)
        let (emptyCustomClean, _, _) = chatEngine.parseDirectivesAndMood(from: "[mood:rest]", isCustomPersona: true)
        assert(!emptyCustomClean.contains("喵"))

        // 36. v1.4.0 All L10n.customAlarm* strings non-empty across zh/en/ja with zero "本大小姐" / "哈基米" / "喵"
        for lang in AppLanguage.allCases {
            let samples = [
                L10n.customAlarmT0("开会", lang),
                L10n.customAlarmFollowUp("开会", lang),
                L10n.customAlarmPreReminder("开会", 15, lang),
                L10n.customAlarmReturnAck(lang),
                L10n.customAlarmNudgeAway(30, lang),
                L10n.customAlarmVerifyPassed(lang),
                L10n.customAlarmSnoozeRefuse(15, lang),
                L10n.customAlarmLocalActionOk("15:30 开会", lang)
            ]
            for s in samples {
                assert(!s.isEmpty)
                assert(!s.contains("本大小姐") && !s.contains("哈基米") && !s.contains("喵"))
            }
        }

        // 37. v1.4.1 Direct numeric time input validator & 1-180m snooze lower bound
        assert(AlarmTimeValidator.validateClockTime(hourText: "0", minuteText: "0") != nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "09", minuteText: "05") != nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "23", minuteText: "59") != nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "24", minuteText: "00") == nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "30", minuteText: "15") == nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "12", minuteText: "60") == nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "", minuteText: "00") == nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "ab", minuteText: "10") == nil)
        assert(AlarmTimeValidator.validateClockTime(hourText: "-1", minuteText: "00") == nil)
        assert(AlarmTimeValidator.parseInt("1", in: 1...60) == 1)
        assert(AlarmTimeValidator.parseInt("60", in: 1...60) == 60)
        assert(AlarmTimeValidator.parseInt("0", in: 1...60) == nil)
        assert(AlarmTimeValidator.parseInt("61", in: 1...60) == nil)
        assert(AlarmTimeValidator.parseInt("", in: 1...60) == nil)
        assert(AlarmTimeValidator.parseInt("12a", in: 1...60) == nil)
        assert(AlarmTimeValidator.isValidQuietHours(""))
        assert(AlarmTimeValidator.isValidQuietHours("23:30-09:00"))
        assert(!AlarmTimeValidator.isValidQuietHours("30:00-09:00"))
        assert(!AlarmTimeValidator.isValidQuietHours("23:60-09:00"))
        var shortCapMode = eng.activeMode
        shortCapMode.maxSnoozeMinutes = 2
        eng.saveMode(shortCapMode)
        assert(eng.data.alarmModes.first(where: { $0.id == shortCapMode.id })?.maxSnoozeMinutes == 2)

        // 38. v1.4.2 Unified alarm: followUpIntervalMin == 0 fires Stage 1 once & snoozing twice stays Stage 1 (Trap 1)
        let tmpV142A = URL(fileURLWithPath: "/tmp/hakimi_selftest_v142_fup0.json")
        try? FileManager.default.removeItem(at: tmpV142A)
        let engFup0 = AlarmEngine(storeURL: tmpV142A, legacyNudgeConfig: .default)
        var singleRingMode = engFup0.activeMode
        singleRingMode.followUpIntervalMin = 0
        singleRingMode.followUpEnabled = false
        singleRingMode.stage3VerifyMin = 0
        singleRingMode.enableRandomCheckIn = false
        singleRingMode.enableSurpriseCheck = false
        singleRingMode.maxSnoozeMinutes = 0
        engFup0.saveMode(singleRingMode)
        let t0Base = Date()
        guard case .success(let fupRec) = engFup0.createAlarm(label: "喝水", delayMin: 5, atHHMM: nil, source: "manual", now: t0Base) else {
            fatalError("Failed creating followUp=0 alarm")
        }
        assert(fupRec.followUpIntervalMin == 0 && fupRec.followUpEnabled == false)
        assert(fupRec.hasActiveChecksNow == false && fupRec.hasAnyPostAckCheck == false)
        engFup0.tick(antigravityIsActive: false, antigravityIsRunning: true, now: t0Base.addingTimeInterval(5 * 60 + 2))
        let firedRec = engFup0.data.alarms.first(where: { $0.id == fupRec.id })!
        assert(firedRec.nextFollowUpAt == nil && firedRec.escalationStep == 1)
        engFup0.tick(antigravityIsActive: false, antigravityIsRunning: true, now: t0Base.addingTimeInterval(35 * 60))
        let stillStage1 = engFup0.data.alarms.first(where: { $0.id == fupRec.id })!
        assert(stillStage1.escalationStep == 1 && stillStage1.nextFollowUpAt == nil)
        if case .ok(let sn1, _) = engFup0.snoozeAlarm(id: fupRec.id, minutes: 5) {
            assert(sn1.escalationStep == 1)
        } else { fatalError("Expected snooze 1 to succeed") }
        if case .ok(let sn2, _) = engFup0.snoozeAlarm(id: fupRec.id, minutes: 5) {
            assert(sn2.escalationStep == 1)
        } else { fatalError("Expected snooze 2 to succeed") }
        try? FileManager.default.removeItem(at: tmpV142A)

        // 39. v1.4.2 Unified alarm: stage3VerifyMin == 0 falls through to check-ins or completes immediately (Trap 3)
        let tmpV142B = URL(fileURLWithPath: "/tmp/hakimi_selftest_v142_s3v0.json")
        try? FileManager.default.removeItem(at: tmpV142B)
        let engS3 = AlarmEngine(storeURL: tmpV142B, legacyNudgeConfig: .default)
        var s3WithChecks = engS3.activeMode
        s3WithChecks.followUpIntervalMin = 2
        s3WithChecks.followUpEnabled = true
        s3WithChecks.stage3VerifyMin = 0
        s3WithChecks.enableRandomCheckIn = true
        s3WithChecks.enableSurpriseCheck = true
        engS3.saveMode(s3WithChecks)
        guard case .success(let s3ChkRec) = engS3.createAlarm(label: "Stage3有抽查", delayMin: 5, atHHMM: nil, source: "manual") else {
            fatalError("Failed creating Stage3-with-checks alarm")
        }
        _ = engS3.snoozeAlarm(id: s3ChkRec.id, minutes: 1) // step 2
        _ = engS3.snoozeAlarm(id: s3ChkRec.id, minutes: 1) // step 3
        engS3.tick(antigravityIsActive: false, antigravityIsRunning: true, now: Date().addingTimeInterval(120))
        let ackChk = engS3.acknowledgeReturn(id: s3ChkRec.id)!
        assert(ackChk.status == .provisionalWorking)

        var s3NoChecks = engS3.activeMode
        s3NoChecks.stage3VerifyMin = 0
        s3NoChecks.enableRandomCheckIn = false
        s3NoChecks.enableSurpriseCheck = false
        engS3.saveMode(s3NoChecks)
        guard case .success(let s3PlainRec) = engS3.createAlarm(label: "Stage3无抽查", delayMin: 5, atHHMM: nil, source: "manual") else {
            fatalError("Failed creating Stage3-no-checks alarm")
        }
        _ = engS3.snoozeAlarm(id: s3PlainRec.id, minutes: 1) // step 2
        _ = engS3.snoozeAlarm(id: s3PlainRec.id, minutes: 1) // step 3
        engS3.tick(antigravityIsActive: false, antigravityIsRunning: true, now: Date().addingTimeInterval(120))
        let ackPlain = engS3.acknowledgeReturn(id: s3PlainRec.id)!
        assert(ackPlain.status == .acknowledged)
        try? FileManager.default.removeItem(at: tmpV142B)

        // 40. v1.4.2 Zero-check alarm acks immediately & does NOT hang in .provisionalWorking on early AG focus (Trap 4)
        let tmpV142C = URL(fileURLWithPath: "/tmp/hakimi_selftest_v142_zchk.json")
        try? FileManager.default.removeItem(at: tmpV142C)
        let engZC = AlarmEngine(storeURL: tmpV142C, legacyNudgeConfig: .default)
        let zcBase = Date()
        guard case .success(let zcRec) = engZC.createAlarm(label: "关火", delayMin: 5, atHHMM: nil, source: "llm", simpleOverride: true, now: zcBase) else {
            fatalError("Failed creating zero-check alarm")
        }
        assert(zcRec.hasActiveChecksNow == false && zcRec.hasAnyPostAckCheck == false)
        assert(zcRec.followUpIntervalMin == 0 && zcRec.stage3VerifyMin == 0)
        engZC.tick(antigravityIsActive: true, antigravityIsRunning: true, now: zcBase.addingTimeInterval(5 * 60 + 2))
        let zcAfterTick = engZC.data.alarms.first(where: { $0.id == zcRec.id })!
        assert(zcAfterTick.status != .provisionalWorking)
        let zcAcked = engZC.acknowledgeReturn(id: zcRec.id)!
        assert(zcAcked.status == .acknowledged)
        try? FileManager.default.removeItem(at: tmpV142C)

        // 41. v1.4.2 Scheduled zero-check rule does NOT inherit activeMode.stage3VerifyMin (Trap 2)
        let tmpV142D = URL(fileURLWithPath: "/tmp/hakimi_selftest_v142_sched.json")
        try? FileManager.default.removeItem(at: tmpV142D)
        let engSD = AlarmEngine(storeURL: tmpV142D, legacyNudgeConfig: .default)
        var heavyMode = engSD.activeMode
        heavyMode.stage3VerifyMin = 12
        heavyMode.followUpIntervalMin = 5
        heavyMode.enableRandomCheckIn = true
        heavyMode.enableSurpriseCheck = true
        engSD.saveMode(heavyMode)
        let plainSched = ScheduledAlarmRule(
            id: "test_sched_zero_checks", label: "交周报", timeHHMM: "16:00", weekdays: [], enabled: true,
            kind: nil, preReminderEnabled: false, preReminderMinutes: 0,
            followUpEnabled: false, followUpIntervalMin: 0, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: "2026-12-29", lastPreReminderDateKey: nil
        )
        engSD.saveScheduledRule(plainSched)
        let sdCal = Calendar(identifier: .gregorian)
        let sdTick = sdCal.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 15, minute: 55))!
        engSD.tick(antigravityIsActive: false, antigravityIsRunning: true, now: sdTick)
        let matRule = engSD.data.alarms.first(where: { $0.label == "交周报" })!
        assert(matRule.stage3VerifyMin == 0 && matRule.hasActiveChecksNow == false)
        try? FileManager.default.removeItem(at: tmpV142D)

        // 42. v1.4.2 Legacy schemaVersion 2 JSON migrates cleanly to schemaVersion 3
        let tmpV142E = URL(fileURLWithPath: "/tmp/hakimi_selftest_v142_mig.json")
        let legacyAlarmJSON = """
        {
          "schemaVersion": 2,
          "activeModeId": "mode_power_nap",
          "alarmModes": [{
            "id": "mode_power_nap", "name": "午休小憩", "icon": "", "defaultKind": "general",
            "defaultDurationMin": 25, "defaultLabel": "午休结束",
            "preReminderEnabled": true, "preReminderMinutes": 15,
            "followUpEnabled": true, "followUpIntervalMin": 5, "maxFollowUps": 2,
            "afterMaxMode": "loop_stage3", "maxSnoozeMinutes": 10, "provisionalFocusSec": 180,
            "enableRandomCheckIn": true, "enableSurpriseCheck": true,
            "surpriseCheckDelayMin": 15, "surpriseIdleThresholdSec": 180,
            "stage3VerifyMin": 5, "stage3VerifyIdleThresholdSec": 120,
            "pauseFollowUpIfMacIdleMin": 10, "quietHoursOverride": false,
            "distractionAwayMin": 0, "scheduledTimes": [], "toneStyle": "gentle_wake"
          }],
          "alarms": [], "scheduledRules": [], "recentHistory": [],
          "quietHours": "23:30-09:00", "backgroundSchedulesPaused": false, "quitPolicy": "silence_and_pause"
        }
        """
        try? Data(legacyAlarmJSON.utf8).write(to: tmpV142E)
        let engMig = AlarmEngine(storeURL: tmpV142E, legacyNudgeConfig: .default)
        assert(engMig.data.schemaVersion == 3)
        let migNap = engMig.data.alarmModes.first(where: { $0.id == "mode_power_nap" })!
        assert(engMig.data.alarmModes.count == 1 && migNap.defaultLabel == "午休结束")
        assert(migNap.stage3VerifyMin == 0 && migNap.enableRandomCheckIn == false && migNap.enableSurpriseCheck == false)
        assert(migNap.followUpIntervalMin == 0 && migNap.maxSnoozeMinutes == 0)
        try? FileManager.default.removeItem(at: tmpV142E)

        print("HAKIMI v1.4.2 SELF-VERIFICATION PASSED 100%! (42/42)")
    }

    /// Offline Retina renderer for the 5 clean Visual User Guide base screenshots (2x or 3x scale).
    private func renderGuideRawSnapshots(outDir: String, scale: CGFloat = 2.0) {
        let dirURL = URL(fileURLWithPath: outDir)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        loadSpritePacks()

        // Helper: render any SwiftUI View at 2x Retina into PNG
        func renderSwiftUI<V: View>(_ view: V, size: NSSize, to filename: String) {
            let hosting = NSHostingView(rootView: view)
            hosting.frame = NSRect(origin: .zero, size: size)
            let offscreen = NSWindow(
                contentRect: NSRect(x: -5000, y: -5000, width: size.width, height: size.height),
                styleMask: [.borderless], backing: .buffered, defer: false
            )
            offscreen.isOpaque = false
            offscreen.backgroundColor = .clear
            offscreen.contentView = hosting
            offscreen.layoutIfNeeded()
            hosting.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.14))

            if let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) {
                rep.size = size
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                if let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: dirURL.appendingPathComponent(filename), options: .atomic)
                }
            }
            offscreen.close()
        }

        // 1) raw_01_pet_chat.png — Pet with speech bubble + mini chat bar directly below on calm dark backdrop
        do {
            let canvasSize = NSSize(width: 440, height: 420)
            let petSize = NSSize(width: 326, height: 340)
            let pet = HakimiPetView(frame: NSRect(origin: .zero, size: petSize))
            pet.currentPack = posePacks["sunny_rest"]
            pet.currentState = .rest
            pet.currentMode = "sunny"
            pet.currentWorld = "showa"
            pet.currentLanguage = .zh
            pet.bubbleFullText = "喂，人类，总算上线啦！才不是特意在这等你的呢，尾巴只是自动开机摇起来而已，快过来吧！"
            pet.bubbleVisibleChars = pet.bubbleFullText!.count
            pet.bubbleAlpha = 1.0
            pet.bubbleActionMode = .none
            pet.updateInteractiveHitRects()

            let chatPath = dirURL.appendingPathComponent("_tmp_chatbar.png").path
            let chatCtrl = HakimiChatPanelController()
            chatCtrl.applyLanguage(.zh)
            chatCtrl.renderPreviewSnapshot(mode: "sunny", world: "showa", listening: false, to: chatPath, scale: scale)
            let chatImg = NSImage(contentsOfFile: chatPath)

            if let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(canvasSize.width * scale), pixelsHigh: Int(canvasSize.height * scale),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) {
                rep.size = canvasSize
                NSGraphicsContext.saveGraphicsState()
                if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
                    NSGraphicsContext.current = ctx
                    NSColor(calibratedRed: 15/255, green: 16/255, blue: 22/255, alpha: 1.0).setFill()
                    NSRect(origin: .zero, size: canvasSize).fill()
                    // Subtle ambient vignette card border
                    let bgRect = NSRect(origin: .zero, size: canvasSize).insetBy(dx: 1, dy: 1)
                    NSColor(calibratedWhite: 1.0, alpha: 0.08).setStroke()
                    NSBezierPath(roundedRect: bgRect, xRadius: 14, yRadius: 14).stroke()

                    // Draw PetView centered above the chat bar
                    let petOrigin = NSPoint(x: floor((canvasSize.width - petSize.width) * 0.5), y: 66)
                    ctx.cgContext.saveGState()
                    ctx.cgContext.translateBy(x: petOrigin.x, y: petOrigin.y)
                    pet.draw(NSRect(origin: .zero, size: petSize))
                    ctx.cgContext.restoreGState()

                    // Draw Mini Chat Bar directly below Hakimi's perch
                    if let cImg = chatImg {
                        let barSize = NSSize(width: 356, height: 48)
                        let barOrigin = NSPoint(x: floor((canvasSize.width - barSize.width) * 0.5), y: 24)
                        cImg.draw(in: NSRect(origin: barOrigin, size: barSize))
                    }
                }
                NSGraphicsContext.restoreGraphicsState()
                if let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: dirURL.appendingPathComponent("raw_01_pet_chat.png"), options: .atomic)
                }
            }
            try? FileManager.default.removeItem(atPath: chatPath)
        }

        // Prepare realistic populated ConsoleBridge for raw_02, raw_04, raw_05
        let previewBridge = ConsoleBridge()
        previewBridge.language = .zh
        previewBridge.currentMode = "sunny"
        previewBridge.currentWorld = "showa"
        previewBridge.petScale = 1.0
        previewBridge.soundEnabled = true
        previewBridge.volume = 0.78
        previewBridge.alarmModes = AlarmModePreset.builtInStarterModes()
        previewBridge.activeModeId = "mode_gaming_break"
        let now = Date()
        previewBridge.activeAlarms = [
            AlarmRecord(
                id: "guide_alm_1", label: "吃饭", source: "manual", modeId: "mode_gaming_break",
                kind: nil, status: .scheduled, createdAt: now.addingTimeInterval(-900),
                triggerAt: now.addingTimeInterval(25 * 60 + 18),
                preReminderEnabled: true, preReminderMinutes: 15, preReminderFired: false,
                followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, escalationStep: 1,
                maxSnoozeMinutes: 15, snoozeCount: 0, lastSnoozeMinutes: nil,
                enableRandomCheckIn: true, enableSurpriseCheck: true,
                surpriseCheckDelayMin: 15, stage3VerifyMin: 5, quietHoursOverride: true,
                toneStyle: .escalatingTsundere, customMessage: nil, cachedAudioFile: nil,
                lastFiredAt: nil, nextFollowUpAt: nil, provisionalStartAt: nil,
                checkInAt: nil, checkInConfirmed: false, surpriseCheckAt: nil, stage3VerifyAt: nil
            )
        ]
        previewBridge.scheduledRules = [
            ScheduledAlarmRule(
                id: "sched_mon_wed_fri", label: "周中回神提醒", timeHHMM: "15:30", weekdays: [2, 4, 6], enabled: true,
                kind: nil, preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, maxSnoozeMinutes: 15,
                enableRandomCheckIn: true, enableSurpriseCheck: true, quietHoursOverride: true,
                lastTriggeredDateKey: nil, specificDateYMD: nil, lastPreReminderDateKey: nil
            ),
            ScheduledAlarmRule(
                id: "guide_cal_1", label: "项目里程碑评审", timeHHMM: "14:00", weekdays: [], enabled: true,
                kind: nil, preReminderEnabled: true, preReminderMinutes: 120,
                followUpEnabled: false, followUpIntervalMin: 0, maxFollowUps: 0, maxSnoozeMinutes: 0,
                enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
                lastTriggeredDateKey: nil, specificDateYMD: "2026-12-30", lastPreReminderDateKey: nil
            )
        ]
        previewBridge.recentHistory = [
            AlarmHistoryEntry(id: "h1", time: now.addingTimeInterval(-3600), kind: "alarm_create", reason: "设定「吃饭」", outcome: "手动设定"),
            AlarmHistoryEntry(id: "h2", time: now.addingTimeInterval(-7200), kind: "surprise_pass", reason: "15分钟后复查", outcome: "通过")
        ]
        previewBridge.brainConfig = BrainConfig(provider: .qwen, model: "qwen-plus", baseUrl: "https://dashscope.aliyuncs.com/compatible-mode/v1", temperature: 0.9, maxHistoryTurns: 12)
        previewBridge.ttsConfig = TTSConfig.default
        previewBridge.secretsStatus = SecretsStatus(hasGeminiKey: true, geminiMasked: "***lHw", hasDeepSeekKey: false, deepseekMasked: "", hasQwenKey: true, qwenMasked: "***8c4", hasKimiKey: false, kimiMasked: "", hasMiniMaxKey: false, minimaxMasked: "", hasZhipuKey: false, zhipuMasked: "", hasOpenAIKey: false, openaiMasked: "", hasClaudeKey: false, claudeMasked: "", hasFishKey: true, fishMasked: "***89a", hasOpenAITTSKey: false, openaiTtsMasked: "")
        previewBridge.brainTestState = .ok(268, L10n.connOk("qwen-plus", .zh))
        previewBridge.ttsPreviewBusy = false
        previewBridge.ttsPreviewMessage = "Fish Audio · 首音 5.42s"
        let sampleCustom = PersonaPreset(id: "custom_demo_1", name: "温柔学姐", icon: "", summary: "轻声鼓励，温和陪伴", systemPrompt: "自定义人设演示")
        previewBridge.personaPresets = PersonaPreset.builtIns + [sampleCustom]
        previewBridge.activePersonaId = "tsundere_cat"
        previewBridge.systemPromptText = PersonaPreset.builtIns[0].systemPrompt
        previewBridge.dialogueEntries = [
            DialogueEntry(id: "voice_alarm_t0.mp3", titleKey: "alarm_t0", category: "alarm", eventKey: "alarm_t0", text: "叮咚，约定好的时间到啦！玩得开心吗？差不多该收收心回来找本大小姐啦！", isDirty: false, isRecording: false, hasAudioFile: true, isCustom: false),
            DialogueEntry(id: "voice_pre_reminder.mp3", titleKey: "pre_reminder", category: "alarm", eventKey: "alarm_pre_reminder", text: "提醒一下哦，还有十五分钟就到约定时间啦，差不多可以准备收个尾咯！", isDirty: true, isRecording: false, hasAudioFile: true, isCustom: false),
            DialogueEntry(id: "voice_greet_sunny_1.mp3", titleKey: "greet_sunny_1", category: "greeting", eventKey: "greeting_sunny", text: "哇，主人来啦！尾巴已经自动开机摇起来了喵！", isDirty: false, isRecording: false, hasAudioFile: true, isCustom: false),
            DialogueEntry(id: "voice_click_1.mp3", titleKey: "click_1", category: "petting", eventKey: "click_happy", text: "蹭蹭～摸头的话算力会满格哦！", isDirty: false, isRecording: false, hasAudioFile: true, isCustom: false)
        ]

        let ctrl = ControlConsoleWindowController(bridge: previewBridge)
        // 2) raw_02_tab1_alarms.png
        ctrl.renderTabPreview(tab: 0, to: dirURL.appendingPathComponent("raw_02_tab1_alarms.png").path, scale: scale)
        // 4) raw_04_tab2_api.png
        ctrl.renderTabPreview(tab: 1, to: dirURL.appendingPathComponent("raw_04_tab2_api.png").path, scale: scale)
        // 5) raw_05_tab3_persona.png (pure Gaussian blur over System Prompt box for promo videos)
        let raw05URL = dirURL.appendingPathComponent("raw_05_tab3_persona.png")
        ctrl.renderTabPreview(tab: 2, to: raw05URL.path, scale: scale)
        applyPromptBlur(toImageAt: raw05URL, scale: scale)

        // 3) raw_03_alarm_editor.png — ScheduledAlarmEditorSheet showing Calendar DatePicker + [ 2 ] [ 小时 ▾ ] 前
        let editorRule = ScheduledAlarmRule(
            id: "guide_cal_editor", label: "项目里程碑评审", timeHHMM: "14:00", weekdays: [], enabled: true,
            kind: nil, preReminderEnabled: true, preReminderMinutes: 120,
            followUpEnabled: false, followUpIntervalMin: 0, maxFollowUps: 0, maxSnoozeMinutes: 0,
            enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
            lastTriggeredDateKey: nil, specificDateYMD: "2026-12-30", lastPreReminderDateKey: nil
        )
        let editorTheme = CalmTheme.resolve(mode: "sunny", world: "showa")
        let editorView = ScheduledAlarmEditorSheet(
            initialRule: editorRule,
            isExisting: true,
            theme: editorTheme,
            lang: .zh,
            onSave: { _ in },
            onDelete: { _ in },
            onCancel: {}
        )
        .frame(width: 440, height: 590)
        .background(editorTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.11), lineWidth: 0.8))
        .preferredColorScheme(.dark)
        renderSwiftUI(editorView, size: NSSize(width: 440, height: 590), to: "raw_03_alarm_editor.png")
    }

    /// Applies pure smooth CPU Gaussian-approximation blur (3-pass separable box blur) over the Tab 3 System Prompt box in promo captures only (no mosaic, no text badge).
    private func applyPromptBlur(toImageAt url: URL, scale: CGFloat) {
        guard let nsImg = NSImage(contentsOf: url),
              let cgSrc = nsImg.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return }
        let pw = cgSrc.width, ph = cgSrc.height
        let boxX = 33.5 * scale
        let boxTopY = 136.0 * scale
        let boxW = 453.0 * scale
        let boxH = 144.0 * scale
        let cropRect = CGRect(x: boxX, y: boxTopY, width: boxW, height: boxH)
        guard let cropped = cgSrc.cropping(to: cropRect) else { return }

        let cw = cropped.width, ch = cropped.height
        let cs = CGColorSpaceCreateDeviceRGB()
        var srcBuf = [UInt8](repeating: 0, count: cw * ch * 4)
        let bytesPerRow = cw * 4
        guard let cropCtx = CGContext(
            data: &srcBuf, width: cw, height: ch, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else { return }
        cropCtx.draw(cropped, in: CGRect(x: 0, y: 0, width: cw, height: ch))

        // 3-pass separable box blur (equivalent to smooth Gaussian blur, zero GPU dependency)
        let r = max(4, Int(round(5.5 * scale)))
        var tmp = [UInt8](repeating: 0, count: cw * ch * 4)
        for _ in 0..<3 {
            // Horizontal pass (srcBuf -> tmp)
            for y in 0..<ch {
                let rowOff = y * bytesPerRow
                var sr = 0, sg = 0, sb = 0, sa = 0
                let count = 2 * r + 1
                for dx in -r...r {
                    let sx = max(0, min(cw - 1, dx))
                    let idx = rowOff + sx * 4
                    sr += Int(srcBuf[idx]); sg += Int(srcBuf[idx + 1]); sb += Int(srcBuf[idx + 2]); sa += Int(srcBuf[idx + 3])
                }
                for x in 0..<cw {
                    let outIdx = rowOff + x * 4
                    tmp[outIdx] = UInt8(sr / count)
                    tmp[outIdx + 1] = UInt8(sg / count)
                    tmp[outIdx + 2] = UInt8(sb / count)
                    tmp[outIdx + 3] = UInt8(sa / count)
                    let addX = min(cw - 1, x + r + 1)
                    let subX = max(0, x - r)
                    let addIdx = rowOff + addX * 4
                    let subIdx = rowOff + subX * 4
                    sr += Int(srcBuf[addIdx]) - Int(srcBuf[subIdx])
                    sg += Int(srcBuf[addIdx + 1]) - Int(srcBuf[subIdx + 1])
                    sb += Int(srcBuf[addIdx + 2]) - Int(srcBuf[subIdx + 2])
                    sa += Int(srcBuf[addIdx + 3]) - Int(srcBuf[subIdx + 3])
                }
            }
            // Vertical pass (tmp -> srcBuf)
            for x in 0..<cw {
                var sr = 0, sg = 0, sb = 0, sa = 0
                let count = 2 * r + 1
                for dy in -r...r {
                    let sy = max(0, min(ch - 1, dy))
                    let idx = sy * bytesPerRow + x * 4
                    sr += Int(tmp[idx]); sg += Int(tmp[idx + 1]); sb += Int(tmp[idx + 2]); sa += Int(tmp[idx + 3])
                }
                for y in 0..<ch {
                    let outIdx = y * bytesPerRow + x * 4
                    srcBuf[outIdx] = UInt8(sr / count)
                    srcBuf[outIdx + 1] = UInt8(sg / count)
                    srcBuf[outIdx + 2] = UInt8(sb / count)
                    srcBuf[outIdx + 3] = UInt8(sa / count)
                    let addY = min(ch - 1, y + r + 1)
                    let subY = max(0, y - r)
                    let addIdx = addY * bytesPerRow + x * 4
                    let subIdx = subY * bytesPerRow + x * 4
                    sr += Int(tmp[addIdx]) - Int(tmp[subIdx])
                    sg += Int(tmp[addIdx + 1]) - Int(tmp[subIdx + 1])
                    sb += Int(tmp[addIdx + 2]) - Int(tmp[subIdx + 2])
                    sa += Int(tmp[addIdx + 3]) - Int(tmp[subIdx + 3])
                }
            }
        }

        guard let blurCtx = CGContext(
            data: &srcBuf, width: cw, height: ch, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ), let blurredCG = blurCtx.makeImage() else { return }

        guard let outCtx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: pw * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        outCtx.draw(cgSrc, in: CGRect(x: 0, y: 0, width: pw, height: ph))

        let drawRect = CGRect(x: boxX, y: CGFloat(ph) - boxTopY - boxH, width: boxW, height: boxH)
        let clipPath = CGPath(roundedRect: drawRect, cornerWidth: 7.0 * scale, cornerHeight: 7.0 * scale, transform: nil)
        outCtx.saveGState()
        outCtx.addPath(clipPath)
        outCtx.clip()
        outCtx.draw(blurredCG, in: drawRect)
        outCtx.restoreGState()

        if let finalCG = outCtx.makeImage() {
            let rep = NSBitmapImageRep(cgImage: finalCG)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: url, options: .atomic)
            }
        }
    }

    /// Offline 2x Retina renderer for Hakimi v1.3.2 QA verification (`--render-v132 <outDir>`).
    private func renderV132QASnapshots(outDir: String) {
        let dirURL = URL(fileURLWithPath: outDir)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)

        func renderSwiftUI<V: View>(_ view: V, size: NSSize, to filename: String) {
            let hosting = NSHostingView(rootView: view)
            hosting.frame = NSRect(origin: .zero, size: size)
            let offscreen = NSWindow(
                contentRect: NSRect(x: -5000, y: -5000, width: size.width, height: size.height),
                styleMask: [.borderless], backing: .buffered, defer: false
            )
            offscreen.isOpaque = false
            offscreen.backgroundColor = .clear
            offscreen.contentView = hosting
            offscreen.layoutIfNeeded()
            hosting.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.14))

            if let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) {
                rep.size = size
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                if let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: dirURL.appendingPathComponent(filename), options: .atomic)
                }
            }
            offscreen.close()
        }

        let previewBridge = ConsoleBridge()
        previewBridge.language = .zh
        previewBridge.currentMode = "sunny"
        previewBridge.currentWorld = "showa"
        previewBridge.petScale = 1.0
        previewBridge.soundEnabled = true
        previewBridge.volume = 0.78
        previewBridge.voiceVolume = 0.78
        previewBridge.sfxVolume = 0.60
        previewBridge.alarmModes = AlarmModePreset.builtInStarterModes()
        previewBridge.activeModeId = "mode_gaming_break"
        let now = Date()
        previewBridge.activeAlarms = [
            AlarmRecord(
                id: "v132_alm_1", label: "吃饭", source: "manual", modeId: "mode_gaming_break",
                kind: nil, status: .scheduled, createdAt: now.addingTimeInterval(-900),
                triggerAt: now.addingTimeInterval(25 * 60 + 18),
                preReminderEnabled: true, preReminderMinutes: 15, preReminderFired: false,
                followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, escalationStep: 1,
                maxSnoozeMinutes: 15, snoozeCount: 0, lastSnoozeMinutes: nil,
                enableRandomCheckIn: true, enableSurpriseCheck: true,
                surpriseCheckDelayMin: 15, stage3VerifyMin: 5, quietHoursOverride: true,
                toneStyle: .escalatingTsundere, customMessage: nil, cachedAudioFile: nil,
                lastFiredAt: nil, nextFollowUpAt: nil, provisionalStartAt: nil,
                checkInAt: nil, checkInConfirmed: false, surpriseCheckAt: nil, stage3VerifyAt: nil
            )
        ]
        previewBridge.scheduledRules = [
            ScheduledAlarmRule(
                id: "sched_mon_wed_fri", label: "周中回神提醒", timeHHMM: "15:30", weekdays: [2, 4, 6], enabled: true,
                kind: nil, preReminderEnabled: true, preReminderMinutes: 15,
                followUpEnabled: true, followUpIntervalMin: 8, maxFollowUps: 2, maxSnoozeMinutes: 15,
                enableRandomCheckIn: true, enableSurpriseCheck: true, quietHoursOverride: true,
                lastTriggeredDateKey: nil, specificDateYMD: nil, lastPreReminderDateKey: nil
            ),
            ScheduledAlarmRule(
                id: "v132_cal_1", label: "项目里程碑评审", timeHHMM: "14:00", weekdays: [], enabled: true,
                kind: nil, preReminderEnabled: true, preReminderMinutes: 120,
                followUpEnabled: false, followUpIntervalMin: 0, maxFollowUps: 0, maxSnoozeMinutes: 0,
                enableRandomCheckIn: false, enableSurpriseCheck: false, quietHoursOverride: true,
                lastTriggeredDateKey: nil, specificDateYMD: "2026-12-30", lastPreReminderDateKey: nil
            )
        ]
        previewBridge.recentHistory = [
            AlarmHistoryEntry(id: "h1", time: now.addingTimeInterval(-3600), kind: "alarm_create", reason: "设定「吃饭」", outcome: "手动设定"),
            AlarmHistoryEntry(id: "h2", time: now.addingTimeInterval(-7200), kind: "surprise_pass", reason: "15分钟后复查", outcome: "通过")
        ]
        previewBridge.brainConfig = BrainConfig(provider: .gemini, model: "gemini-3.5-flash-lite", baseUrl: "", temperature: 0.9, maxHistoryTurns: 12)
        previewBridge.ttsConfig = TTSConfig.default
        previewBridge.secretsStatus = SecretsStatus(hasGeminiKey: true, geminiMasked: "***lHw", hasOpenAIKey: false, openaiMasked: "", hasClaudeKey: false, claudeMasked: "", hasFishKey: true, fishMasked: "***89a", hasOpenAITTSKey: false, openaiTtsMasked: "")
        previewBridge.brainTestState = .ok(342, L10n.connOk("gemini-3.5-flash-lite", .zh))
        previewBridge.ttsPreviewBusy = false
        previewBridge.ttsPreviewMessage = "Fish Audio · 首音 5.42s"
        let sampleCustomQA = PersonaPreset(id: "custom_demo_qa", name: "温柔学姐", icon: "", summary: "轻声鼓励，温和陪伴", systemPrompt: "你是温柔细腻、善于倾听的学姐，平时会用轻松温和的语气陪主人专注写代码。")
        previewBridge.personaPresets = PersonaPreset.builtIns + [sampleCustomQA]
        previewBridge.activePersonaId = "custom_demo_qa"
        previewBridge.systemPromptText = sampleCustomQA.systemPrompt
        previewBridge.dialogueEntries = []

        let ctrl = ControlConsoleWindowController(bridge: previewBridge)
        ctrl.renderTabPreview(tab: 0, to: dirURL.appendingPathComponent("v132_tab1_zh.png").path, height: 920)
        ctrl.renderTabPreview(tab: 1, to: dirURL.appendingPathComponent("v132_tab2_zh.png").path, height: 890, showAdvanced: true)
        ctrl.renderTabPreview(tab: 2, to: dirURL.appendingPathComponent("v132_tab3_zh.png").path, height: 920)

        let editorTheme = CalmTheme.resolve(mode: "sunny", world: "showa")
        let starter = AlarmModePreset.builtInStarterModes().first!
        let modeEditorView = ModeEditorSheet(
            initialMode: starter,
            allModes: AlarmModePreset.builtInStarterModes(),
            isExisting: true,
            canDelete: true,
            theme: editorTheme,
            lang: .zh,
            onSave: { _ in },
            onDuplicate: { _ in },
            onDelete: { _ in },
            onTestRing: { _ in },
            onCancel: {}
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.11), lineWidth: 0.8))
        .preferredColorScheme(.dark)
        renderSwiftUI(modeEditorView, size: NSSize(width: 450, height: 550), to: "v132_mode_editor.png")

        // v1.4.0 Custom Persona Guidance Bubble QA Snapshot (with header Console pill visible!)
        loadSpritePacks()
        let guideCanvas = NSSize(width: 400, height: 360)
        let petSize = NSSize(width: 340, height: 340)
        let guidePet = HakimiPetView(frame: NSRect(origin: .zero, size: petSize))
        guidePet.currentPack = posePacks["sunny_rest"]
        guidePet.currentState = .standWave
        guidePet.currentMode = "sunny"
        guidePet.currentWorld = "showa"
        guidePet.currentLanguage = .zh
        let guideText = L10n.customPersonaNoLinesBubble("温柔学姐", .zh)
        guidePet.bubbleFullText = guideText
        guidePet.bubbleVisibleChars = guideText.count
        guidePet.bubbleAlpha = 1.0
        guidePet.bubbleActionMode = .none
        guidePet.showHeaderConsoleButton = true
        guidePet.updateInteractiveHitRects()

        if let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(guideCanvas.width * 2), pixelsHigh: Int(guideCanvas.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) {
            rep.size = guideCanvas
            NSGraphicsContext.saveGraphicsState()
            if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
                NSGraphicsContext.current = ctx
                NSColor(calibratedRed: 15/255, green: 16/255, blue: 22/255, alpha: 1.0).setFill()
                NSRect(origin: .zero, size: guideCanvas).fill()
                let borderRect = NSRect(origin: .zero, size: guideCanvas).insetBy(dx: 1, dy: 1)
                NSColor(calibratedWhite: 1.0, alpha: 0.09).setStroke()
                NSBezierPath(roundedRect: borderRect, xRadius: 14, yRadius: 14).stroke()
                ctx.cgContext.saveGState()
                ctx.cgContext.translateBy(x: floor((guideCanvas.width - petSize.width) * 0.5), y: 12)
                guidePet.draw(NSRect(origin: .zero, size: petSize))
                ctx.cgContext.restoreGState()
            }
            NSGraphicsContext.restoreGraphicsState()
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: dirURL.appendingPathComponent("v140_custom_guide_bubble.png"), options: .atomic)
            }
        }
    }

    /// Offline 2x Retina visual QA renderer (`--render-qa <outDir>`) showing hit-test bounds + EN/JA localized bubble & chat bar!
    private func renderQAVisualSnapshots(outDir: String) {
        let dirURL = URL(fileURLWithPath: outDir)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        loadSpritePacks()

        // 1) Hit-Test Bounds Overlay (No Bubble vs Ringing Alarm Bubble in EN)
        func renderPetHitTest(filename: String, lang: AppLanguage, bubbleText: String?, actionMode: HakimiPetView.BubbleActionMode) {
            let size = NSSize(width: 326, height: 384)
            let view = HakimiPetView(frame: NSRect(origin: .zero, size: size))
            view.currentPack = posePacks["sunny_rest"]
            view.currentState = .rest
            view.currentMode = "sunny"
            view.currentWorld = "showa"
            view.currentLanguage = lang
            view.bubbleFullText = bubbleText
            view.bubbleVisibleChars = bubbleText?.count ?? 0
            view.bubbleAlpha = bubbleText == nil ? 0 : 1.0
            view.bubbleActionMode = actionMode
            view.updateInteractiveHitRects()

            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) else { return }
            rep.size = size
            NSGraphicsContext.saveGraphicsState()
            if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
                NSGraphicsContext.current = ctx
                // Subtle dark checkerboard backdrop so transparent click-through area is unmistakable
                NSColor(calibratedRed: 17/255, green: 18/255, blue: 22/255, alpha: 1.0).setFill()
                NSRect(origin: .zero, size: size).fill()
                view.draw(NSRect(origin: .zero, size: size))

                let cg = ctx.cgContext
                // Dashed outline of full NSPanel (click-through outside green/cyan!)
                cg.saveGState()
                cg.setStrokeColor(NSColor(calibratedRed: 1, green: 0.4, blue: 0.45, alpha: 0.55).cgColor)
                cg.setLineDash(phase: 0, lengths: [5, 4])
                cg.setLineWidth(1.0)
                cg.stroke(NSRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1))
                // Tight sprite interactive hit rect (emerald green)
                cg.setLineDash(phase: 0, lengths: [])
                cg.setStrokeColor(NSColor(calibratedRed: 0.25, green: 0.92, blue: 0.62, alpha: 0.95).cgColor)
                cg.setLineWidth(1.5)
                cg.stroke(view.lastSpriteHitRect)
                // Tight bubble interactive hit rect (cyan, ONLY when bubble visible)
                if view.lastBubbleHitRect != .zero {
                    cg.setStrokeColor(NSColor(calibratedRed: 0.35, green: 0.85, blue: 1.0, alpha: 0.95).cgColor)
                    cg.stroke(view.lastBubbleHitRect)
                }
                cg.restoreGState()
                let note: NSString = bubbleText == nil
                    ? "Red dashed = click-through sky  |  Green = tight sprite hit-box"
                    : "Green = sprite hit-box  |  Cyan = bubble hit-box (EN)"
                note.draw(at: NSPoint(x: 10, y: size.height - 18), withAttributes: [
                    .font: NSFont.monospacedSystemFont(ofSize: 8.5, weight: .medium),
                    .foregroundColor: NSColor(calibratedWhite: 0.78, alpha: 0.9)
                ])
            }
            NSGraphicsContext.restoreGraphicsState()
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: dirURL.appendingPathComponent(filename), options: .atomic)
            }
        }

        renderPetHitTest(filename: "v10_hittest_idle.png", lang: .zh, bubbleText: nil, actionMode: .none)
        renderPetHitTest(filename: "v10_hittest_bubble_en.png", lang: .en, bubbleText: "Time's up! Ready to jump back into Antigravity?", actionMode: .alarmRinging(hasPostAckChecks: true))

        // 2) Chat Bar in EN & JA
        let chatCtrl = HakimiChatPanelController()
        chatCtrl.applyLanguage(.en)
        chatCtrl.renderPreviewSnapshot(mode: "sunny", world: "showa", listening: false, to: dirURL.appendingPathComponent("v10_chatbar_en.png").path)
        chatCtrl.applyLanguage(.ja)
        chatCtrl.renderPreviewSnapshot(mode: "rainy", world: "kowloon", listening: true, to: dirURL.appendingPathComponent("v10_chatbar_ja_listening.png").path)
    }

    // MARK: - AlarmEngine Event Handlers

    private func setupAlarmEngineCallbacks() {
        alarmEngine.onRequestPreSynth = { [weak self] alarmId, text in
            guard let self = self else { return }
            let synthText: String
            if self.isCustomPersonaActive {
                let label = self.alarmEngine.data.alarms.first(where: { $0.id == alarmId })?.label ?? ""
                synthText = L10n.customAlarmT0(label.isEmpty ? text : label, self.behavior.resolvedLanguage)
            } else {
                synthText = text
            }
            self.audioManager.preSynthAlarmAudio(alarmId: alarmId, text: synthText, ttsConfig: self.chatConfig.resolvedTTS, secrets: self.secretsStore.secrets) { [weak self] fn in
                if let f = fn { self?.alarmEngine.attachCachedAudio(alarmId: alarmId, filename: f) }
            }
        }
        alarmEngine.onCleanupCachedAudio = { [weak self] fn in
            self?.audioManager.removeCachedAlarmAudio(fn)
        }
        alarmEngine.onEvent = { [weak self] event in
            self?.handleAlarmEvent(event)
        }
    }

    private func handleAlarmEvent(_ event: AlarmEngineEvent) {
        let lang = behavior.resolvedLanguage
        switch event {
        case .stateChanged:
            syncBridgeState()
            statusItem?.menu = buildMenu()

        case .stopAudioNow:
            audioManager.stop()
            bridge.isStage3Looping = false
            bridge.stage3LoopingLabel = nil
            statusItem?.menu = buildMenu()

        case .preReminder(let rec, let text):
            popAcrossAppsIfNeeded(duration: 12.0)
            petView.bubbleActionMode = .none
            let matched = audioManager.playEventWithText("alarm_pre_reminder", fallbackSfx: "sfx_nudge.wav")
            let display = isCustomPersonaActive
                ? (matched ?? L10n.customAlarmPreReminder(rec.label, rec.preReminderMinutes, lang))
                : text
            setState(.standWave, showBubble: true, customText: display)
            petView.bubbleRemaining = 12.0

        case .stageFire(let rec, let stage, let text, let voiceKey, let loopMusic):
            activeBubbleAlarmId = rec.id
            activeCheckInAlarmId = nil
            popAcrossAppsIfNeeded(duration: loopMusic ? 600.0 : 22.0)
            petView.bubbleActionMode = .alarmRinging(hasPostAckChecks: rec.hasActiveChecksNow)
            let pose: PetState = (stage >= 3) ? .hiss : (stage == 2 ? .begAttention : .standWave)
            petView.hissTimer = (stage >= 3) ? 600.0 : 0

            var matchedCustomText: String? = nil
            if loopMusic {
                if isCustomPersonaActive {
                    matchedCustomText = (audioManager.manifest[voiceKey]?.first).flatMap { audioManager.voiceTexts[$0] }
                }
                audioManager.playStage3IntroThenLoop(introKey: voiceKey, loopFilename: "sfx_alarm_loop.wav")
                bridge.isStage3Looping = true
                bridge.stage3LoopingLabel = rec.label
            } else if stage == 1 && rec.cachedAudioFile != nil {
                if isCustomPersonaActive {
                    matchedCustomText = (audioManager.manifest[voiceKey]?.first).flatMap { audioManager.voiceTexts[$0] }
                }
                audioManager.playCachedOrEvent(cachedFile: rec.cachedAudioFile, eventKey: voiceKey, fallbackSfx: "sfx_nudge.wav")
            } else {
                matchedCustomText = audioManager.playEventWithText(voiceKey, fallbackSfx: "sfx_nudge.wav")
            }

            let display: String
            if isCustomPersonaActive {
                display = matchedCustomText ?? (stage <= 1 ? L10n.customAlarmT0(rec.label, lang) : L10n.customAlarmFollowUp(rec.label, lang))
            } else {
                display = text
            }
            setState(pose, showBubble: true, customText: display)
            petView.bubbleRemaining = loopMusic ? 600.0 : 22.0
            stateRemainingSec = loopMusic ? 600.0 : 24.0
            syncBridgeState()
            statusItem?.menu = buildMenu()

        case .earlyReturnPraise(_, let text):
            petView.bubbleActionMode = .none
            petView.happyEyesTimer = 1.4
            let matched = audioManager.playEventWithText("click_happy", fallbackSfx: "sfx_pat.wav")
            let display = isCustomPersonaActive ? (matched ?? L10n.customAlarmReturnAck(lang)) : text
            setState(.standWave, showBubble: true, customText: display)

        case .randomCheckIn(let rec, let text):
            // Checkpoint A: temporarily pops across apps for 20s so user always sees check-in CTAs
            activeCheckInAlarmId = rec.id
            activeBubbleAlarmId = nil
            popAcrossAppsIfNeeded(duration: 20.0)
            petView.bubbleActionMode = .checkIn
            let matched = audioManager.playEventWithText("alarm_checkin", fallbackSfx: "sfx_nudge.wav")
            let display = isCustomPersonaActive ? (matched ?? L10n.customAlarmFollowUp(rec.label, lang)) : text
            setState(.peek, showBubble: true, customText: display)
            petView.bubbleRemaining = 20.0
            stateRemainingSec = 21.0

        case .surpriseCheckPassed(_, let text), .stage3VerifyPassed(_, let text):
            clearActiveBubbleActions(dismissPanelIfAway: false)
            petView.happyEyesTimer = 1.4
            let matched = audioManager.playEventWithText("alarm_verify_passed", fallbackSfx: "sfx_pat.wav")
            let display = isCustomPersonaActive ? (matched ?? L10n.customAlarmVerifyPassed(lang)) : (matched ?? text)
            setState(.standWave, showBubble: true, customText: display)
            syncBridgeState()

        case .catchUpNotice(let rec, let text):
            popAcrossAppsIfNeeded(duration: 14.0)
            petView.bubbleActionMode = .none
            let matched = audioManager.playEventWithText("alarm_t0", fallbackSfx: "sfx_nudge.wav")
            let display = isCustomPersonaActive ? (matched ?? L10n.customAlarmT0(rec.label, lang)) : text
            setState(.begAttention, showBubble: true, customText: display)
            petView.bubbleRemaining = 14.0

        case .passiveCompanionNudge(_, let text, let voiceKey):
            activeBubbleAlarmId = nil
            activeCheckInAlarmId = nil
            popAcrossAppsIfNeeded(duration: max(10.0, legacyNudge.nudgeDisplaySec))
            petView.bubbleActionMode = .nudge
            let matched = audioManager.playEventWithText(voiceKey, fallbackSfx: "sfx_nudge.wav")
            let awayMin = max(1, alarmEngine.activeMode.distractionAwayMin > 0 ? alarmEngine.activeMode.distractionAwayMin : alarmEngine.awayElapsedMinutes)
            let display = isCustomPersonaActive ? (matched ?? L10n.customAlarmNudgeAway(awayMin, lang)) : (matched ?? text)
            setState(.begAttention, showBubble: true, customText: display)
            petView.bubbleRemaining = popupOverrideRemaining + 1.0
            stateRemainingSec = popupOverrideRemaining + 2.0
        }
    }

    private func popAcrossAppsIfNeeded(duration: Double) {
        popupOverrideRemaining = max(popupOverrideRemaining, duration)
        if !antigravityIsActive {
            let vf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let sz = panel.frame.size
            panel.setFrameOrigin(NSPoint(x: floor(vf.maxX - sz.width - 28), y: floor(vf.minY + 26)))
        }
        panel.orderFrontRegardless()
    }

    // MARK: - ConsoleBridge, ControlConsoleWindowController & SnoozePopoverController Wiring

    private func setupConsoleAndSnooze() {
        consoleWindow = ControlConsoleWindowController(bridge: bridge)
        snoozePopover = SnoozePopoverController()

        snoozePopover.onConfirmSnooze = { [weak self] alarmId, minutes in
            guard let self = self else { return }
            self.alarmEngine.isSnoozePopoverOpen = false
            switch self.alarmEngine.snoozeAlarm(id: alarmId, minutes: minutes) {
            case .ok(let rec, let granted):
                self.clearActiveBubbleActions(dismissPanelIfAway: false)
                let tf = DateFormatter(); tf.dateFormat = "HH:mm"
                let matched = self.audioManager.playEventWithText("alarm_snooze_ok", fallbackSfx: "sfx_pat.wav")
                let msg = self.isCustomPersonaActive
                    ? (matched ?? L10n.customAlarmLocalActionOk("\(tf.string(from: rec.triggerAt)) (+\(granted)m)", self.behavior.resolvedLanguage))
                    : (matched ?? "好吧，特批再延长 \(granted) 分钟（\(tf.string(from: rec.triggerAt))）！时间一到本大小姐准时抓人哦～")
                self.setState(.rest, showBubble: true, customText: msg)
                self.syncBridgeState()
            case .overCap(_, let req, let cap):
                self.triggerSnoozeRefusalFeedback(requested: req, cap: cap)
            case .notFound:
                break
            }
        }
        snoozePopover.onRefuseOverCap = { [weak self] _, req, cap in
            self?.triggerSnoozeRefusalFeedback(requested: req, cap: cap)
        }
        snoozePopover.onReturnNow = { [weak self] alarmId in
            guard let self = self else { return }
            self.alarmEngine.isSnoozePopoverOpen = false
            self.handleBubblePrimaryAction(explicitAlarmId: alarmId)
        }
        snoozePopover.onDismissed = { [weak self] in
            self?.alarmEngine.isSnoozePopoverOpen = false
        }

        // Global & Tab 1 Closures
        bridge.onSetLanguage = { [weak self] lang in
            guard let self = self else { return }
            self.behavior.language = lang.rawValue
            self.saveBehavior()
            self.applyLanguageEverywhere(lang)
        }
        bridge.onSelectMode = { [weak self] id in self?.alarmEngine.selectMode(id: id) }
        bridge.onSaveMode = { [weak self] preset in self?.alarmEngine.saveMode(preset) }
        bridge.onDuplicateMode = { [weak self] id in _ = self?.alarmEngine.duplicateMode(id: id) }
        bridge.onDeleteMode = { [weak self] id in _ = self?.alarmEngine.deleteMode(id: id) }
        bridge.onTestModeRing = { [weak self] id in self?.alarmEngine.triggerTestRing(modeId: id) }
        bridge.onQuickAddActiveModeAlarm = { [weak self] in
            guard let self = self else { return }
            if let rec = self.alarmEngine.createQuickActiveModeAlarm() {
                let tf = DateFormatter(); tf.dateFormat = "HH:mm"
                let due = tf.string(from: rec.triggerAt)
                let msg = self.isCustomPersonaActive
                    ? L10n.customAlarmLocalActionOk("\(due) \(rec.label)", self.behavior.resolvedLanguage)
                    : "记在小本本上啦！\(due) 提醒「\(rec.label)」✨"
                self.setState(.standWave, showBubble: true, customText: msg)
            }
        }
        bridge.onStartQuickTimerPreset = { [weak self] id in
            self?.startQuickTimerFromPreset(modeId: id)
        }
        bridge.onAddCustomAlarm = { [weak self] label, timeSpec, kind, preMin in
            guard let self = self else { return "内部错误" }
            let spec = timeSpec.trimmingCharacters(in: .whitespacesAndNewlines)
            let isClock = spec.contains(":") || spec.contains("：")
            let delayMin = isClock ? nil : parseDurationMinutes(spec)
            let atHHMM = isClock ? spec : nil
            switch self.alarmEngine.createAlarm(label: label, delayMin: delayMin, atHHMM: atHHMM, source: "manual", kindOverride: kind, preReminderOverride: preMin) {
            case .success: return nil
            case .failure(let err): return err.localizedDescription
            }
        }
        bridge.onOpenSnoozeForAlarm = { [weak self] alarmId, anchorRect in
            self?.openSnoozePopover(alarmId: alarmId, anchorRect: anchorRect)
        }
        bridge.onCompleteAlarm = { [weak self] alarmId in
            guard let self = self else { return }
            _ = self.alarmEngine.acknowledgeReturn(id: alarmId, explicitGeneralDone: true)
            if self.activeBubbleAlarmId == alarmId { self.clearActiveBubbleActions(dismissPanelIfAway: false) }
            self.syncBridgeState()
        }
        bridge.onDeleteAlarm = { [weak self] alarmId in
            guard let self = self else { return }
            _ = self.alarmEngine.cancelOrCloseAlarm(id: alarmId)
            if self.activeBubbleAlarmId == alarmId || self.activeCheckInAlarmId == alarmId {
                self.clearActiveBubbleActions(dismissPanelIfAway: false)
            }
            self.syncBridgeState()
        }
        bridge.onStopAllRinging = { [weak self] in
            guard let self = self else { return }
            self.alarmEngine.emergencyStopAllRinging()
            self.clearActiveBubbleActions(dismissPanelIfAway: false)
            self.syncBridgeState()
        }
        bridge.onUpdateQuietHours = { [weak self] q in self?.alarmEngine.updateQuietHours(q) }
        bridge.onTogglePauseBackground = { [weak self] paused in self?.alarmEngine.setBackgroundPaused(paused) }
        bridge.onSetQuitPolicy = { [weak self] pol in self?.alarmEngine.setQuitPolicy(pol) }
        bridge.onSaveScheduledRule = { [weak self] rule in self?.alarmEngine.saveScheduledRule(rule) }
        bridge.onToggleScheduledRule = { [weak self] id, enabled in self?.alarmEngine.toggleScheduledRule(id: id, enabled: enabled) }
        bridge.onDeleteScheduledRule = { [weak self] id in self?.alarmEngine.deleteScheduledRule(id: id) }

        // Tab 2 Closures (Brain & TTS + Local 0600 Secrets)
        bridge.onSaveBrainConfig = { [weak self] bCfg in
            guard let self = self else { return }
            self.chatConfig.brain = bCfg
            self.saveChatConfig()
            self.syncBridgeState()
        }
        bridge.onSaveTTSConfig = { [weak self] tCfg in
            guard let self = self else { return }
            self.chatConfig.tts = tCfg
            self.saveChatConfig()
            self.syncBridgeState()
        }
        bridge.onSaveSecret = { [weak self] field, value in
            guard let self = self else { return }
            self.secretsStore.update(fieldName: field, value: value)
            self.syncBridgeState()
        }
        bridge.onRevealSecret = { [weak self] field in
            self?.secretsStore.reveal(fieldName: field) ?? ""
        }
        bridge.onTestBrainConnection = { [weak self] in
            guard let self = self else { return }
            self.runBrainConnectionTest(brain: self.chatConfig.resolvedBrain)
        }
        bridge.onTestBrainDraft = { [weak self] draftBrain in
            // Tests draft config WITHOUT overwriting saved chat.json!
            self?.runBrainConnectionTest(brain: draftBrain)
        }
        bridge.onPreviewTTS = { [weak self] sample in
            guard let self = self else { return }
            self.runTTSPreview(ttsConfig: self.chatConfig.resolvedTTS, sample: sample)
        }
        bridge.onPreviewTTSDraft = { [weak self] draftTTS, sample in
            // Previews draft TTS config WITHOUT overwriting saved chat.json!
            self?.runTTSPreview(ttsConfig: draftTTS, sample: sample)
        }

        // Tab 3 Closures (Appearance, Persona & Centralized 33-Clip Dialogue Manager!)
        bridge.onSetScale = { [weak self] s in
            guard let self = self else { return }
            self.behavior.scale = max(0.7, min(1.4, s))
            self.saveBehavior(); self.applyWindowSize(preserveCenter: true); self.syncBridgeState()
        }
        bridge.onToggleSound = { [weak self] enabled in
            guard let self = self else { return }
            self.behavior.soundEnabled = enabled
            if !enabled { self.audioManager.stop() }
            self.applyAudioSettings(); self.saveBehavior(); self.syncBridgeState(); self.statusItem?.menu = self.buildMenu()
        }
        bridge.onSetVolume = { [weak self] v in
            guard let self = self else { return }
            let clamped = max(0.0, min(1.0, v))
            self.behavior.volume = clamped
            self.behavior.voiceVolume = clamped
            self.behavior.sfxVolume = clamped
            self.applyAudioSettings(); self.saveBehavior(); self.syncBridgeState()
        }
        bridge.onSetVoiceVolume = { [weak self] v in
            guard let self = self else { return }
            let clamped = max(0.0, min(1.0, v))
            self.behavior.voiceVolume = clamped
            self.behavior.volume = max(clamped, self.behavior.resolvedSfxVolume)
            self.applyAudioSettings(); self.saveBehavior(); self.syncBridgeState()
        }
        bridge.onSetSfxVolume = { [weak self] v in
            guard let self = self else { return }
            let clamped = max(0.0, min(1.0, v))
            self.behavior.sfxVolume = clamped
            self.behavior.volume = max(self.behavior.resolvedVoiceVolume, clamped)
            self.applyAudioSettings(); self.saveBehavior(); self.syncBridgeState()
        }
        bridge.onPreviewVoiceVolume = { [weak self] in
            self?.audioManager.playEvent("click_happy", fallbackSfx: nil)
        }
        bridge.onPreviewSfxVolume = { [weak self] in
            guard let self = self else { return }
            let fm = FileManager.default
            if fm.fileExists(atPath: self.voicesDirURL.appendingPathComponent("sfx_nudge.wav").path) {
                self.audioManager.playSpecificFile("sfx_nudge.wav")
            } else {
                self.audioManager.playSpecificFile("sfx_pat.wav")
            }
        }
        bridge.onOpenAssetsFolder = { [weak self] in
            guard let self = self else { return }
            NSWorkspace.shared.open(self.petRootURL)
        }
        bridge.onSelectPersonaPreset = { [weak self] presetId in
            guard let self = self, let preset = self.chatConfig.allPersonas.first(where: { $0.id == presetId }) else { return }
            self.lastDeletedDialogue = nil
            self.bridge.lastDeletedDialogueTitle = nil
            self.bridge.dialogueEntries = []
            self.chatConfig.activePersonaId = preset.id
            self.chatConfig.systemPrompt = preset.systemPrompt
            self.audioManager.setActivePersona(preset.id)
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onAddCustomPersona = { [weak self] name, summary, prompt in
            guard let self = self else { return }
            let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanName.isEmpty else { return }
            let cleanSummary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
            let newPreset = PersonaPreset(
                id: "custom_" + String(UUID().uuidString.prefix(8)).lowercased(),
                name: cleanName,
                icon: "",
                summary: cleanSummary,
                systemPrompt: cleanPrompt
            )
            var list = self.chatConfig.customPersonas ?? []
            list.append(newPreset)
            self.chatConfig.customPersonas = list
            self.chatConfig.activePersonaId = newPreset.id
            self.chatConfig.systemPrompt = newPreset.systemPrompt
            self.lastDeletedDialogue = nil
            self.bridge.lastDeletedDialogueTitle = nil
            self.bridge.dialogueEntries = []
            self.audioManager.setActivePersona(newPreset.id)
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onUpdateCustomPersona = { [weak self] id, name, summary in
            guard let self = self, var list = self.chatConfig.customPersonas,
                  let idx = list.firstIndex(where: { $0.id == id }) else { return }
            let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanName.isEmpty else { return }
            list[idx].name = cleanName
            list[idx].summary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
            self.chatConfig.customPersonas = list
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onDeleteCustomPersona = { [weak self] id in
            guard let self = self, var list = self.chatConfig.customPersonas else { return }
            list.removeAll { $0.id == id }
            self.chatConfig.customPersonas = list.isEmpty ? nil : list
            self.audioManager.deletePersonaVoiceBank(id)
            self.lastDeletedDialogue = nil
            self.bridge.lastDeletedDialogueTitle = nil
            if self.chatConfig.activePersonaId == id {
                let fallback = PersonaPreset.builtIns[0]
                self.chatConfig.activePersonaId = fallback.id
                self.chatConfig.systemPrompt = fallback.systemPrompt
                self.bridge.dialogueEntries = []
                self.audioManager.setActivePersona(fallback.id)
            }
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onSaveSystemPrompt = { [weak self] prompt in
            guard let self = self else { return }
            self.chatConfig.systemPrompt = prompt
            if let activeId = self.chatConfig.activePersonaId,
               var list = self.chatConfig.customPersonas,
               let idx = list.firstIndex(where: { $0.id == activeId }) {
                list[idx].systemPrompt = prompt
                self.chatConfig.customPersonas = list
            }
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onResetSystemPrompt = { [weak self] in
            guard let self = self else { return }
            let id = self.chatConfig.activePersonaId ?? "tsundere_cat"
            let preset = PersonaPreset.builtIns.first(where: { $0.id == id }) ?? PersonaPreset.builtIns[0]
            self.chatConfig.systemPrompt = preset.systemPrompt
            self.saveChatConfig(); self.syncBridgeState()
        }
        bridge.onPlayDialogueClip = { [weak self] filename in
            guard let self = self else { return }
            if let entry = self.bridge.dialogueEntries.first(where: { $0.id == filename }),
               (entry.isDirty || !entry.hasAudioFile) {
                guard !entry.isRecording else { return }
                let trimmed = entry.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                // Auto-synthesize modified/unrecorded line via active TTS, persist, clear isDirty, and play immediately!
                self.rerecordSingleDialogue(filename: filename, text: trimmed)
            } else {
                self.audioManager.playSpecificFile(filename)
            }
        }
        bridge.onUpdateDialogueText = { [weak self] filename, newText in
            guard let self = self else { return }
            if let idx = self.bridge.dialogueEntries.firstIndex(where: { $0.id == filename }) {
                self.bridge.dialogueEntries[idx].text = newText
                self.bridge.dialogueEntries[idx].isDirty = (newText != (self.audioManager.voiceTexts[filename] ?? "")) || !self.bridge.dialogueEntries[idx].hasAudioFile
            }
        }
        bridge.onRerecordDialogueClip = { [weak self] filename, text in
            self?.rerecordSingleDialogue(filename: filename, text: text)
        }
        bridge.onBatchRerecordDirty = { [weak self] in
            self?.batchRerecordDirtyDialogues()
        }
        bridge.onAddCustomDialogue = { [weak self] _, eventKey, text in
            guard let self = self else { return }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let filename = self.audioManager.addCustomDialogue(eventKey: eventKey, text: trimmed)
            self.syncBridgeState()
            if let idx = self.bridge.dialogueEntries.firstIndex(where: { $0.id == filename }) {
                self.bridge.dialogueEntries[idx].isDirty = true
            }
        }
        bridge.onDeleteCustomDialogue = { [weak self] filename in
            guard let self = self else { return }
            let builtInSet = Set(Self.dialogueCatalog.map { $0.file })
            let isBuiltInPersona = (self.bridge.activePersonaId == "tsundere_cat")
            let isBuiltIn = isBuiltInPersona && builtInSet.contains(filename)
            let entry = self.bridge.dialogueEntries.first(where: { $0.id == filename })
            let eventKey = entry?.eventKey ?? Self.dialogueCatalog.first(where: { $0.file == filename })?.eventKey ?? "greeting_sunny"
            let text = entry?.text ?? self.audioManager.voiceTexts[filename] ?? ""
            let lang = self.behavior.resolvedLanguage
            let displayTitle: String
            if let e = entry {
                displayTitle = L10n.dialogueTitle(titleKey: e.titleKey, filename: e.id, lang)
            } else {
                displayTitle = filename
            }
            let backupAudio: Data? = isBuiltIn ? nil : (try? Data(contentsOf: self.audioManager.activeVoiceBankDirURL.appendingPathComponent(filename)))
            self.lastDeletedDialogue = (filename: filename, eventKey: eventKey, text: text, audioData: backupAudio, title: displayTitle)
            self.bridge.lastDeletedDialogueTitle = displayTitle
            // Allow deleting ANY line (built-in or custom); keep built-in .mp3 on disk so Restore Defaults & Undo work offline!
            self.audioManager.deleteDialogue(filename: filename, removeFileOnDisk: !isBuiltIn)
            self.syncBridgeState()
        }
        bridge.onUndoLastDialogueDelete = { [weak self] in
            guard let self = self, let deleted = self.lastDeletedDialogue else { return }
            self.lastDeletedDialogue = nil
            self.bridge.lastDeletedDialogueTitle = nil
            self.audioManager.restoreSingleDialogue(filename: deleted.filename, eventKey: deleted.eventKey, text: deleted.text, audioData: deleted.audioData)
            self.syncBridgeState()
        }
        bridge.onRestoreDefaultDialogues = { [weak self] in
            guard let self = self else { return }
            self.lastDeletedDialogue = nil
            self.bridge.lastDeletedDialogueTitle = nil
            self.audioManager.restoreBuiltInDialogues(
                catalog: Self.dialogueCatalog.map { ($0.file, $0.eventKey, $0.defaultText) }
            )
            self.syncBridgeState()
        }
        bridge.onExportSanitizedConfig = { [weak self] in
            self?.exportSanitizedConfigBundle()
        }
    }

    private func applyLanguageEverywhere(_ lang: AppLanguage) {
        bridge.language = lang
        petView?.currentLanguage = lang
        petView?.needsDisplay = true
        alarmEngine?.currentLanguage = lang
        voiceInput.currentLanguage = lang
        chatPanel?.applyLanguage(lang)
        statusItem?.button?.toolTip = L10n.statusTooltip(lang)
        statusItem?.menu = buildMenu()
    }

    private func runBrainConnectionTest(brain: BrainConfig) {
        let key = secretsStore.apiKey(for: brain.provider)
        let lang = behavior.resolvedLanguage
        bridge.brainTestState = .testing
        chatEngine.testConnection(brain: brain, apiKey: key, language: lang) { [weak self] ok, ms, msg in
            self?.bridge.brainTestState = ok ? .ok(ms, msg) : .failed(msg)
        }
    }

    private func runTTSPreview(ttsConfig: TTSConfig, sample: String) {
        let lang = behavior.resolvedLanguage
        bridge.ttsPreviewBusy = true
        switch lang {
        case .zh: bridge.ttsPreviewMessage = "正在合成试听…"
        case .en: bridge.ttsPreviewMessage = "Synthesizing preview…"
        case .ja: bridge.ttsPreviewMessage = "プレビュー合成中…"
        }
        let start = Date()
        audioManager.speakDynamicReply(sample, ttsConfig: ttsConfig, secrets: secretsStore.secrets, language: lang) { [weak self] in
            guard let self = self else { return }
            let sec = String(format: "%.2fs", Date().timeIntervalSince(start))
            let engine = self.audioManager.lastTTSUsedEngine.isEmpty ? "TTS" : self.audioManager.lastTTSUsedEngine
            self.bridge.ttsPreviewBusy = false
            switch self.behavior.resolvedLanguage {
            case .zh: self.bridge.ttsPreviewMessage = "\(engine) · 首音 \(sec)"
            case .en: self.bridge.ttsPreviewMessage = "\(engine) · \(sec)"
            case .ja: self.bridge.ttsPreviewMessage = "\(engine) · 初音 \(sec)"
            }
        }
    }

    private func openSnoozePopover(alarmId: String, anchorRect: NSRect) {
        let cap = alarmEngine.data.alarms.first(where: { $0.id == alarmId })?.maxSnoozeMinutes ?? alarmEngine.activeMode.maxSnoozeMinutes
        let pal = CyberBubblePalette.resolve(mode: behavior.mode, world: behavior.activeWorld, isHiss: false, isNudge: true)
        alarmEngine.isSnoozePopoverOpen = true
        snoozePopover.show(
            alarmId: alarmId, maxSnoozeMinutes: cap, anchorRect: anchorRect, palette: pal,
            language: bridge.language, mode: behavior.mode, world: behavior.activeWorld
        )
    }

    private func triggerSnoozeRefusalFeedback(requested: Int, cap: Int) {
        petView.hissTimer = 3.2
        let matched = audioManager.playEventWithText("alarm_snooze_refuse", fallbackSfx: "sfx_hiss.wav")
        let msg = isCustomPersonaActive
            ? (matched ?? L10n.customAlarmSnoozeRefuse(cap, behavior.resolvedLanguage))
            : (matched ?? "不行哦！最多只能再延长 \(cap) 分钟，想一口气拖 \(requested) 分钟门都没有！赶紧给我回来干活！")
        setState(.hiss, showBubble: true, customText: msg)
    }

    private func rerecordSingleDialogue(filename: String, text: String, completion: (() -> Void)? = nil) {
        if let idx = bridge.dialogueEntries.firstIndex(where: { $0.id == filename }) {
            bridge.dialogueEntries[idx].isRecording = true
        }
        audioManager.rerecordClip(filename: filename, text: text, ttsConfig: chatConfig.resolvedTTS, secrets: secretsStore.secrets, language: behavior.resolvedLanguage) { [weak self] ok, _ in
            guard let self = self else { return }
            if let idx = self.bridge.dialogueEntries.firstIndex(where: { $0.id == filename }) {
                self.bridge.dialogueEntries[idx].isRecording = false
                if ok {
                    self.bridge.dialogueEntries[idx].text = text
                    self.bridge.dialogueEntries[idx].isDirty = false
                    self.bridge.dialogueEntries[idx].hasAudioFile = true
                    self.audioManager.playSpecificFile(filename)
                }
            }
            completion?()
        }
    }

    private func batchRerecordDirtyDialogues() {
        let dirty = bridge.dialogueEntries.filter { $0.isDirty }
        let lang = behavior.resolvedLanguage
        guard !dirty.isEmpty else {
            switch lang {
            case .zh: bridge.batchRerecordProgress = "没有已修改的台词"
            case .en: bridge.batchRerecordProgress = "No modified lines"
            case .ja: bridge.batchRerecordProgress = "変更されたセリフはありません"
            }
            return
        }
        func runNext(_ idx: Int) {
            let l = self.behavior.resolvedLanguage
            if idx >= dirty.count {
                switch l {
                case .zh: self.bridge.batchRerecordProgress = "批量重录完成 (\(dirty.count)/\(dirty.count))"
                case .en: self.bridge.batchRerecordProgress = "Re-recorded \(dirty.count)/\(dirty.count)"
                case .ja: self.bridge.batchRerecordProgress = "再録音完了 (\(dirty.count)/\(dirty.count))"
                }
                return
            }
            let item = dirty[idx]
            switch l {
            case .zh: self.bridge.batchRerecordProgress = "正在重录 \(idx + 1)/\(dirty.count)…"
            case .en: self.bridge.batchRerecordProgress = "Recording \(idx + 1)/\(dirty.count)…"
            case .ja: self.bridge.batchRerecordProgress = "録音中 \(idx + 1)/\(dirty.count)…"
            }
            self.rerecordSingleDialogue(filename: item.id, text: item.text) {
                runNext(idx + 1)
            }
        }
        runNext(0)
    }

    /// Key-free sanitized export (explicitly omits `secrets.local.json` and any key fields!).
    private func exportSanitizedConfigBundle() {
        let exportObj: [String: Any] = [
            "exportedAt": ISO8601DateFormatter().string(from: Date()),
            "note": "Sanitized Hakimi v1.0.0 export — ZERO API keys included.",
            "behaviors": (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(behavior))) ?? [:],
            "chat": (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(chatConfig.normalizedForSave()))) ?? [:],
            "alarms": (try? JSONSerialization.jsonObject(with: { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return try e.encode(alarmEngine.data) }())) ?? [:],
            "voiceTexts": audioManager.voiceTexts
        ]
        let outURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop/hakimi-sanitized-config.json")
        let lang = behavior.resolvedLanguage
        if let data = try? JSONSerialization.data(withJSONObject: exportObj, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: outURL, options: .atomic)
            switch lang {
            case .zh: bridge.exportStatusMessage = "已脱敏导出到桌面（零密钥）"
            case .en: bridge.exportStatusMessage = "Exported to Desktop (zero keys)"
            case .ja: bridge.exportStatusMessage = "デスクトップへ書き出し完了（鍵なし）"
            }
        } else {
            switch lang {
            case .zh: bridge.exportStatusMessage = "导出失败"
            case .en: bridge.exportStatusMessage = "Export failed"
            case .ja: bridge.exportStatusMessage = "書き出し失敗"
            }
        }
    }

    private func syncBridgeState() {
        bridge.language = behavior.resolvedLanguage
        bridge.currentMode = behavior.mode
        bridge.currentWorld = behavior.activeWorld
        bridge.petScale = behavior.scale
        bridge.soundEnabled = behavior.resolvedSoundEnabled
        bridge.volume = behavior.resolvedVolume
        bridge.voiceVolume = behavior.resolvedVoiceVolume
        bridge.sfxVolume = behavior.resolvedSfxVolume

        bridge.alarmModes = alarmEngine.data.alarmModes
        bridge.activeModeId = alarmEngine.data.activeModeId
        bridge.activeAlarms = alarmEngine.activeAlarms
        bridge.scheduledRules = alarmEngine.scheduledRules
        bridge.nextScheduledPreview = alarmEngine.nextUpcomingScheduledRule().map { ($0.rule.label, $0.fireDate, ($0.rule.specificDateYMD?.isEmpty == false)) }
        bridge.recentHistory = alarmEngine.data.recentHistory
        bridge.quietHours = alarmEngine.data.quietHours
        bridge.backgroundSchedulesPaused = alarmEngine.data.backgroundSchedulesPaused
        bridge.quitPolicy = alarmEngine.data.quitPolicy
        bridge.isStage3Looping = audioManager.isLoopingAlarmMusic
        bridge.stage3LoopingLabel = alarmEngine.currentlyRingingAlarm?.label

        bridge.brainConfig = chatConfig.resolvedBrain
        bridge.ttsConfig = chatConfig.resolvedTTS
        bridge.secretsStatus = SecretsStatus.from(secretsStore.secrets)

        let allP = chatConfig.allPersonas
        bridge.personaPresets = allP
        let savedPersonaId = chatConfig.activePersonaId ?? "tsundere_cat"
        bridge.activePersonaId = allP.contains(where: { $0.id == savedPersonaId }) ? savedPersonaId : "tsundere_cat"
        bridge.systemPromptText = chatConfig.systemPrompt

        let activeBankDir = audioManager.activeVoiceBankDirURL
        let isBuiltInPersona = (bridge.activePersonaId == "tsundere_cat")

        // Refresh active voice bank (built-in `tsundere_cat` loads catalog + customs; custom personas start at 0 isolated lines!)
        let fm = FileManager.default
        let existingById = Dictionary(uniqueKeysWithValues: bridge.dialogueEntries.map { ($0.id, $0) })
        let builtInSet = Set(Self.dialogueCatalog.map { $0.file })
        let catByEventKey = Dictionary(uniqueKeysWithValues: DialogueEventOption.all.map { ($0.eventKey, $0.category) })

        var includedBuiltInCount = 0
        var entries: [DialogueEntry] = []
        if isBuiltInPersona {
            for item in Self.dialogueCatalog {
                guard audioManager.manifest[item.eventKey]?.contains(item.file) == true else { continue }
                includedBuiltInCount += 1
                let existing = existingById[item.file]
                let diskText = audioManager.voiceTexts[item.file] ?? item.defaultText
                let isDirty = existing?.isDirty ?? false
                let txt = isDirty ? (existing?.text ?? diskText) : diskText
                let exists = fm.fileExists(atPath: activeBankDir.appendingPathComponent(item.file).path)
                entries.append(DialogueEntry(
                    id: item.file, titleKey: item.titleKey, category: item.category, eventKey: item.eventKey,
                    text: txt, isDirty: isDirty || !exists, isRecording: existing?.isRecording ?? false, hasAudioFile: exists, isCustom: false
                ))
            }
            bridge.deletedBuiltInCount = max(0, Self.dialogueCatalog.count - includedBuiltInCount)
        } else {
            bridge.deletedBuiltInCount = 0
        }

        // Append persisted custom clips from active persona's manifest.json (`isCustom = true`)!
        var seenCustom = Set<String>()
        for opt in DialogueEventOption.all {
            let files = audioManager.manifest[opt.eventKey] ?? []
            for fn in files where (!isBuiltInPersona || !builtInSet.contains(fn)) && !seenCustom.contains(fn) {
                seenCustom.insert(fn)
                let existing = existingById[fn]
                let diskText = audioManager.voiceTexts[fn] ?? ""
                let exists = fm.fileExists(atPath: activeBankDir.appendingPathComponent(fn).path)
                let isDirty = (existing?.isDirty ?? false) || !exists
                let txt = (existing?.isDirty == true) ? (existing?.text ?? diskText) : diskText
                let cat = catByEventKey[opt.eventKey] ?? opt.category
                entries.append(DialogueEntry(
                    id: fn, titleKey: opt.eventKey, category: cat, eventKey: opt.eventKey,
                    text: txt, isDirty: isDirty, isRecording: existing?.isRecording ?? false, hasAudioFile: exists, isCustom: true
                ))
            }
        }
        bridge.dialogueEntries = entries
    }

    // MARK: - Voice-to-Voice & Mini Cyber Chat (Audio-Synced Reveal — ZERO 150ms Chime!)

    private func updateConversationLock() {
        alarmEngine?.isMicListening = voiceInput.isListening || isChatBusy
    }

    private func setupChatAndVoice() {
        chatPanel = HakimiChatPanelController()
        chatPanel.onSend = { [weak self] text, fromVoice in
            self?.handleChatSubmission(text: text, fromVoice: fromVoice)
        }
        chatPanel.onMicToggle = { [weak self] in self?.toggleVoiceCapture() }
        chatPanel.onClose = { [weak self] in
            guard let self = self else { return }
            self.voiceInput.cancelListening()
            self.hoverDismissedUntilLeave = true
            self.hoverEnterStartedAt = nil
            self.hoverLastInsideAt = nil
        }

        voiceInput.onListeningStateChanged = { [weak self] listening in
            guard let self = self else { return }
            self.updateConversationLock()
            self.chatPanel.setListening(listening)
            if listening {
                self.audioManager.stop()
                // Pre-warm TLS/HTTP2 connection to Fish Audio / OpenAI TTS right when mic starts!
                self.audioManager.warmUpTTSHost(ttsConfig: self.chatConfig.resolvedTTS)
                self.setState(.sideLoungeListen, showBubble: true, customText: L10n.chatListeningBubble(self.behavior.resolvedLanguage))
                self.petView.bubbleRemaining = 30.0
                self.stateRemainingSec = max(30.0, self.stateRemainingSec)
            }
        }
        // Pure voice-to-voice conversation: do NOT dictate partial transcript into the text input box!
        voiceInput.onPartialTranscript = nil
        voiceInput.onFinalTranscript = { [weak self] finalText in
            self?.handleChatSubmission(text: finalText, fromVoice: true)
        }
        voiceInput.onErrorNotice = { [weak self] msg in
            guard let self = self else { return }
            self.chatPanel.setListening(false)
            self.updateConversationLock()
            self.setState(.begAttention, showBubble: true, customText: msg)
        }
    }

    private func toggleVoiceCapture() {
        if !chatPanel.isVisible { openChatBar() }
        voiceInput.toggleListening()
    }

    private func openChatBar(focusInput: Bool = true) {
        if focusInput { clearActiveBubbleActions(dismissPanelIfAway: false) }
        let hasKey = !secretsStore.apiKey(for: chatConfig.resolvedBrain.provider).isEmpty
        chatPanel.show(below: panel.frame, mode: behavior.mode, world: behavior.activeWorld, geminiConnected: hasKey, language: behavior.resolvedLanguage, focusInput: focusInput)
    }

    static func isPointInHoverKeepAlive(mouseScreen: NSPoint, spriteScreenRect: NSRect, barScreenRect: NSRect) -> Bool {
        if spriteScreenRect != .zero && spriteScreenRect.insetBy(dx: -8, dy: -8).contains(mouseScreen) {
            return true
        }
        if barScreenRect != .zero && barScreenRect.insetBy(dx: -10, dy: -8).contains(mouseScreen) {
            return true
        }
        guard spriteScreenRect != .zero && barScreenRect != .zero else { return false }
        let minX = min(spriteScreenRect.minX, barScreenRect.minX) - 6
        let maxX = max(spriteScreenRect.maxX, barScreenRect.maxX) + 6
        let minY = min(spriteScreenRect.minY, barScreenRect.maxY) - 6
        let maxY = max(spriteScreenRect.minY, barScreenRect.maxY) + 6
        return mouseScreen.x >= minX && mouseScreen.x <= maxX && mouseScreen.y >= minY && mouseScreen.y <= maxY
    }

    private func evaluateChatBarHover(mouseScreen: NSPoint, localPt: NSPoint, now: Date = Date()) {
        if manuallyHidden || !panel.isVisible || isDragging || isContextMenuOpen {
            hoverEnterStartedAt = nil
            return
        }
        let onSprite = petView.isPointOnSprite(localPt)
        if chatPanel.isVisible {
            let spriteWinRect = petView.convert(petView.lastSpriteHitRect, to: nil)
            let spriteScreenRect = petView.lastSpriteHitRect == .zero ? .zero : panel.convertToScreen(spriteWinRect)
            let inZone = Self.isPointInHoverKeepAlive(mouseScreen: mouseScreen, spriteScreenRect: spriteScreenRect, barScreenRect: chatPanel.frame)
            if inZone || voiceInput.isListening || chatPanel.isActivelyEditingOrHasText {
                hoverLastInsideAt = now
            } else {
                if hoverLastInsideAt == nil { hoverLastInsideAt = now }
                if now.timeIntervalSince(hoverLastInsideAt!) >= 0.35 {
                    chatPanel.hide()
                    hoverEnterStartedAt = nil
                    hoverLastInsideAt = nil
                }
            }
        } else {
            if hoverDismissedUntilLeave {
                if !onSprite && !chatPanel.frame.insetBy(dx: -10, dy: -8).contains(mouseScreen) {
                    hoverDismissedUntilLeave = false
                }
                return
            }
            if onSprite {
                if hoverEnterStartedAt == nil { hoverEnterStartedAt = now }
                if now.timeIntervalSince(hoverEnterStartedAt!) >= 0.10 {
                    openChatBar(focusInput: false)
                    hoverLastInsideAt = now
                    hoverEnterStartedAt = nil
                }
            } else {
                hoverEnterStartedAt = nil
            }
        }
    }

    private func handleChatSubmission(text: String, fromVoice: Bool) {
        clearActiveBubbleActions(dismissPanelIfAway: false)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let lang = behavior.resolvedLanguage
        let brain = chatConfig.resolvedBrain
        let apiKey = secretsStore.apiKey(for: brain.provider).trimmingCharacters(in: .whitespacesAndNewlines)
        let ttsCfg = chatConfig.resolvedTTS
        let voiceMode = ttsCfg.effectiveVoiceReplyMode
        let shouldSpeakReply = behavior.resolvedSoundEnabled && ((voiceMode == "always") || (fromVoice && voiceMode == "voice_only_on_mic"))

        // Custom Persona Zero-Leak Guards (empty prompt / missing API key -> guide to Console!)
        if isCustomPersonaActive {
            if chatConfig.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let guide = L10n.customPersonaNoPromptBubble(activePersonaDisplayName, lang)
                setState(.sideLoungeListen, showBubble: true, customText: guide, consoleTargetTab: 2)
                petView.bubbleRemaining = max(9.5, behavior.bubbleDurationSec ?? 6.2)
                return
            }
            if apiKey.isEmpty {
                let localDirs = chatEngine.parseLocalAlarmDirectives(for: trimmed)
                if !localDirs.isEmpty {
                    let (chips, refusedSnooze) = alarmEngine.executeDirectives(localDirs)
                    if let (_, req, cap) = refusedSnooze {
                        triggerSnoozeRefusalFeedback(requested: req, cap: cap)
                        return
                    }
                    let summary = chips.isEmpty ? trimmed : chips.joined(separator: " · ")
                    setState(.standWave, showBubble: true, customText: L10n.customAlarmLocalActionOk(summary, lang), consoleTargetTab: 0)
                    petView.bubbleRemaining = max(8.0, behavior.bubbleDurationSec ?? 6.2)
                    audioManager.playChatCue(mood: .standWave, ttsForChat: chatConfig.ttsForChat ?? "sfx")
                    return
                }
                let guide = L10n.customPersonaNoApiKeyChatBubble(activePersonaDisplayName, lang)
                setState(.begAttention, showBubble: true, customText: guide, consoleTargetTab: 1)
                petView.bubbleRemaining = max(9.5, behavior.bubbleDurationSec ?? 6.2)
                return
            }
        }

        // Lock random idle poses & bubbles for the entire thinking + TTS wait + reply window!
        activeChatGen &+= 1
        let myChatGen = activeChatGen
        isChatBusy = true
        updateConversationLock()

        if !apiKey.isEmpty || shouldSpeakReply {
            setState(.sideLoungeListen, showBubble: true, customText: shouldSpeakReply ? L10n.chatThinkingSpeech(lang) : L10n.chatThinkingText(lang))
            petView.bubbleRemaining = 30.0
            stateRemainingSec = max(30.0, stateRemainingSec)
        }

        let epCtx = alarmEngine.buildEphemeralLLMContext()
        chatEngine.send(
            userText: trimmed,
            brain: brain,
            apiKey: apiKey,
            systemPrompt: chatConfig.systemPrompt,
            ephemeralAlarmContext: epCtx,
            isCustomPersona: isCustomPersonaActive,
            language: lang
        ) { [weak self] reply, mood, directives in
            guard let self = self else { return }

            // Execute any single-pass alarm directives first and build truthful chips!
            let (chips, refusedSnooze) = self.alarmEngine.executeDirectives(directives)
            if let (_, req, cap) = refusedSnooze {
                if self.activeChatGen == myChatGen {
                    self.isChatBusy = false
                    self.updateConversationLock()
                }
                self.triggerSnoozeRefusalFeedback(requested: req, cap: cap)
                return
            }

            let displayReply = chips.isEmpty ? reply : "\(reply)\n\(chips.joined(separator: " · "))"
            self.pendingSpeechRevealGen &+= 1
            let myRevealGen = self.pendingSpeechRevealGen

            func revealBubbleAndPose() {
                MainActor.assumeIsolated {
                    guard self.pendingSpeechRevealGen == myRevealGen else { return }
                    if self.activeChatGen == myChatGen {
                        self.isChatBusy = false
                        self.updateConversationLock()
                    }
                    self.petView.happyEyesTimer = (mood == .standWave || mood == .snackSip || mood == .musicVibe) ? 1.2 : 0
                    self.petView.hissTimer = (mood == .hiss) ? 3.2 : 0
                    self.petView.tailSpeedBoostTimer = 2.6
                    self.setState(mood, showBubble: true, customText: displayReply)
                    self.petView.bubbleRemaining = max(9.5, self.behavior.bubbleDurationSec ?? 6.2)
                    self.stateRemainingSec = max(14.0, self.petView.bubbleRemaining + 2.0)
                }
            }

            if shouldSpeakReply {
                // Audio-Synced Reveal (NO 150ms chime!): hold thinking text until audio begins OR 12s safety cap!
                self.showSpeech(L10n.chatThinkingSpeech(self.behavior.resolvedLanguage))
                self.petView.bubbleRemaining = 30.0
                self.stateRemainingSec = max(30.0, self.stateRemainingSec)
                self.audioManager.speakDynamicReply(reply, ttsConfig: ttsCfg, secrets: self.secretsStore.secrets, language: self.behavior.resolvedLanguage) {
                    revealBubbleAndPose()
                }
            } else {
                // Typed silent turns reveal immediately on LLM response!
                revealBubbleAndPose()
                self.audioManager.playChatCue(mood: mood, ttsForChat: self.chatConfig.ttsForChat ?? "sfx")
            }
        }
    }

    // MARK: - Bubble Interactive Button Handlers

    private func handleBubblePrimaryAction(explicitAlarmId: String? = nil) {
        let lang = behavior.resolvedLanguage
        switch petView.bubbleActionMode {
        case .checkIn:
            let cid = activeCheckInAlarmId
            clearActiveBubbleActions(dismissPanelIfAway: false)
            alarmEngine.confirmRandomCheckIn(alarmId: cid)
            petView.happyEyesTimer = 1.4
            let matched = audioManager.playEventWithText("alarm_checkin_ok", fallbackSfx: "sfx_pat.wav")
            let msg = isCustomPersonaActive
                ? (matched ?? L10n.customAlarmReturnAck(lang))
                : (matched ?? "哼哼，算你老实～过会儿本大小姐还要再来突击检查一次哦✨")
            setState(.standWave, showBubble: true, customText: msg)

        case .alarmRinging(let hasPostAckChecks):
            let aid = explicitAlarmId ?? activeBubbleAlarmId
            clearActiveBubbleActions(dismissPanelIfAway: false)
            if hasPostAckChecks { activateAntigravityApp() }
            if let updated = alarmEngine.acknowledgeReturn(id: aid, explicitGeneralDone: !hasPostAckChecks) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
                    guard let self = self else { return }
                    let curLang = self.behavior.resolvedLanguage
                    self.repositionRelativeToAntigravity(force: true)
                    self.petView.happyEyesTimer = 1.4
                    let msg: String
                    if updated.status == .verifyingStage3 {
                        let matched = self.audioManager.playEventWithText("alarm_return_verify", fallbackSfx: "sfx_pat.wav")
                        msg = self.isCustomPersonaActive
                            ? (matched ?? L10n.customAlarmReturnAck(curLang))
                            : (matched ?? "闹钟音乐停啦！接下来 \(updated.stage3VerifyMin) 分钟我会悄悄确认你稳稳在线哦✨")
                    } else if updated.status == .provisionalWorking {
                        let matched = self.audioManager.playEventWithText("alarm_return_provisional", fallbackSfx: "sfx_pat.wav")
                        msg = self.isCustomPersonaActive
                            ? (matched ?? L10n.customAlarmReturnAck(curLang))
                            : (matched ?? "太好啦！回到工作台咯✨ 待会儿我会随机探头抽查 + \(updated.surpriseCheckDelayMin) 分钟突击检查哦～")
                    } else {
                        let matched = self.audioManager.playEventWithText("alarm_ack_general", fallbackSfx: "sfx_pat.wav")
                        msg = self.isCustomPersonaActive
                            ? (matched ?? L10n.customAlarmReturnAck(curLang))
                            : (matched ?? "收到啦！本次提醒圆满完成喵✨")
                    }
                    self.setState(.standWave, showBubble: true, customText: msg)
                }
            }

        default:
            // Legacy passive nudge CTA
            clearActiveBubbleActions(dismissPanelIfAway: false)
            activateAntigravityApp()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self] in
                guard let self = self else { return }
                let curLang = self.behavior.resolvedLanguage
                self.repositionRelativeToAntigravity(force: true)
                self.petView.happyEyesTimer = 1.4
                let matched = self.audioManager.playEventWithText("click_happy", fallbackSfx: "sfx_pat.wav")
                let msg = self.isCustomPersonaActive
                    ? (matched ?? L10n.customAlarmReturnAck(curLang))
                    : (matched ?? "太好啦！算力已经帮你热好机啦✨")
                self.setState(.standWave, showBubble: true, customText: msg)
            }
        }
        syncBridgeState()
    }

    private func handleBubbleDismissAction() {
        switch petView.bubbleActionMode {
        case .checkIn:
            let cid = activeCheckInAlarmId
            clearActiveBubbleActions(dismissPanelIfAway: false)
            alarmEngine.caughtSlackingOnCheckIn(alarmId: cid)
        case .alarmRinging:
            let aid = activeBubbleAlarmId
            clearActiveBubbleActions(dismissPanelIfAway: true)
            _ = alarmEngine.cancelOrCloseAlarm(id: aid)
        default:
            audioManager.stop()
            clearActiveBubbleActions(dismissPanelIfAway: true)
        }
        syncBridgeState()
    }

    private func clearActiveBubbleActions(dismissPanelIfAway: Bool) {
        popupOverrideRemaining = 0
        activeBubbleAlarmId = nil
        activeCheckInAlarmId = nil
        petView.bubbleActionMode = .none
        petView.hissTimer = 0
        petView.needsDisplay = true
        if dismissPanelIfAway {
            updateVisibilityForFrontmostApp()
            if antigravityIsActive { repositionRelativeToAntigravity(force: true) }
        }
    }

    private func activateAntigravityApp() {
        if let agApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == antigravityBundleID }) {
            agApp.activate(options: [.activateAllWindows])
        } else if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: antigravityBundleID) {
            NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
        }
    }

    // MARK: - Load All 11 Articulated Sprite Packs

    private func loadPNG(_ filename: String) -> NSImage? {
        NSImage(contentsOf: spritesDirURL.appendingPathComponent(filename))
    }

    private func loadSpritePacks() {
        if let body = loadPNG("sunny_rest_body.png") {
            posePacks["sunny_rest"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("sunny_rest_ear_twitch.png"), tail: loadPNG("sunny_rest_tail.png"),
                blinkHalf: loadPNG("sunny_rest_blink_half.png"), blinkClosed: loadPNG("sunny_rest_blink_closed.png"), eyesHappy: loadPNG("sunny_rest_eyes_happy.png"),
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 184, artHeight: 172, perchBaselineArtPx: 12, headTopArtPx: 166, headCenterFracX: 0.45,
                tailPivotX: 140, tailPivotTopY: 141
            )
        }
        if let body = loadPNG("rainy_peek_body.png") {
            posePacks["rainy_peek"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("rainy_peek_ear_twitch.png"), tail: loadPNG("rainy_peek_tail.png"),
                blinkHalf: loadPNG("rainy_peek_blink_half.png"), blinkClosed: loadPNG("rainy_peek_blink_closed.png"), eyesHappy: loadPNG("rainy_peek_eyes_happy.png"),
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 184, artHeight: 172, perchBaselineArtPx: 12, headTopArtPx: 162, headCenterFracX: 0.44,
                tailPivotX: 138, tailPivotTopY: 150
            )
        }
        if let body = loadPNG("side_lounge_listen_body.png") {
            let fL = loadPNG("side_lounge_listen_foot_l.png").map { ArticulatedPart(image: $0, pivotX: 184, pivotTopY: 130, behindBody: true) }
            let fR = loadPNG("side_lounge_listen_foot_r.png").map { ArticulatedPart(image: $0, pivotX: 191, pivotTopY: 138, behindBody: true) }
            posePacks["side_lounge_listen"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("side_lounge_listen_ear_twitch.png"), tail: loadPNG("side_lounge_listen_tail.png"),
                blinkHalf: loadPNG("side_lounge_listen_blink_half.png"), blinkClosed: loadPNG("side_lounge_listen_blink_closed.png"), eyesHappy: loadPNG("side_lounge_listen_eyes_happy.png"),
                armLeft: nil, armRight: nil, footKickLeft: fL, footKickRight: fR, crtBezel: nil,
                artWidth: 244, artHeight: 172, perchBaselineArtPx: 10, headTopArtPx: 159, headCenterFracX: 0.30,
                tailPivotX: 150, tailPivotTopY: 105
            )
        }
        if let body = loadPNG("watch_tv_ignore_body.png") {
            posePacks["watch_tv_ignore"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("watch_tv_ignore_ear_twitch.png"), tail: loadPNG("watch_tv_ignore_tail.png"),
                blinkHalf: loadPNG("watch_tv_ignore_blink_half.png"), blinkClosed: loadPNG("watch_tv_ignore_blink_closed.png"), eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil,
                crtBezel: CRTBezelSpec(x: 46, topY: 80, w: 54, h: 68, faceGlowX: 0.56, faceGlowY: 0.48),
                artWidth: 264, artHeight: 184, perchBaselineArtPx: 10, headTopArtPx: 162, headCenterFracX: 0.65,
                tailPivotX: 214, tailPivotTopY: 152
            )
        }
        if let body = loadPNG("stand_wave_body.png") {
            let arm = loadPNG("stand_wave_arm.png").map { ArticulatedPart(image: $0, pivotX: 44, pivotTopY: 102, behindBody: true) }
            posePacks["stand_wave"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("stand_wave_ear_twitch.png"), tail: loadPNG("stand_wave_tail.png"),
                blinkHalf: loadPNG("stand_wave_blink_half.png"), blinkClosed: loadPNG("stand_wave_blink_closed.png"), eyesHappy: loadPNG("stand_wave_eyes_happy.png"),
                armLeft: arm, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 196, artHeight: 208, perchBaselineArtPx: 5, headTopArtPx: 202, headCenterFracX: 0.47,
                tailPivotX: 124, tailPivotTopY: 166
            )
        }
        if let body = loadPNG("stretch_yawn_body.png") {
            let armL = loadPNG("stretch_yawn_arm_l.png").map { ArticulatedPart(image: $0, pivotX: 43, pivotTopY: 102, behindBody: true) }
            let armR = loadPNG("stretch_yawn_arm_r.png").map { ArticulatedPart(image: $0, pivotX: 117, pivotTopY: 106, behindBody: true) }
            posePacks["stretch_yawn"] = PoseSpritePack(
                body: body, earTwitch: nil, tail: loadPNG("stretch_yawn_tail.png"),
                blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
                armLeft: armL, armRight: armR, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 196, artHeight: 208, perchBaselineArtPx: 5, headTopArtPx: 202, headCenterFracX: 0.48,
                tailPivotX: 114, tailPivotTopY: 164
            )
        }
        if let body = loadPNG("hiss_429_body.png") {
            posePacks["hiss_429"] = PoseSpritePack(
                body: body, earTwitch: nil, tail: loadPNG("hiss_429_tail.png"),
                blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 188, artHeight: 172, perchBaselineArtPx: 12, headTopArtPx: 166, headCenterFracX: 0.46,
                tailPivotX: 144, tailPivotTopY: 144
            )
        }
        if let body = loadPNG("sleep_curl_body.png") {
            posePacks["sleep_curl"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("sleep_curl_ear_twitch.png"), tail: loadPNG("sleep_curl_tail.png"),
                blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil,
                artWidth: 216, artHeight: 152, perchBaselineArtPx: 10, headTopArtPx: 146, headCenterFracX: 0.42,
                tailPivotX: 176, tailPivotTopY: 118
            )
        }
        if let body = loadPNG("beg_attention_body.png") {
            let acc = ProceduralAccentSpec(tearLeftX: 52, tearLeftTopY: 83, tearRightX: 88, tearRightTopY: 85)
            posePacks["beg_attention"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("beg_attention_ear_twitch.png"), tail: loadPNG("beg_attention_tail.png"),
                blinkHalf: loadPNG("beg_attention_blink_half.png"), blinkClosed: loadPNG("beg_attention_blink_closed.png"), eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil, accent: acc,
                artWidth: 196, artHeight: 208, perchBaselineArtPx: 5, headTopArtPx: 202, headCenterFracX: 0.44,
                tailPivotX: 124, tailPivotTopY: 156
            )
        }
        if let body = loadPNG("snack_sip_body.png") {
            let acc = ProceduralAccentSpec(steamOriginX: 69, steamOriginTopY: 96)
            posePacks["snack_sip"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("snack_sip_ear_twitch.png"), tail: loadPNG("snack_sip_tail.png"),
                blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil, accent: acc,
                artWidth: 184, artHeight: 172, perchBaselineArtPx: 8, headTopArtPx: 166, headCenterFracX: 0.44,
                tailPivotX: 136, tailPivotTopY: 141
            )
        }
        if let body = loadPNG("music_vibe_body.png") {
            let acc = ProceduralAccentSpec(headphoneLeftX: 40, headphoneLeftTopY: 78, headphoneRightX: 125, headphoneRightTopY: 87)
            posePacks["music_vibe"] = PoseSpritePack(
                body: body, earTwitch: loadPNG("music_vibe_ear_twitch.png"), tail: loadPNG("music_vibe_tail.png"),
                blinkHalf: nil, blinkClosed: nil, eyesHappy: nil,
                armLeft: nil, armRight: nil, footKickLeft: nil, footKickRight: nil, crtBezel: nil, accent: acc,
                artWidth: 196, artHeight: 208, perchBaselineArtPx: 5, headTopArtPx: 202, headCenterFracX: 0.45,
                tailPivotX: 126, tailPivotTopY: 162
            )
        }
    }

    // MARK: - 4-Preset Theme Sync & Window Tracking

    private func detectAntigravityTheme() -> (mode: String, world: String, key: String)? {
        guard let data = try? Data(contentsOf: appStorageURL),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        var themeName: String? = obj["theme-preset-dark"] as? String
        if (themeName == nil || themeName!.isEmpty),
           let cacheStr = obj["jetski.pluginThemePresetCache.v1"] as? String,
           let cacheData = cacheStr.data(using: .utf8),
           let cacheObj = try? JSONSerialization.jsonObject(with: cacheData) as? [String: Any],
           let dark = cacheObj["dark"] as? [String: Any] {
            themeName = dark["name"] as? String
        }
        guard let raw = themeName, !raw.isEmpty else { return nil }
        let low = raw.lowercased()
        let mode: String
        if low.contains("雨") || low.contains("rain") { mode = "rainy" }
        else if low.contains("晴") || low.contains("clear") || low.contains("sunny") { mode = "sunny" }
        else { return nil }
        let world = (low.contains("九龙") || low.contains("九龍") || low.contains("kowloon")) ? "kowloon" : "showa"
        return (mode, world, "\(world):\(mode)")
    }

    private func syncThemeFromAntigravity(forceInitial: Bool, greet: Bool = true) {
        let mtime = fileMtime(appStorageURL)
        if !forceInitial && mtime == appStorageMtime { return }
        appStorageMtime = mtime
        guard let detected = detectAntigravityTheme() else { return }
        if forceInitial {
            lastDetectedPresetKey = detected.key
            var changed = false
            if behavior.mode != detected.mode { behavior.mode = detected.mode; changed = true }
            if behavior.world != detected.world { behavior.world = detected.world; changed = true }
            if changed { saveBehavior() }
            return
        }
        if detected.key != lastDetectedPresetKey {
            lastDetectedPresetKey = detected.key
            behavior.world = detected.world
            petView.currentWorld = detected.world
            let hasKey = !secretsStore.apiKey(for: chatConfig.resolvedBrain.provider).isEmpty
            chatPanel?.applyTheme(mode: detected.mode, world: detected.world, geminiConnected: hasKey)
            if behavior.mode != detected.mode {
                switchMode(detected.mode, persist: true, greet: greet)
            } else {
                petView.currentMode = detected.mode
                petView.needsDisplay = true
                saveBehavior()
                if greet && !isCustomPersonaActive && !alarmEngine.isInQuietHours(alarmEngine.data.quietHours) {
                    let label = detected.world == "kowloon" ? "九龙夜城" : "昭和夜城"
                    showSpeech("切换到了\(label)频道喵～气泡配色也跟着变好啦✨")
                }
                statusItem?.menu = buildMenu()
            }
            syncBridgeState()
        }
    }

    private func findAntigravityWindowRect() -> NSRect? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 1080.0
        var bestRect: NSRect?
        var bestArea: CGFloat = 0
        for w in list {
            let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
            let layer = (w[kCGWindowLayer as String] as? Int) ?? -1
            guard layer == 0, owner == "Antigravity" else { continue }
            guard let b = w[kCGWindowBounds as String] as? [String: Any],
                  let x = b["X"] as? CGFloat, let yTop = b["Y"] as? CGFloat,
                  let width = b["Width"] as? CGFloat, let height = b["Height"] as? CGFloat,
                  width >= 480, height >= 360 else { continue }
            if width * height > bestArea {
                bestArea = width * height
                bestRect = NSRect(x: x, y: primaryHeight - (yTop + height), width: width, height: height)
            }
        }
        return bestRect
    }

    private func computeComposerPerchOrigin(for agRect: NSRect, panelSize: NSSize) -> NSPoint {
        let panelY = agRect.minY + 114.0 - 24.0
        let targetCenterX = agRect.minX + agRect.width * 0.62
        let minX = agRect.minX + 280.0
        let maxX = max(minX, agRect.maxX - panelSize.width - 28.0)
        return clampOriginToVisibleScreens(NSPoint(x: max(minX, min(maxX, targetCenterX - panelSize.width * 0.5)), y: panelY), size: panelSize)
    }

    private func clampOriginToVisibleScreens(_ origin: NSPoint, size: NSSize) -> NSPoint {
        let targetScreen = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x: origin.x + size.width * 0.5, y: origin.y + size.height * 0.5)) }) ?? NSScreen.main
        guard let vf = targetScreen?.visibleFrame else { return origin }
        return NSPoint(
            x: floor(max(vf.minX, min(vf.maxX - size.width, origin.x))),
            y: floor(max(vf.minY - 12, min(vf.maxY - size.height, origin.y)))
        )
    }

    private func repositionRelativeToAntigravity(force: Bool) {
        guard !isDragging, panel != nil, let agRect = findAntigravityWindowRect() else { return }
        if !force, let prev = lastAntigravityRect,
           abs(prev.minX - agRect.minX) < 1 && abs(prev.minY - agRect.minY) < 1 &&
           abs(prev.width - agRect.width) < 1 && abs(prev.height - agRect.height) < 1 { return }
        lastAntigravityRect = agRect
        let size = panel.frame.size
        let target = (anchorMode == "custom" && customRelOffset != nil)
            ? clampOriginToVisibleScreens(NSPoint(x: agRect.minX + customRelOffset!.x, y: agRect.minY + customRelOffset!.y), size: size)
            : computeComposerPerchOrigin(for: agRect, panelSize: size)
        if abs(panel.frame.origin.x - target.x) >= 1 || abs(panel.frame.origin.y - target.y) >= 1 {
            panel.setFrameOrigin(target)
        }
    }

    // MARK: - Config Persistence & Hot-Reload

    private func fileMtime(_ url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate]) as? Date
    }

    private func loadConfigs(force: Bool) {
        let decoder = JSONDecoder()
        let bMtime = fileMtime(behaviorURL)
        if force || (bMtime != nil && bMtime != behaviorMtime) {
            if let data = try? Data(contentsOf: behaviorURL), let cfg = try? decoder.decode(BehaviorConfig.self, from: data) {
                let oldMode = behavior.mode, oldScale = behavior.scale, oldLang = behavior.resolvedLanguage
                behavior = cfg; behaviorMtime = bMtime
                if !force {
                    petView?.currentWorld = cfg.activeWorld
                    if oldScale != cfg.scale { applyWindowSize(preserveCenter: true) }
                    if oldMode != cfg.mode { switchMode(cfg.mode, persist: false, greet: true) }
                    if oldLang != cfg.resolvedLanguage {
                        applyLanguageEverywhere(cfg.resolvedLanguage)
                    }
                    applyAudioSettings()
                    updateVisibilityForFrontmostApp()
                }
            }
        }
        let dMtime = fileMtime(dialogueURL)
        if force || (dMtime != nil && dMtime != dialogueMtime) {
            if let data = try? Data(contentsOf: dialogueURL), let dlg = try? decoder.decode(DialogueConfig.self, from: data) {
                dialogues = dlg; dialogueMtime = dMtime
            }
        }
        if force, let data = try? Data(contentsOf: nudgeURL), let nc = try? decoder.decode(NudgeConfig.self, from: data) {
            legacyNudge = nc
            // One-time import of legacy nudge.json audio preferences into behaviors.json so nudge.json is retired!
            var migratedAudio = false
            if behavior.soundEnabled == nil { behavior.soundEnabled = nc.soundEnabled; migratedAudio = true }
            if behavior.volume == nil { behavior.volume = nc.volume; migratedAudio = true }
            if migratedAudio { saveBehavior() }
        }
        if force {
            applyAudioSettings()
        }
        let cMtime = fileMtime(chatURL)
        if force || (cMtime != nil && cMtime != chatMtime) {
            if let data = try? Data(contentsOf: chatURL), let cc = try? decoder.decode(ChatConfig.self, from: data) {
                chatConfig = cc; chatMtime = cMtime
                let hasKey = !secretsStore.apiKey(for: chatConfig.resolvedBrain.provider).isEmpty
                chatPanel?.applyTheme(mode: behavior.mode, world: behavior.activeWorld, geminiConnected: hasKey)
            }
        }
    }

    private func applyAudioSettings() {
        audioManager?.soundEnabled = behavior.resolvedSoundEnabled
        audioManager?.volume = Float(max(behavior.resolvedVoiceVolume, behavior.resolvedSfxVolume))
        audioManager?.voiceVolume = Float(behavior.resolvedVoiceVolume)
        audioManager?.sfxVolume = Float(behavior.resolvedSfxVolume)
    }

    private func saveBehavior() {
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(behavior) {
            try? data.write(to: behaviorURL, options: .atomic)
            behaviorMtime = fileMtime(behaviorURL)
        }
    }

    private func saveLegacyNudge() {
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(legacyNudge) {
            try? data.write(to: nudgeURL, options: .atomic)
        }
    }

    private func saveChatConfig() {
        let clean = chatConfig.normalizedForSave()
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(clean) {
            try? data.write(to: chatURL, options: .atomic)
            chatMtime = fileMtime(chatURL)
        }
    }

    private func savePosition() {
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted]
        var relX: Double? = nil, relY: Double? = nil
        if let ag = findAntigravityWindowRect() {
            relX = Double(panel.frame.origin.x - ag.minX); relY = Double(panel.frame.origin.y - ag.minY)
            customRelOffset = NSPoint(x: relX!, y: relY!)
        }
        let pos = SavedPosition(anchorMode: anchorMode, x: Double(panel.frame.origin.x), y: Double(panel.frame.origin.y), relX: relX, relY: relY)
        if let data = try? enc.encode(pos) { try? data.write(to: positionURL, options: .atomic) }
    }

    // MARK: - Panel & Menu Bar

    private func desiredPanelSize() -> NSSize {
        let s = CGFloat(max(0.65, min(1.75, behavior.scale)))
        let w = max(326.0, ceil(250.0 * s + 64.0))
        let h = ceil(24.0 + 212.0 * s + 148.0)
        return NSSize(width: w, height: h)
    }

    private func computeInitialFrame() -> NSRect {
        let size = desiredPanelSize()
        if let data = try? Data(contentsOf: positionURL),
           let pos = try? JSONDecoder().decode(SavedPosition.self, from: data),
           pos.anchorMode == "custom" {
            anchorMode = "custom"
            if let rx = pos.relX, let ry = pos.relY {
                customRelOffset = NSPoint(x: rx, y: ry)
                if let ag = findAntigravityWindowRect() {
                    return NSRect(origin: clampOriginToVisibleScreens(NSPoint(x: ag.minX + rx, y: ag.minY + ry), size: size), size: size)
                }
            }
            return NSRect(origin: clampOriginToVisibleScreens(NSPoint(x: pos.x, y: pos.y), size: size), size: size)
        }
        anchorMode = "composer"
        if let ag = findAntigravityWindowRect() { return NSRect(origin: computeComposerPerchOrigin(for: ag, panelSize: size), size: size) }
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSRect(x: screen.midX - size.width * 0.5 + 120, y: screen.minY + 90, width: size.width, height: size.height)
    }

    private func setupPanel() {
        let frame = computeInitialFrame()
        panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.level = .floating; panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovable = false; panel.ignoresMouseEvents = false

        petView = HakimiPetView(frame: NSRect(origin: .zero, size: frame.size))
        petView.autoresizingMask = [.width, .height]
        petView.petScale = CGFloat(max(0.65, min(1.75, behavior.scale)))
        petView.currentWorld = behavior.activeWorld
        petView.currentLanguage = behavior.resolvedLanguage
        petView.onClick = { [weak self] in self?.handleClick() }
        petView.onNudgeReturnClick = { [weak self] in self?.handleBubblePrimaryAction() }
        petView.onNudgeSnoozeClick = { [weak self] screenRect in
            guard let self = self else { return }
            let aid = self.activeBubbleAlarmId ?? self.alarmEngine.currentlyRingingAlarm?.id ?? ""
            if !aid.isEmpty { self.openSnoozePopover(alarmId: aid, anchorRect: screenRect) }
        }
        petView.onNudgeDismissClick = { [weak self] in self?.handleBubbleDismissAction() }
        petView.onOpenConsoleFromBubble = { [weak self] in
            guard let self = self else { return }
            self.openConsole(tab: self.bubbleConsoleTargetTab)
        }
        petView.onDragBegan = { [weak self] pt in
            guard let self = self else { return }
            self.isDragging = true; self.panel.ignoresMouseEvents = false; self.dragStartOrigin = self.panel.frame.origin; self.dragStartMouse = pt
        }
        petView.onDragged = { [weak self] pt in
            guard let self = self else { return }
            self.panel.setFrameOrigin(NSPoint(x: self.dragStartOrigin.x + (pt.x - self.dragStartMouse.x), y: self.dragStartOrigin.y + (pt.y - self.dragStartMouse.y)))
            if self.chatPanel.isVisible { self.chatPanel.positionBelow(petPanelFrame: self.panel.frame) }
        }
        petView.onDragEnded = { [weak self] in
            guard let self = self else { return }
            self.isDragging = false; self.anchorMode = "custom"; self.savePosition(); self.statusItem.menu = self.buildMenu()
        }
        petView.onRightClick = { [weak self] event in self?.showContextMenu(event: event) }
        panel.contentView = petView
    }

    private func applyWindowSize(preserveCenter: Bool) {
        let newSize = desiredPanelSize()
        var origin = panel.frame.origin
        if preserveCenter { origin.x = panel.frame.midX - newSize.width * 0.5; origin.y = panel.frame.minY }
        panel.setFrame(NSRect(origin: clampOriginToVisibleScreens(origin, size: newSize), size: newSize), display: true)
        petView.petScale = CGFloat(max(0.65, min(1.75, behavior.scale)))
        if anchorMode == "composer" { repositionRelativeToAntigravity(force: true) }
        if chatPanel?.isVisible == true { chatPanel.positionBelow(petPanelFrame: panel.frame) }
        petView.needsDisplay = true
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button { btn.title = "✦"; btn.toolTip = L10n.statusTooltip(behavior.resolvedLanguage) }
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let lang = behavior.resolvedLanguage
        let menu = NSMenu()

        // Conditional emergency shutoff pinned at VERY TOP whenever ringing or looping
        if audioManager.isLoopingAlarmMusic || alarmEngine.currentlyRingingAlarm != nil {
            let stopItem = NSMenuItem(title: L10n.menuStopRinging(lang), action: #selector(menuEmergencyStop), keyEquivalent: "")
            stopItem.target = self; menu.addItem(stopItem)
            menu.addItem(.separator())
        }

        // Group 1: Console
        let consoleItem = NSMenuItem(title: L10n.menuOpenConsole(lang), action: #selector(menuOpenConsoleAlarms), keyEquivalent: "")
        consoleItem.target = self; menu.addItem(consoleItem)

        let alarmsItem = NSMenuItem(title: L10n.menuOpenAlarms(lang), action: #selector(menuOpenConsoleAlarms), keyEquivalent: "")
        alarmsItem.target = self; menu.addItem(alarmsItem)

        let apiItem = NSMenuItem(title: L10n.menuOpenAPI(lang), action: #selector(menuOpenConsoleModels), keyEquivalent: "")
        apiItem.target = self; menu.addItem(apiItem)

        let personaItem = NSMenuItem(title: L10n.menuOpenPersona(lang), action: #selector(menuOpenConsolePersona), keyEquivalent: "")
        personaItem.target = self; menu.addItem(personaItem)

        menu.addItem(.separator())

        // Group 2: Frequent Actions (Quick Timers + Chat Bar Submenu)
        let quickTimerSub = NSMenu()
        for m in alarmEngine.data.alarmModes {
            let displayName = L10n.modeDisplayName(m, lang: lang)
            let mi = NSMenuItem(title: L10n.menuModeItem(displayName, defaultMin: m.defaultDurationMin, lang), action: #selector(menuStartQuickTimerPreset(_:)), keyEquivalent: "")
            mi.target = self; mi.representedObject = m.id
            quickTimerSub.addItem(mi)
        }
        if !alarmEngine.data.alarmModes.isEmpty {
            quickTimerSub.addItem(.separator())
        }
        let manageTimersItem = NSMenuItem(title: L10n.menuManageAlarms(lang), action: #selector(menuOpenConsoleAlarms), keyEquivalent: "")
        manageTimersItem.target = self; quickTimerSub.addItem(manageTimersItem)
        let quickTimerRoot = NSMenuItem(title: L10n.menuQuickTimersRoot(lang), action: nil, keyEquivalent: "")
        quickTimerRoot.submenu = quickTimerSub
        menu.addItem(quickTimerRoot)

        let voiceChatItem = NSMenuItem(title: L10n.menuVoiceChat(lang), action: #selector(menuStartVoiceChat), keyEquivalent: "")
        voiceChatItem.target = self; menu.addItem(voiceChatItem)

        menu.addItem(.separator())

        // Group 3: Pet Controls
        let poseMenu = NSMenu()
        for (poseKey, sel) in [
            ("rest", #selector(menuDoRest)),
            ("lounge", #selector(menuDoLounge)),
            ("watchTv", #selector(menuDoWatchTv)),
            ("wave", #selector(menuDoWave)),
            ("stretch", #selector(menuDoStretch)),
            ("sleep", #selector(menuDoSleep)),
            ("beg", #selector(menuDoBeg)),
            ("snack", #selector(menuDoSnack)),
            ("music", #selector(menuDoMusic)),
            ("peek", #selector(menuDoPeek)),
            ("hiss", #selector(menuDoHiss))
        ] {
            let item = NSMenuItem(title: L10n.menuPose(poseKey, lang), action: sel, keyEquivalent: "")
            item.target = self; poseMenu.addItem(item)
        }
        let poseRoot = NSMenuItem(title: L10n.menuPosesRoot(lang), action: nil, keyEquivalent: "")
        poseRoot.submenu = poseMenu
        menu.addItem(poseRoot)

        let soundItem = NSMenuItem(title: L10n.menuSoundEnabled(lang), action: #selector(menuToggleSound), keyEquivalent: "")
        soundItem.target = self; soundItem.state = behavior.resolvedSoundEnabled ? .on : .off
        menu.addItem(soundItem)

        let snapItem = NSMenuItem(title: L10n.menuSnapToComposer(lang), action: #selector(menuSnapToComposer), keyEquivalent: "")
        snapItem.target = self; snapItem.state = anchorMode == "composer" ? .on : .off
        menu.addItem(snapItem)

        let followItem = NSMenuItem(title: L10n.menuFollowAntigravity(lang), action: #selector(menuToggleFollow), keyEquivalent: "")
        followItem.target = self; followItem.state = behavior.followAntigravity ? .on : .off
        menu.addItem(followItem)

        let hideItem = NSMenuItem(title: L10n.menuToggleHidden(isHidden: manuallyHidden, lang), action: #selector(menuToggleHidden), keyEquivalent: "")
        hideItem.target = self; menu.addItem(hideItem)

        menu.addItem(.separator())

        // Group 4: System
        let quitItem = NSMenuItem(title: L10n.menuQuit(lang), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self; menu.addItem(quitItem)
        return menu
    }

    private func showContextMenu(event: NSEvent) {
        isContextMenuOpen = true
        if chatPanel.isVisible && !voiceInput.isListening && !chatPanel.isActivelyEditingOrHasText {
            chatPanel.hide()
            hoverDismissedUntilLeave = true
        }
        NSMenu.popUpContextMenu(buildMenu(), with: event, for: petView)
        isContextMenuOpen = false
    }

    // MARK: - Workspace, Sleep, Screen Lock & Antigravity Lifecycle Observers

    private func setupWorkspaceObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(handleAppActivated(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleAppLaunched(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleAppTerminated(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleSystemSleep(_:)), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleSystemSleep(_:)), name: NSWorkspace.screensDidSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(handleSystemWake(_:)), name: NSWorkspace.didWakeNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(handleScreenLocked(_:)), name: NSNotification.Name("com.apple.screenIsLocked"), object: nil)
    }

    @objc private func handleAppActivated(_ note: Notification) {
        updateVisibilityForFrontmostApp()
        if antigravityIsActive { repositionRelativeToAntigravity(force: true) }
    }
    @objc private func handleAppLaunched(_ note: Notification) {
        if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
           app.bundleIdentifier == antigravityBundleID {
            alarmEngine.handleAntigravityLaunched()
        }
    }
    @objc private func handleAppTerminated(_ note: Notification) {
        if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
           app.bundleIdentifier == antigravityBundleID {
            alarmEngine.handleAntigravityTerminated()
        }
        updateVisibilityForFrontmostApp()
    }
    @objc private func handleSystemSleep(_ note: Notification) { alarmEngine.handleSystemSleepOrLock(reason: "电脑或屏幕休眠") }
    @objc private func handleScreenLocked(_ note: Notification) { alarmEngine.handleSystemSleepOrLock(reason: "锁屏 (Cmd+Ctrl+Q)") }
    @objc private func handleSystemWake(_ note: Notification) { alarmEngine.handleSystemWake() }

    private func updateVisibilityForFrontmostApp() {
        if manuallyHidden { panel.orderOut(nil); chatPanel?.hide(); statusItem.menu = buildMenu(); return }
        let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        antigravityIsActive = (front == antigravityBundleID || front == selfBundleID)
        let shouldShowPet = !behavior.followAntigravity || antigravityIsActive || popupOverrideRemaining > 0 || chatPanel?.isActivelyEditingOrHasText == true || audioManager.isLoopingAlarmMusic || isChatBusy || voiceInput.isListening
        if shouldShowPet {
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
            if chatPanel?.isVisible == true && !isChatBusy && !voiceInput.isListening {
                chatPanel.hide()
            }
        }
        statusItem.menu = buildMenu()
    }

    // MARK: - 11-Pose State Machine & 60fps Tick

    private func packForState(_ state: PetState) -> PoseSpritePack? {
        switch state {
        case .rest:             return posePacks["sunny_rest"] ?? posePacks["rainy_peek"]
        case .sideLoungeListen: return posePacks["side_lounge_listen"] ?? posePacks["sunny_rest"]
        case .watchTvIgnore:    return posePacks["watch_tv_ignore"] ?? posePacks["side_lounge_listen"] ?? posePacks["sunny_rest"]
        case .standWave:        return posePacks["stand_wave"] ?? posePacks["sunny_rest"]
        case .stretchYawn:      return posePacks["stretch_yawn"] ?? posePacks["sunny_rest"]
        case .sleepCurl:        return posePacks["sleep_curl"] ?? posePacks["side_lounge_listen"] ?? posePacks["sunny_rest"]
        case .begAttention:     return posePacks["beg_attention"] ?? posePacks["rainy_peek"] ?? posePacks["sunny_rest"]
        case .snackSip:         return posePacks["snack_sip"] ?? posePacks["sunny_rest"]
        case .musicVibe:        return posePacks["music_vibe"] ?? posePacks["sunny_rest"]
        case .peek:             return posePacks["rainy_peek"] ?? posePacks["sunny_rest"]
        case .hiss:             return posePacks["hiss_429"] ?? posePacks["rainy_peek"]
        case .doze:             return posePacks["sleep_curl"] ?? posePacks["sunny_rest"]
        }
    }

    private func setState(_ state: PetState, showBubble: Bool, customText: String? = nil, consoleTargetTab: Int? = nil) {
        let changed = (petView.currentState != state)
        petView.currentMode = behavior.mode
        petView.currentWorld = behavior.activeWorld
        petView.currentState = state
        petView.currentPack = packForState(state)
        if changed { petView.poseTransitionTimer = 0.24 }
        if state == .doze { dozeDrowsyTimer = 1.1; petView.eyePhase = .halfBlink }
        else { dozeDrowsyTimer = 0; petView.eyePhase = .open }

        let modeCfg = behavior.mode == "rainy" ? behavior.rainy : behavior.sunny
        let lo = max(3.0, min(modeCfg.minDurationSec, modeCfg.maxDurationSec))
        let hi = max(lo + 1.0, max(modeCfg.minDurationSec, modeCfg.maxDurationSec))
        stateRemainingSec = (state == .stretchYawn) ? Double.random(in: 5.5 ... 7.5) : Double.random(in: lo ... hi)

        if showBubble, let t = (customText ?? defaultLine(for: state)) {
            showSpeech(t, consoleTargetTab: consoleTargetTab)
        }
        petView.needsDisplay = true
    }

    private func defaultLine(for state: PetState) -> String? {
        if isCustomPersonaActive { return nil }
        if behavior.mode == "rainy" {
            switch state {
            case .watchTvIgnore:    return (dialogues.rainy.watchTvIgnore ?? dialogues.rainy.watchTv)?.randomElement()
            case .sideLoungeListen: return dialogues.rainy.sideLoungeListen?.randomElement() ?? dialogues.sunny.sideLoungeListen?.randomElement()
            case .peek:             return dialogues.rainy.peek.randomElement()
            case .standWave:        return dialogues.sunny.standWave?.randomElement() ?? dialogues.rainy.click.randomElement()
            case .stretchYawn:      return dialogues.rainy.stretchYawn?.randomElement() ?? dialogues.rainy.doze.randomElement()
            case .sleepCurl:        return dialogues.rainy.sleepCurl?.randomElement() ?? dialogues.sunny.sleepCurl?.randomElement()
            case .begAttention:     return dialogues.rainy.begAttention?.randomElement() ?? dialogues.sunny.begAttention?.randomElement()
            case .snackSip:         return dialogues.rainy.snackSip?.randomElement() ?? dialogues.sunny.snackSip?.randomElement()
            case .musicVibe:        return dialogues.rainy.musicVibe?.randomElement() ?? dialogues.sunny.musicVibe?.randomElement()
            case .doze:             return dialogues.rainy.doze.randomElement()
            case .hiss:             return dialogues.rainy.multiClickHiss.randomElement()
            default:                return dialogues.rainy.peek.randomElement()
            }
        } else {
            switch state {
            case .sideLoungeListen: return dialogues.sunny.sideLoungeListen?.randomElement() ?? dialogues.sunny.idle.randomElement()
            case .standWave:        return dialogues.sunny.standWave?.randomElement() ?? dialogues.sunny.click.randomElement()
            case .stretchYawn:      return dialogues.sunny.stretchYawn?.randomElement() ?? dialogues.sunny.idle.randomElement()
            case .sleepCurl:        return dialogues.sunny.sleepCurl?.randomElement() ?? dialogues.sunny.doze?.randomElement()
            case .begAttention:     return dialogues.sunny.begAttention?.randomElement() ?? dialogues.sunny.idle.randomElement()
            case .snackSip:         return dialogues.sunny.snackSip?.randomElement() ?? dialogues.sunny.idle.randomElement()
            case .musicVibe:        return dialogues.sunny.musicVibe?.randomElement() ?? dialogues.sunny.idle.randomElement()
            case .watchTvIgnore:    return (dialogues.rainy.watchTvIgnore ?? dialogues.rainy.watchTv)?.randomElement()
            case .doze:             return dialogues.sunny.doze?.randomElement() ?? "呼噜……稍微眯三秒钟就好……"
            case .hiss:             return dialogues.sunny.multiClickHiss.randomElement()
            default:                return dialogues.sunny.idle.randomElement()
            }
        }
    }

    private func showSpeech(_ text: String, consoleTargetTab: Int? = nil) {
        if let tab = consoleTargetTab {
            bubbleConsoleTargetTab = tab
            petView.showHeaderConsoleButton = true
        } else {
            bubbleConsoleTargetTab = 0
            petView.showHeaderConsoleButton = false
        }
        petView.bubbleFullText = text
        petView.bubbleVisibleChars = 1
        petView.bubbleTypeTimer = 0
        petView.bubbleFadeInTimer = 0.18
        petView.bubbleAlpha = 0.05
        petView.bubbleRemaining = behavior.bubbleDurationSec ?? 6.2
        petView.needsDisplay = true
    }

    private func pickNextState() {
        let modeCfg = behavior.mode == "rainy" ? behavior.rainy : behavior.sunny
        let w = modeCfg.weights
        let pool: [(PetState, Int)] = behavior.mode == "rainy" ? [
            (.watchTvIgnore, max(0, w.watchTvIgnore ?? w.watchTv ?? 24)),
            (.sideLoungeListen, max(0, w.sideLoungeListen ?? 16)),
            (.snackSip, max(0, w.snackSip ?? 15)), (.musicVibe, max(0, w.musicVibe ?? 12)),
            (.peek, max(0, w.peek ?? 11)), (.sleepCurl, max(0, w.sleepCurl ?? 10)),
            (.stretchYawn, max(0, w.stretchYawn ?? 6)), (.begAttention, max(0, w.begAttention ?? 4)),
            (.standWave, max(0, w.standWave ?? 2))
        ] : [
            (.rest, max(0, w.rest ?? 24)), (.sideLoungeListen, max(0, w.sideLoungeListen ?? 16)),
            (.snackSip, max(0, w.snackSip ?? 14)), (.musicVibe, max(0, w.musicVibe ?? 14)),
            (.standWave, max(0, w.standWave ?? w.happy ?? 12)), (.stretchYawn, max(0, w.stretchYawn ?? 8)),
            (.sleepCurl, max(0, w.sleepCurl ?? 7)), (.begAttention, max(0, w.begAttention ?? 5))
        ]
        let total = pool.reduce(0) { $0 + $1.1 }
        var picked: PetState = behavior.mode == "rainy" ? .watchTvIgnore : .rest
        if total > 0 {
            var roll = Int.random(in: 0 ..< total)
            for (st, wt) in pool { if roll < wt { picked = st; break }; roll -= wt }
        }
        let shouldShowIdleBubble = isCustomPersonaActive ? false : (Double.random(in: 0 ... 1) < modeCfg.idleBubbleChance)
        setState(picked, showBubble: shouldShowIdleBubble)
    }

    private func handleClick() {
        let now = Date()
        let lang = behavior.resolvedLanguage
        recentClicks = recentClicks.filter { now.timeIntervalSince($0) <= behavior.multiClickWindowSec }
        recentClicks.append(now)

        if recentClicks.count >= max(2, behavior.multiClickHissCount) {
            recentClicks.removeAll()
            if chatPanel.isVisible { voiceInput.cancelListening(); chatPanel.hide() }
            petView.hissTimer = 3.2; petView.happyEyesTimer = 0
            let matchedHiss = audioManager.playEventWithText("hiss_429", fallbackSfx: "sfx_hiss.wav")
            if isCustomPersonaActive {
                if let h = matchedHiss {
                    setState(.hiss, showBubble: true, customText: h)
                } else {
                    setState(.hiss, showBubble: true, customText: L10n.customPersonaNoLinesBubble(activePersonaDisplayName, lang), consoleTargetTab: 2)
                }
            } else {
                let fallbackHiss = behavior.mode == "rainy" ? dialogues.rainy.multiClickHiss.randomElement() : dialogues.sunny.multiClickHiss.randomElement()
                setState(.hiss, showBubble: true, customText: matchedHiss ?? fallbackHiss)
            }
            stateRemainingSec = 3.4
            petView.spawnParticle(kind: .alert429, color: NSColor(calibratedRed: 251/255, green: 113/255, blue: 133/255, alpha: 1.0), pixelSize: 2.2)
            return
        }

        if petView.currentState == .sleepCurl {
            petView.clickPopTimer = 0.28; petView.tailSpeedBoostTimer = 2.0
            let matchedWake = audioManager.playEventWithText("wake_sleep", fallbackSfx: "sfx_sleep.wav")
            if isCustomPersonaActive {
                if let w = matchedWake {
                    setState(.stretchYawn, showBubble: true, customText: w)
                } else {
                    setState(.stretchYawn, showBubble: true, customText: L10n.customPersonaNoLinesBubble(activePersonaDisplayName, lang), consoleTargetTab: 2)
                }
            } else {
                let fallbackWake = dialogues.sunny.wakeSleep?.randomElement()
                setState(.stretchYawn, showBubble: true, customText: matchedWake ?? fallbackWake ?? "呜咪……干嘛戳醒本大小姐啦💦")
            }
            stateRemainingSec = 6.5
            return
        }

        petView.hissTimer = 0; petView.clickPopTimer = 0.28; petView.happyEyesTimer = 1.15; petView.tailSpeedBoostTimer = 2.4
        let cycle: [PetState] = [.standWave, .sideLoungeListen, .snackSip, .musicVibe, .peek]
        let nextPose = cycle[clickCycleIdx % cycle.count]
        clickCycleIdx += 1
        let matchedClick = audioManager.playEventWithText("click_happy", fallbackSfx: "sfx_pat.wav")
        if isCustomPersonaActive {
            if let c = matchedClick {
                setState(nextPose, showBubble: true, customText: c)
            } else {
                setState(nextPose, showBubble: true, customText: L10n.customPersonaNoLinesBubble(activePersonaDisplayName, lang), consoleTargetTab: 2)
            }
        } else {
            let fallbackClick = behavior.mode == "rainy" ? dialogues.rainy.click.randomElement() : dialogues.sunny.click.randomElement()
            setState(nextPose, showBubble: true, customText: matchedClick ?? fallbackClick)
        }
        stateRemainingSec = 7.2
        petView.spawnParticle(kind: .heart, color: NSColor(calibratedRed: 255/255, green: 102/255, blue: 178/255, alpha: 1.0), pixelSize: 2.0)
    }

    private func tick(dt: Double) {
        if !panel.isVisible { return }
        petView.animTime += dt

        if popupOverrideRemaining > 0 && !audioManager.isLoopingAlarmMusic {
            popupOverrideRemaining = max(0, popupOverrideRemaining - dt)
            if popupOverrideRemaining == 0 {
                clearActiveBubbleActions(dismissPanelIfAway: true)
            }
        }

        let targetFreq: Double, targetAmp: Double
        switch petView.currentState {
        case .rest:             targetFreq = petView.tailSpeedBoostTimer > 0 ? 12.6 : 6.4; targetAmp = petView.tailSpeedBoostTimer > 0 ? 0.34 : 0.24
        case .sideLoungeListen: targetFreq = petView.tailSpeedBoostTimer > 0 ? 11.5 : 5.6; targetAmp = petView.tailSpeedBoostTimer > 0 ? 0.30 : 0.23
        case .watchTvIgnore:    targetFreq = 4.2; targetAmp = 0.20
        case .standWave:        targetFreq = 12.2; targetAmp = 0.32
        case .stretchYawn:      targetFreq = 4.4; targetAmp = 0.18
        case .sleepCurl:        targetFreq = 2.0; targetAmp = 0.13
        case .begAttention:     targetFreq = 5.4; targetAmp = 0.21
        case .snackSip:         targetFreq = 4.8; targetAmp = 0.22
        case .musicVibe:        targetFreq = .pi * 2.0; targetAmp = 0.30
        case .peek:             targetFreq = petView.tailSpeedBoostTimer > 0 ? 11.8 : 7.8; targetAmp = petView.tailSpeedBoostTimer > 0 ? 0.32 : 0.26
        case .doze:             targetFreq = 2.2; targetAmp = 0.12
        case .hiss:             targetFreq = 58.0; targetAmp = 0.10
        }
        let blend = min(1.0, dt * 8.0)
        petView.tailFreqCurrent += (targetFreq - petView.tailFreqCurrent) * blend
        petView.tailAmpCurrent  += (targetAmp - petView.tailAmpCurrent) * blend
        petView.tailPhase += dt * petView.tailFreqCurrent

        if petView.poseTransitionTimer > 0 { petView.poseTransitionTimer = max(0, petView.poseTransitionTimer - dt) }
        if petView.tailSpeedBoostTimer > 0 { petView.tailSpeedBoostTimer = max(0, petView.tailSpeedBoostTimer - dt) }
        if petView.happyEyesTimer > 0 { petView.happyEyesTimer = max(0, petView.happyEyesTimer - dt) }
        if petView.earTwitchTimer > 0 { petView.earTwitchTimer = max(0, petView.earTwitchTimer - dt) }
        if petView.clickPopTimer > 0 { petView.clickPopTimer = max(0, petView.clickPopTimer - dt) }

        if petView.hissTimer > 0 && !audioManager.isLoopingAlarmMusic {
            petView.hissTimer = max(0, petView.hissTimer - dt)
            if petView.hissTimer == 0 && petView.currentState == .hiss {
                setState(behavior.mode == "rainy" ? .peek : .rest, showBubble: false)
            }
        }

        if petView.currentState == .doze {
            if dozeDrowsyTimer > 0 { dozeDrowsyTimer -= dt; petView.eyePhase = .halfBlink } else { petView.eyePhase = .closed }
        } else if petView.currentState != .hiss && petView.currentState != .stretchYawn && petView.currentState != .sleepCurl && petView.happyEyesTimer <= 0 {
            if blinkStage > 0 {
                blinkStageTimer -= dt
                if blinkStageTimer <= 0 {
                    blinkStage += 1
                    switch blinkStage {
                    case 2: petView.eyePhase = .closed; blinkStageTimer = 0.085
                    case 3: petView.eyePhase = .halfBlink; blinkStageTimer = 0.055
                    default: petView.eyePhase = .open; blinkStage = 0; blinkCooldown = Double.random(in: 2.8 ... 5.4)
                    }
                }
            } else {
                blinkCooldown -= dt
                if blinkCooldown <= 0 { blinkStage = 1; petView.eyePhase = .halfBlink; blinkStageTimer = 0.055 }
            }
        }

        if petView.currentState != .hiss && petView.currentState != .stretchYawn {
            earTwitchCooldown -= dt
            let earInterval: ClosedRange<Double> = (petView.currentState == .begAttention) ? (2.2 ... 4.0) : (4.5 ... 8.5)
            if earTwitchCooldown <= 0 { petView.earTwitchTimer = 0.14; earTwitchCooldown = Double.random(in: earInterval) }
        }

        if let full = petView.bubbleFullText {
            if petView.bubbleVisibleChars < full.count {
                petView.bubbleTypeTimer += dt
                let adv = Int(petView.bubbleTypeTimer * 38.0)
                if adv > 0 {
                    petView.bubbleVisibleChars = min(full.count, petView.bubbleVisibleChars + adv)
                    petView.bubbleTypeTimer -= Double(adv) / 38.0
                }
            }
            if petView.bubbleFadeInTimer > 0 {
                petView.bubbleFadeInTimer = max(0, petView.bubbleFadeInTimer - dt)
                petView.bubbleAlpha = CGFloat(1.0 - petView.bubbleFadeInTimer / 0.18)
            } else if petView.bubbleRemaining > 0 && !audioManager.isLoopingAlarmMusic && !isChatBusy {
                petView.bubbleRemaining -= dt
                petView.bubbleAlpha = petView.bubbleRemaining < 0.65 ? CGFloat(max(0, petView.bubbleRemaining / 0.65)) : 1.0
                if petView.bubbleRemaining <= 0 { petView.bubbleFullText = nil; petView.bubbleAlpha = 0 }
            }
        }

        for i in stride(from: petView.particles.count - 1, through: 0, by: -1) {
            petView.particles[i].age += dt
            let breeze = CGFloat(sin(petView.particles[i].age * 4.5) * 6.0)
            petView.particles[i].x += (petView.particles[i].vx + breeze) * CGFloat(dt)
            petView.particles[i].y += petView.particles[i].vy * CGFloat(dt)
            if petView.particles[i].age >= petView.particles[i].lifetime { petView.particles.remove(at: i) }
        }

        particleCooldown -= dt
        if particleCooldown <= 0 {
            switch petView.currentState {
            case .rest:
                let m = Bool.random()
                petView.spawnParticle(kind: m ? .music : .star4, color: m ? NSColor(calibratedRed: 103/255, green: 232/255, blue: 249/255, alpha: 1) : NSColor(calibratedRed: 255/255, green: 209/255, blue: 102/255, alpha: 1))
                particleCooldown = Double.random(in: 2.4 ... 4.0)
            case .sideLoungeListen:
                petView.spawnParticle(kind: .heart, color: NSColor(calibratedRed: 255/255, green: 146/255, blue: 214/255, alpha: 1))
                particleCooldown = Double.random(in: 2.2 ... 3.8)
            case .standWave:
                petView.spawnParticle(kind: .star4, color: NSColor(calibratedRed: 255/255, green: 209/255, blue: 102/255, alpha: 1))
                particleCooldown = Double.random(in: 1.4 ... 2.3)
            case .sleepCurl, .doze:
                petView.spawnParticle(kind: .zzz, color: NSColor(calibratedRed: 183/255, green: 148/255, blue: 255/255, alpha: 1))
                particleCooldown = Double.random(in: 1.5 ... 2.4)
            case .musicVibe:
                petView.spawnParticle(kind: .music, color: NSColor(calibratedRed: 56/255, green: 232/255, blue: 255/255, alpha: 1))
                particleCooldown = Double.random(in: 0.95 ... 1.6)
            default:
                particleCooldown = 2.6
            }
        }

        if !voiceInput.isListening && !isChatBusy && !audioManager.isPlayingAudio && popupOverrideRemaining <= 0 && !audioManager.isLoopingAlarmMusic {
            stateRemainingSec -= dt
            if stateRemainingSec <= 0 { pickNextState() }
        }
        petView.needsDisplay = true
    }

    // MARK: - Menu Actions

    private func openConsole(tab: Int) {
        syncBridgeState()
        consoleWindow.show(initialTab: tab)
    }

    private func switchMode(_ mode: String, persist: Bool, greet: Bool) {
        behavior.mode = mode; if persist { saveBehavior() }; petView.hissTimer = 0
        let shouldGreet = greet && !alarmEngine.isInQuietHours(alarmEngine.data.quietHours)
        if mode == "rainy" {
            let m = shouldGreet ? audioManager.playEventWithText("greeting_rainy", fallbackSfx: "sfx_pat.wav") : nil
            if isCustomPersonaActive {
                setState(.watchTvIgnore, showBubble: shouldGreet && m != nil, customText: m)
            } else {
                setState(.watchTvIgnore, showBubble: shouldGreet, customText: m ?? dialogues.greeting.rainy.randomElement())
            }
        } else {
            let m = shouldGreet ? audioManager.playEventWithText("greeting_sunny", fallbackSfx: "sfx_pat.wav") : nil
            if isCustomPersonaActive {
                setState(.rest, showBubble: shouldGreet && m != nil, customText: m)
            } else {
                setState(.rest, showBubble: shouldGreet, customText: m ?? dialogues.greeting.sunny.randomElement())
            }
        }
        statusItem?.menu = buildMenu()
    }

    @objc private func menuEmergencyStop() {
        alarmEngine.emergencyStopAllRinging()
        clearActiveBubbleActions(dismissPanelIfAway: false)
        syncBridgeState()
    }
    @objc private func menuOpenConsoleAlarms() { openConsole(tab: 0) }
    @objc private func menuOpenConsoleModels() { openConsole(tab: 1) }
    @objc private func menuOpenConsolePersona() { openConsole(tab: 2) }
    private func startQuickTimerFromPreset(modeId: String) {
        let lang = behavior.resolvedLanguage
        switch alarmEngine.createAlarmFromPreset(modeId: modeId, source: "manual") {
        case .success(let rec):
            let mode = alarmEngine.data.alarmModes.first(where: { $0.id == modeId }) ?? alarmEngine.activeMode
            let tf = DateFormatter(); tf.dateFormat = "HH:mm"
            let due = tf.string(from: rec.triggerAt)
            syncBridgeState()
            statusItem?.menu = buildMenu()
            let bubble = L10n.quickTimerStartedBubble(
                label: rec.label,
                minutes: mode.defaultDurationMin,
                dueHHMM: due,
                lang
            )
            setState(.standWave, showBubble: true, customText: bubble)
        case .failure(let err):
            showSpeech(err.localizedDescription)
        }
    }
    @objc private func menuStartQuickTimerPreset(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String {
            startQuickTimerFromPreset(modeId: id)
        }
    }
    @objc private func menuStartVoiceChat() {
        if !chatPanel.isVisible { openChatBar(focusInput: false) }
        if !voiceInput.isListening { voiceInput.toggleListening() }
    }
    @objc private func menuToggleSound() {
        let next = !behavior.resolvedSoundEnabled
        behavior.soundEnabled = next
        if !next { audioManager.stop() }
        applyAudioSettings(); saveBehavior(); syncBridgeState(); statusItem.menu = buildMenu()
    }
    private func triggerMenuPoseWithAudio(_ state: PetState, eventKey: String, fallbackSfx: String) {
        let m = audioManager.playEventWithText(eventKey, fallbackSfx: fallbackSfx)
        if isCustomPersonaActive && m == nil {
            setState(state, showBubble: true, customText: L10n.customPersonaNoLinesBubble(activePersonaDisplayName, behavior.resolvedLanguage), consoleTargetTab: 2)
        } else {
            setState(state, showBubble: true, customText: m)
        }
    }

    @objc private func menuDoRest() { setState(.rest, showBubble: true) }
    @objc private func menuDoLounge() { setState(.sideLoungeListen, showBubble: true) }
    @objc private func menuDoWatchTv() { setState(.watchTvIgnore, showBubble: true) }
    @objc private func menuDoWave() { petView.happyEyesTimer = 1.2; triggerMenuPoseWithAudio(.standWave, eventKey: "click_happy", fallbackSfx: "sfx_pat.wav") }
    @objc private func menuDoStretch() { setState(.stretchYawn, showBubble: true) }
    @objc private func menuDoSleep() { setState(.sleepCurl, showBubble: true); audioManager.playEvent("sfx_sleep", fallbackSfx: "sfx_sleep.wav") }
    @objc private func menuDoBeg() { triggerMenuPoseWithAudio(.begAttention, eventKey: "nudge_distract", fallbackSfx: "sfx_nudge.wav") }
    @objc private func menuDoSnack() { triggerMenuPoseWithAudio(.snackSip, eventKey: "snack_sip", fallbackSfx: "sfx_snack.wav") }
    @objc private func menuDoMusic() { triggerMenuPoseWithAudio(.musicVibe, eventKey: "music_vibe", fallbackSfx: "sfx_music.wav") }
    @objc private func menuDoPeek() { setState(.peek, showBubble: true) }
    @objc private func menuDoHiss() { petView.hissTimer = 3.2; triggerMenuPoseWithAudio(.hiss, eventKey: "hiss_429", fallbackSfx: "sfx_hiss.wav") }
    @objc private func menuSnapToComposer() {
        anchorMode = "composer"; customRelOffset = nil
        repositionRelativeToAntigravity(force: true); savePosition()
        if !isCustomPersonaActive {
            showSpeech("嗖——已经稳稳回到聊天框上方啦喵✨")
        }
        statusItem.menu = buildMenu()
    }
    @objc private func menuToggleFollow() { behavior.followAntigravity.toggle(); saveBehavior(); updateVisibilityForFrontmostApp() }
    @objc private func menuToggleHidden() { manuallyHidden.toggle(); updateVisibilityForFrontmostApp() }
    @objc private func menuQuit() { audioManager.stop(); voiceInput.cancelListening(); NSApp.terminate(nil) }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = HakimiAppDelegate()
    app.delegate = delegate
    app.run()
}
