import AppKit
import AVFoundation
import CoreGraphics
import Foundation
import Speech

// MARK: - Single-Pass Inline Alarm Directives (Zero 2x RPM Burn!)

enum ParsedAlarmDirective: Equatable {
    case set(delayMin: Int?, atHHMM: String?, label: String, kind: AlarmKind?, preReminderMin: Int?, simple: Bool = false)
    case cancel(target: String, id: String?, match: String?)
    case snooze(delayMin: Int, id: String?)
    case ack(id: String?)
    case switchMode(name: String)
}

// MARK: - Lazy Native macOS Mandarin Voice Input Manager (Speech.framework + AVAudioEngine)

final class HakimiVoiceInputManager {
    private var speechRecognizer: SFSpeechRecognizer?
    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var silenceTimer: Timer?
    private var latestTranscript: String = ""
    private var hasDeliveredFinal: Bool = false

    private(set) var isListening: Bool = false
    var currentLanguage: AppLanguage = .zh

    var onListeningStateChanged: ((Bool) -> Void)?
    var onPartialTranscript: ((String) -> Void)?
    var onFinalTranscript: ((String) -> Void)?
    var onErrorNotice: ((String) -> Void)?

    func toggleListening() {
        if isListening { finishAndDeliver() } else { requestPermissionsAndStart() }
    }

    func cancelListening() {
        cleanupSession()
        onListeningStateChanged?(false)
    }

    private func requestPermissionsAndStart() {
        SFSpeechRecognizer.requestAuthorization { [weak self] speechStatus in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard speechStatus == .authorized else {
                    self.onErrorNotice?("呜……需要在「系统设置 → 隐私与安全性 → 语音识别」里允许哈基米听你说话哦💦")
                    return
                }
                AVCaptureDevice.requestAccess(for: .audio) { micGranted in
                    DispatchQueue.main.async {
                        if micGranted { self.beginRecognitionSession() }
                        else { self.onErrorNotice?("呜……需要在「系统设置 → 隐私与安全性 → 麦克风」里打开权限，我才能听见主人的声音呀💦") }
                    }
                }
            }
        }
    }

    private func beginRecognitionSession() {
        cleanupSession()
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: L10n.speechLocale(currentLanguage)))
            ?? SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
            ?? SFSpeechRecognizer()
        guard let recognizer = recognizer, recognizer.isAvailable else {
            onErrorNotice?("语音识别服务暂时没准备好💦 先打字聊两句吧～")
            return
        }
        speechRecognizer = recognizer

        let engine = AVAudioEngine()
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        audioEngine = engine
        recognitionRequest = req
        latestTranscript = ""
        hasDeliveredFinal = false

        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0 else {
            onErrorNotice?("没有检测到可用的麦克风输入设备💦")
            cleanupSession()
            return
        }

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak req] buffer, _ in
            req?.append(buffer)
        }

        engine.prepare()
        do { try engine.start() } catch {
            cleanupSession()
            onErrorNotice?("启动麦克风失败啦💦 可以稍后再点 🎤 重试～")
            return
        }

        isListening = true
        onListeningStateChanged?(true)
        resetSilenceTimer(seconds: 9.0)

        recognitionTask = recognizer.recognitionTask(with: req) { [weak self] result, error in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let result = result {
                    let txt = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !txt.isEmpty {
                        self.latestTranscript = txt
                        self.onPartialTranscript?(txt)
                        self.resetSilenceTimer(seconds: 1.6)
                    }
                    if result.isFinal { self.finishAndDeliver(); return }
                }
                if error != nil && self.isListening { self.finishAndDeliver() }
            }
        }
    }

    private func resetSilenceTimer(seconds: Double) {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            self?.finishAndDeliver()
        }
    }

    private func finishAndDeliver() {
        guard !hasDeliveredFinal else { return }
        hasDeliveredFinal = true
        let finalText = latestTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        cleanupSession()
        onListeningStateChanged?(false)
        if !finalText.isEmpty { onFinalTranscript?(finalText) }
    }

    private func cleanupSession() {
        silenceTimer?.invalidate(); silenceTimer = nil
        if let engine = audioEngine {
            if engine.isRunning { engine.stop() }
            engine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        audioEngine = nil; recognitionRequest = nil; recognitionTask = nil
        isListening = false
    }
}

// MARK: - v8.0 3-Protocol Brain Engine (`Gemini` | `OpenAI-Compatible` | `Claude`) + Single-Pass Alarm Directives

final class HakimiChatEngine {
    struct Turn { let role: String; let text: String }
    private var history: [Turn] = []
    private var localReplyIdx: Int = 0

    static let moodFormatFallbackAppendix = """
    \n[气泡输出格式] 请用 1~2 句简短自然的口语回复（不超过 65 字），并在回复最开头加上情绪标签 [mood:标签]（可选：rest, wave, lounge, peek, sleep, beg, snack, music, hiss）。
    """

    static let alarmDirectiveAppendix = """
    \n[闹钟指令协议] 仅当用户明确要求设闹钟、取消闹钟、延长闹钟、确认回来、或切换闹钟模式时，在 [mood:...] 之前额外输出一行指令（纯普通聊天绝对不要输出）：
    - 设相对闹钟：[alarm:set|in=分钟数|label=简短事项|checks=on或off|pre=15]
    - 设整点闹钟：[alarm:set|at=HH:mm|label=简短事项|checks=on或off|pre=15]
    - 取消闹钟：[alarm:cancel|target=latest或all或match|match=关键词]
    - 延长闹钟：[alarm:snooze|in=分钟数]
    - 确认回来/关闭响铃：[alarm:ack|id=all]
    - 切换闹钟模式：[alarm:mode|name=模式名]
    注意：喝水/开会/午睡/取快递/关火等单次生活提醒用 checks=off（不追催不抽查）；玩电脑/休息后叫我回工作台用 checks=on（沿用当前模式设置）。问「有哪些闹钟」直接根据上下文口头回答即可，无需输出指令。
    """

    static func defaultEndpointAndModel(for provider: BrainProvider) -> (baseUrl: String, model: String) {
        switch provider {
        case .deepseek: return ("https://api.deepseek.com/v1", "deepseek-chat")
        case .qwen: return ("https://dashscope.aliyuncs.com/compatible-mode/v1", "qwen-plus")
        case .kimi: return ("https://api.moonshot.cn/v1", "kimi-k2")
        case .minimax: return ("https://api.minimax.io/v1", "MiniMax-M4")
        case .zhipu: return ("https://open.bigmodel.cn/api/paas/v4", "glm-4-flash")
        case .openai: return ("https://api.openai.com/v1", "gpt-4o-mini")
        case .gemini: return ("", "gemini-3.5-flash-lite")
        case .claude: return ("https://api.anthropic.com", "claude-3-5-haiku-latest")
        }
    }

    func send(
        userText: String,
        brain: BrainConfig,
        apiKey: String,
        systemPrompt: String,
        ephemeralAlarmContext: String,
        isCustomPersona: Bool = false,
        language: AppLanguage = .zh,
        completion: @escaping (String, PetState, [ParsedAlarmDirective]) -> Void
    ) {
        let trimmed = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty {
            if isCustomPersona {
                let localDirs = parseLocalAlarmDirectives(for: trimmed)
                if !localDirs.isEmpty {
                    let msg = L10n.customAlarmLocalActionOk(trimmed, language)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { completion(msg, .standWave, localDirs) }
                } else {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { completion(L10n.connErrMissingKey(brain.provider.rawValue, language), .rest, []) }
                }
                return
            }
            let (reply, mood, dirs) = generateLocalReply(for: trimmed)
            appendHistory(user: trimmed, model: reply, maxTurns: brain.maxHistoryTurns)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { completion(reply, mood, dirs) }
            return
        }

        let moodExtra = systemPrompt.contains("[mood:") ? "" : Self.moodFormatFallbackAppendix
        let fullSystem = systemPrompt + moodExtra + Self.alarmDirectiveAppendix + (ephemeralAlarmContext.isEmpty ? "" : "\n" + ephemeralAlarmContext)

        switch brain.provider {
        case .gemini:
            sendGemini(userText: trimmed, brain: brain, apiKey: key, fullSystem: fullSystem, isCustomPersona: isCustomPersona, language: language, completion: completion)
        case .deepseek, .qwen, .kimi, .minimax, .zhipu, .openai:
            sendOpenAI(userText: trimmed, brain: brain, apiKey: key, fullSystem: fullSystem, isCustomPersona: isCustomPersona, language: language, completion: completion)
        case .claude:
            sendClaude(userText: trimmed, brain: brain, apiKey: key, fullSystem: fullSystem, isCustomPersona: isCustomPersona, language: language, completion: completion)
        }
    }

    /// Extracts explicit alarm directives (set/cancel/snooze/ack/mode) without returning tsundere fallback text.
    func parseLocalAlarmDirectives(for input: String) -> [ParsedAlarmDirective] {
        let (_, _, dirs) = generateLocalReply(for: input)
        return dirs
    }

    // 1) Gemini Native (`x-goog-api-key`)
    private func sendGemini(userText: String, brain: BrainConfig, apiKey: String, fullSystem: String, isCustomPersona: Bool, language: AppLanguage, completion: @escaping (String, PetState, [ParsedAlarmDirective]) -> Void) {
        let model = brain.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "gemini-3.5-flash-lite" : brain.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isSafeModelSlug(model),
              let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"),
              isSafeHTTPURL(url) else {
            if isCustomPersona {
                DispatchQueue.main.async { completion(L10n.connErrInvalidURL(language), .rest, []) }
            } else {
                deliverLocalFallback(userText: userText, prefix: "", completion: completion)
            }
            return
        }
        var contents: [[String: Any]] = []
        for t in history.suffix(max(2, brain.maxHistoryTurns * 2)) {
            contents.append(["role": t.role, "parts": [["text": t.text]]])
        }
        contents.append(["role": "user", "parts": [["text": userText]]])
        let payload: [String: Any] = [
            "systemInstruction": ["parts": [["text": fullSystem]]],
            "contents": contents,
            "generationConfig": ["temperature": brain.temperature, "maxOutputTokens": 300]
        ]
        var req = URLRequest(url: url, timeoutInterval: 20.0)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            guard let self = self else { return }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 429 {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                DispatchQueue.main.async {
                    if isCustomPersona {
                        completion(L10n.connErrRateLimit(language), .rest, localDirs)
                    } else {
                        completion("哈——！云端居然给本亲女儿报 429 限额了💦 等十秒钟再戳我，先顺顺毛嘛！", .hiss, localDirs)
                    }
                }
                return
            }
            if err == nil, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let cands = json["candidates"] as? [[String: Any]],
               let content = cands.first?["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]] {
                let joined = parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
                if !joined.isEmpty {
                    let (clean, mood, dirs) = self.parseDirectivesAndMood(from: joined, isCustomPersona: isCustomPersona)
                    self.appendHistory(user: userText, model: clean, maxTurns: brain.maxHistoryTurns)
                    DispatchQueue.main.async { completion(clean, mood, dirs) }
                    return
                }
            }
            if isCustomPersona {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                let msg = localDirs.isEmpty
                    ? (code > 0 ? L10n.connErrHTTP(code, language) : L10n.connErrNetwork(err?.localizedDescription ?? "Network error", language))
                    : L10n.customAlarmLocalActionOk(userText, language)
                DispatchQueue.main.async { completion(msg, .rest, localDirs) }
            } else {
                self.deliverLocalFallback(userText: userText, prefix: "云端信号晃了一下💦（先切本地猫脑陪你）", completion: completion)
            }
        }.resume()
    }

    // 2) OpenAI-Compatible (`POST <base>/chat/completions`, `Bearer`) — shared by DeepSeek / Qwen / OpenAI
    private func sendOpenAI(userText: String, brain: BrainConfig, apiKey: String, fullSystem: String, isCustomPersona: Bool, language: AppLanguage, completion: @escaping (String, PetState, [ParsedAlarmDirective]) -> Void) {
        let defaults = Self.defaultEndpointAndModel(for: brain.provider)
        let baseRaw = brain.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        let base = baseRaw.isEmpty ? defaults.baseUrl : baseRaw
        let endpoint = base.hasSuffix("/chat/completions") ? base : "\(base)/chat/completions"
        guard let url = URL(string: endpoint), isSafeHTTPURL(url) else {
            if isCustomPersona {
                DispatchQueue.main.async { completion(L10n.connErrInvalidURL(language), .rest, []) }
            } else {
                deliverLocalFallback(userText: userText, prefix: "接口地址格式不对哦💦 ", completion: completion)
            }
            return
        }
        var messages: [[String: String]] = [["role": "system", "content": fullSystem]]
        for t in history.suffix(max(2, brain.maxHistoryTurns * 2)) {
            messages.append(["role": t.role == "model" ? "assistant" : "user", "content": t.text])
        }
        messages.append(["role": "user", "content": userText])
        let modelName = brain.model.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload: [String: Any] = [
            "model": modelName.isEmpty ? defaults.model : modelName,
            "messages": messages,
            "temperature": brain.temperature,
            "max_tokens": 300
        ]
        var req = URLRequest(url: url, timeoutInterval: 22.0)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            guard let self = self else { return }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 429 {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                DispatchQueue.main.async {
                    if isCustomPersona {
                        completion(L10n.connErrRateLimit(language), .rest, localDirs)
                    } else {
                        completion("哈——！接口报 429 限额啦💦 稍微等几秒再戳本大小姐吧！", .hiss, localDirs)
                    }
                }
                return
            }
            if err == nil, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let msg = choices.first?["message"] as? [String: Any],
               let text = msg["content"] as? String, !text.isEmpty {
                let (clean, mood, dirs) = self.parseDirectivesAndMood(from: text, isCustomPersona: isCustomPersona)
                self.appendHistory(user: userText, model: clean, maxTurns: brain.maxHistoryTurns)
                DispatchQueue.main.async { completion(clean, mood, dirs) }
                return
            }
            if isCustomPersona {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                let msg = localDirs.isEmpty
                    ? (code > 0 ? L10n.connErrHTTP(code, language) : L10n.connErrNetwork(err?.localizedDescription ?? "Network error", language))
                    : L10n.customAlarmLocalActionOk(userText, language)
                DispatchQueue.main.async { completion(msg, .rest, localDirs) }
            } else {
                self.deliverLocalFallback(userText: userText, prefix: "云端信号晃了一下💦（先切本地猫脑陪你）", completion: completion)
            }
        }.resume()
    }

    // 3) Claude Native (`POST <base>/v1/messages`, `x-api-key` + `anthropic-version: 2023-06-01`)
    private func sendClaude(userText: String, brain: BrainConfig, apiKey: String, fullSystem: String, isCustomPersona: Bool, language: AppLanguage, completion: @escaping (String, PetState, [ParsedAlarmDirective]) -> Void) {
        let baseRaw = brain.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        let base = baseRaw.isEmpty ? "https://api.anthropic.com" : baseRaw
        let endpoint = base.hasSuffix("/messages") ? base : (base.hasSuffix("/v1") ? "\(base)/messages" : "\(base)/v1/messages")
        guard let url = URL(string: endpoint), isSafeHTTPURL(url) else {
            if isCustomPersona {
                DispatchQueue.main.async { completion(L10n.connErrInvalidURL(language), .rest, []) }
            } else {
                deliverLocalFallback(userText: userText, prefix: "Claude 地址格式不对哦💦 ", completion: completion)
            }
            return
        }
        var messages: [[String: String]] = []
        for t in history.suffix(max(2, brain.maxHistoryTurns * 2)) {
            messages.append(["role": t.role == "model" ? "assistant" : "user", "content": t.text])
        }
        messages.append(["role": "user", "content": userText])
        let payload: [String: Any] = [
            "model": brain.model.isEmpty ? "claude-3-5-haiku-latest" : brain.model,
            "system": fullSystem,
            "messages": messages,
            "temperature": min(1.0, max(0.0, brain.temperature)),
            "max_tokens": 300
        ]
        var req = URLRequest(url: url, timeoutInterval: 22.0)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            guard let self = self else { return }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 429 {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                DispatchQueue.main.async {
                    if isCustomPersona {
                        completion(L10n.connErrRateLimit(language), .rest, localDirs)
                    } else {
                        completion("哈——！Claude 接口报 429 限额啦💦 稍微喘口气再聊嘛！", .hiss, localDirs)
                    }
                }
                return
            }
            if err == nil, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let content = json["content"] as? [[String: Any]] {
                let joined = content.compactMap { $0["text"] as? String }.joined(separator: "\n")
                if !joined.isEmpty {
                    let (clean, mood, dirs) = self.parseDirectivesAndMood(from: joined, isCustomPersona: isCustomPersona)
                    self.appendHistory(user: userText, model: clean, maxTurns: brain.maxHistoryTurns)
                    DispatchQueue.main.async { completion(clean, mood, dirs) }
                    return
                }
            }
            if isCustomPersona {
                let localDirs = self.parseLocalAlarmDirectives(for: userText)
                let msg = localDirs.isEmpty
                    ? (code > 0 ? L10n.connErrHTTP(code, language) : L10n.connErrNetwork(err?.localizedDescription ?? "Network error", language))
                    : L10n.customAlarmLocalActionOk(userText, language)
                DispatchQueue.main.async { completion(msg, .rest, localDirs) }
            } else {
                self.deliverLocalFallback(userText: userText, prefix: "云端信号晃了一下💦（先切本地猫脑陪你）", completion: completion)
            }
        }.resume()
    }

    /// Minimal 1-token live connectivity test returning `(ok, latencyMs, summary)`.
    func testConnection(brain: BrainConfig, apiKey: String, language: AppLanguage = .zh, completion: @escaping (Bool, Int, String) -> Void) {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let providerName: String
        switch brain.provider {
        case .gemini: providerName = "Gemini"
        case .deepseek: providerName = "DeepSeek"
        case .qwen: providerName = L10n.providerQwen(language)
        case .kimi: providerName = "Kimi"
        case .minimax: providerName = "MiniMax"
        case .zhipu: providerName = L10n.providerZhipu(language)
        case .openai: providerName = "OpenAI"
        case .claude: providerName = "Claude"
        }
        guard !key.isEmpty else {
            completion(false, 0, L10n.connErrMissingKey(providerName, language))
            return
        }
        let start = Date()
        let req: URLRequest
        switch brain.provider {
        case .gemini:
            let model = brain.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "gemini-3.5-flash-lite" : brain.model.trimmingCharacters(in: .whitespacesAndNewlines)
            guard isSafeModelSlug(model),
                  let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"),
                  isSafeHTTPURL(url) else {
                completion(false, 0, L10n.connErrInvalidURL(language)); return
            }
            var r = URLRequest(url: url, timeoutInterval: 12.0)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.setValue(key, forHTTPHeaderField: "x-goog-api-key")
            r.httpBody = try? JSONSerialization.data(withJSONObject: [
                "contents": [["role": "user", "parts": [["text": "ping"]]]],
                "generationConfig": ["maxOutputTokens": 8]
            ])
            req = r
        case .deepseek, .qwen, .kimi, .minimax, .zhipu, .openai:
            let defaults = Self.defaultEndpointAndModel(for: brain.provider)
            let baseRaw = brain.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
            let base = baseRaw.isEmpty ? defaults.baseUrl : baseRaw
            let endpoint = base.hasSuffix("/chat/completions") ? base : "\(base)/chat/completions"
            guard let url = URL(string: endpoint), isSafeHTTPURL(url) else { completion(false, 0, L10n.connErrInvalidURL(language)); return }
            let modelName = brain.model.trimmingCharacters(in: .whitespacesAndNewlines)
            var r = URLRequest(url: url, timeoutInterval: 12.0)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            r.httpBody = try? JSONSerialization.data(withJSONObject: [
                "model": modelName.isEmpty ? defaults.model : modelName,
                "messages": [["role": "user", "content": "ping"]],
                "max_tokens": 8
            ])
            req = r
        case .claude:
            let baseRaw = brain.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
            let base = baseRaw.isEmpty ? "https://api.anthropic.com" : baseRaw
            let endpoint = base.hasSuffix("/messages") ? base : (base.hasSuffix("/v1") ? "\(base)/messages" : "\(base)/v1/messages")
            guard let url = URL(string: endpoint), isSafeHTTPURL(url) else { completion(false, 0, L10n.connErrInvalidURL(language)); return }
            var r = URLRequest(url: url, timeoutInterval: 12.0)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.setValue(key, forHTTPHeaderField: "x-api-key")
            r.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            r.httpBody = try? JSONSerialization.data(withJSONObject: [
                "model": brain.model.isEmpty ? "claude-3-5-haiku-latest" : brain.model,
                "messages": [["role": "user", "content": "ping"]],
                "max_tokens": 8
            ])
            req = r
        }

        URLSession.shared.dataTask(with: req) { data, resp, err in
            let ms = Int(Date().timeIntervalSince(start) * 1000.0)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            DispatchQueue.main.async {
                if let e = err {
                    completion(false, ms, L10n.connErrNetwork(e.localizedDescription, language))
                } else if (200..<300).contains(code) {
                    completion(true, ms, L10n.connOk(brain.model, language))
                } else if code == 401 || code == 403 {
                    completion(false, ms, L10n.connErrAuth(code, language))
                } else if code == 429 {
                    completion(false, ms, L10n.connErrRateLimit(language))
                } else {
                    completion(false, ms, L10n.connErrHTTP(code, language))
                }
            }
        }.resume()
    }

    // MARK: - Order-Independent Global Directive & Mood Parser (Zero Tag Leaks!)

    func parseDirectivesAndMood(from raw: String, isCustomPersona: Bool = false) -> (String, PetState, [ParsedAlarmDirective]) {
        var text = raw
        var directives: [ParsedAlarmDirective] = []
        var mood: PetState = .rest

        // 1. Extract ALL [alarm:...] tags anywhere in reply
        if let rx = try? NSRegularExpression(pattern: #"\[alarm:([^\]]+)\]"#, options: [.caseInsensitive]) {
            let matches = rx.matches(in: text, range: NSRange(text.startIndex..., in: text))
            for m in matches {
                if let r = Range(m.range(at: 1), in: text) {
                    if let d = parseSingleAlarmBody(String(text[r])) { directives.append(d) }
                }
            }
            text = rx.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }

        // 2. Extract ALL [mood:...] tags anywhere in reply
        if let rx = try? NSRegularExpression(pattern: #"\[mood:([a-zA-Z0-9_]+)\]"#, options: [.caseInsensitive]) {
            let matches = rx.matches(in: text, range: NSRange(text.startIndex..., in: text))
            if let first = matches.first, let r = Range(first.range(at: 1), in: text) {
                mood = mapMoodTag(String(text[r]))
            }
            text = rx.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }

        // Strip any malformed leftover `[alarm:...` fragments
        if let broken = try? NSRegularExpression(pattern: #"\[alarm:[^\]]*$"#, options: [.caseInsensitive]) {
            text = broken.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }

        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return (clean.isEmpty ? (isCustomPersona ? "…" : "收到啦喵✨") : clean, mood, directives)
    }

    private func parseSingleAlarmBody(_ body: String) -> ParsedAlarmDirective? {
        let parts = body.split(separator: "|", omittingEmptySubsequences: false).map { String($0).trimmingCharacters(in: .whitespaces) }
        guard let action = parts.first?.lowercased(), !action.isEmpty else { return nil }
        var kv: [String: String] = [:]
        for p in parts.dropFirst() {
            if let eq = p.firstIndex(of: "=") {
                let k = String(p[..<eq]).trimmingCharacters(in: .whitespaces).lowercased()
                let v = String(p[p.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
                kv[k] = v
            }
        }
        switch action {
        case "set":
            let delayMin = (kv["in"] ?? kv["delaymin"]).flatMap { parseDurationMinutes($0) }
            let atStr = kv["at"].flatMap { $0.isEmpty ? nil : $0 }
            let label = (kv["label"] ?? "").isEmpty ? "约定提醒" : kv["label"]!
            let kind: AlarmKind?
            if let ks = kv["kind"]?.lowercased(), !ks.isEmpty {
                kind = (ks.contains("gen") || ks.contains("普通")) ? .general : .returnWork
            } else { kind = nil }
            let checksVal = kv["checks"]?.lowercased() ?? ""
            let simpleVal = kv["simple"]?.lowercased() ?? ""
            let isSimple = (kind == .general)
                || checksVal == "off" || checksVal == "false" || checksVal == "0" || checksVal == "no"
                || simpleVal == "1" || simpleVal == "true" || simpleVal == "yes" || simpleVal == "on"
            let preMin = kv["pre"].flatMap { Int($0) }
            return .set(delayMin: delayMin, atHHMM: atStr, label: label, kind: kind, preReminderMin: preMin, simple: isSimple)
        case "cancel", "delete":
            return .cancel(target: (kv["target"] ?? "latest").lowercased(), id: kv["id"], match: kv["match"])
        case "snooze", "extend":
            let mins = (kv["in"] ?? kv["delaymin"] ?? "10").trimmingCharacters(in: .whitespaces)
            return .snooze(delayMin: parseDurationMinutes(mins) ?? 10, id: kv["id"])
        case "ack", "return", "done":
            return .ack(id: kv["id"] ?? "all")
        case "mode", "switch":
            if let name = kv["name"] ?? kv["id"], !name.isEmpty { return .switchMode(name: name) }
            return nil
        default:
            return nil
        }
    }

    private func mapMoodTag(_ raw: String) -> PetState {
        switch raw.lowercased() {
        case "wave", "standwave", "happy": return .standWave
        case "lounge", "sidelounge", "listen": return .sideLoungeListen
        case "peek": return .peek
        case "sleep", "sleepcurl", "doze": return .sleepCurl
        case "beg", "begattention": return .begAttention
        case "snack", "snacksip", "coffee", "tea": return .snackSip
        case "music", "musicvibe": return .musicVibe
        case "hiss", "429": return .hiss
        case "stretch", "yawn": return .stretchYawn
        case "tv", "watchtv": return .watchTvIgnore
        default: return .rest
        }
    }

    private func appendHistory(user: String, model: String, maxTurns: Int) {
        history.append(Turn(role: "user", text: user))
        history.append(Turn(role: "model", text: model))
        let maxEntries = max(4, maxTurns * 2)
        if history.count > maxEntries { history.removeFirst(history.count - maxEntries) }
    }

    private func deliverLocalFallback(userText: String, prefix: String, completion: @escaping (String, PetState, [ParsedAlarmDirective]) -> Void) {
        let (reply, mood, dirs) = generateLocalReply(for: userText)
        DispatchQueue.main.async { completion(prefix + reply, mood, dirs) }
    }

    /// Deterministic offline/429 safety-net + zero-key high-EQ responder!
    func generateLocalReply(for input: String) -> (String, PetState, [ParsedAlarmDirective]) {
        let low = input.lowercased()
        // Urgent alarm local recognition (works even during 429/offline!)
        if low.contains("取消闹钟") || low.contains("算了别叫我") || low.contains("不用叫我") || low.contains("关闭闹钟") {
            return ("好哒，刚才那个闹钟已经帮你划掉啦！需要的时候随时再喊本大小姐喵✨", .rest, [.cancel(target: "latest", id: nil, match: nil)])
        }
        if low.contains("我回来") || low.contains("回来干活") || low.contains("知道了别响") || low.contains("收到啦") {
            return ("哼哼，总算回来啦！尾巴重新给你开机加油，待会儿我还会偷偷检查的哦✨", .standWave, [.ack(id: "all")])
        }
        if low.contains("延长") || low.contains("再玩") || low.contains("推迟") {
            if let mins = parseDurationMinutes(input) {
                return ("延长请求收到啦，让本大小姐看看规矩批不批……", .begAttention, [.snooze(delayMin: mins, id: nil)])
            }
        }
        if (low.contains("切换") || low.contains("打开")) && low.contains("模式") {
            for name in ["放风回神", "工作日冲刺", "周末防沉迷", "午休小憩", "周末", "午休", "工作日", "放风"] {
                if input.contains(name) {
                    return ("好哒！立刻切换闹钟模式喵✨", .standWave, [.switchMode(name: name)])
                }
            }
        }
        if (low.contains("叫我") || low.contains("提醒我") || low.contains("闹钟")), let mins = parseDurationMinutes(input) {
            let isSimple = low.contains("喝水") || low.contains("开会") || low.contains("午休") || low.contains("快递") || low.contains("关火")
            return ("记在小本本上啦！\(mins) 分钟后本大小姐准时来敲你门✨", .standWave, [.set(delayMin: mins, atHHMM: nil, label: input.prefix(16).description, kind: nil, preReminderMin: nil, simple: isSimple)])
        }
        if low.contains("累") || low.contains("辛苦") || low.contains("加班") || low.contains("tired") {
            return ("摸摸头！主人今天已经超级棒啦，捧杯热可可先歇三分钟，算力由本大小姐帮你撑着☕️", .snackSip, [])
        }
        if low.contains("困") || low.contains("睡") || low.contains("晚安") || low.contains("sleep") {
            return ("呼噜噜……困了就跟我一起团成猫猫球打个盹嘛，梦里全是不报 429 的小鱼干～zzz", .sleepCurl, [])
        }
        if low.contains("摸") || low.contains("顺毛") || low.contains("贴贴") || low.contains("可爱") || low.contains("喜欢") {
            return ("蹭蹭～被主人夸得尾巴都要摇成螺旋桨啦！今天特批无限额满级情绪价值给你✨", .standWave, [])
        }
        if low.contains("429") || low.contains("哈气") || low.contains("丢掉") {
            return ("哈——！才、才不许提 429 和丢掉本小姐呢！快哄我一句，否则飞机耳给你看哼！", .hiss, [])
        }
        if low.contains("歌") || low.contains("音乐") || low.contains("music") {
            return ("戴上复古随身听！哒哒哒♫ 赛博夜城 City Pop 频道已经开机，要不要一起晃两分钟？", .musicVibe, [])
        }
        let wittyPool: [(String, PetState)] = [
            ("嗯哼～我在侧躺着认真听你讲呢！展开说说嘛，本酒馆天王最喜欢接你的梗啦✨", .sideLoungeListen),
            ("呼噜……虽然刚才走神了半秒，但你说的每个字我都记在小本本上啦，继续聊嘛喵～", .rest),
            ("摇摆摇摆♪ 不管聊什么，本亲女儿今天都站在主人这边全肯定为敬！", .musicVibe)
        ]
        let pick = wittyPool[localReplyIdx % wittyPool.count]
        localReplyIdx += 1
        return (pick.0, pick.1, [])
    }
}

// MARK: - Borderless 32-Bit Cyber-Pixel Mini Chat Bar (`356×48pt` UNTOUCHED!)

final class FocusableCyberPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class CyberChatBarView: NSView {
    var palette: CyberBubblePalette = .showaClear
    var isGeminiConnected: Bool = false
    var isListeningMic: Bool = false
    var micPulsePhase: Double = 0

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        let p: CGFloat = 2.0
        func fillStepped(_ r: CGRect, cut: CGFloat, color: NSColor) {
            ctx.setFillColor(color.cgColor)
            ctx.fill(CGRect(x: r.minX + cut, y: r.minY, width: r.width - cut * 2, height: r.height))
            ctx.fill(CGRect(x: r.minX, y: r.minY + cut, width: r.width, height: r.height - cut * 2))
        }
        let outer = bounds.insetBy(dx: 2, dy: 2)
        let borderCol = isListeningMic
            ? NSColor(calibratedRed: 255/255, green: 102/255, blue: 178/255, alpha: 1.0)
            : palette.border
        fillStepped(outer.offsetBy(dx: 2, dy: -2), cut: p * 2, color: NSColor(calibratedWhite: 0, alpha: 0.45))
        fillStepped(outer, cut: p * 2, color: borderCol)
        let inner = outer.insetBy(dx: p, dy: p)
        fillStepped(inner, cut: p, color: palette.bg)

        if isListeningMic {
            let eqCol = NSColor(calibratedRed: 255/255, green: 118/255, blue: 196/255, alpha: 0.95)
            ctx.setFillColor(eqCol.cgColor)
            for b in 0..<4 {
                let h = 4.0 + 10.0 * abs(sin(micPulsePhase * 9.0 + Double(b) * 1.3))
                ctx.fill(CGRect(x: inner.minX + 10 + CGFloat(b) * 5, y: inner.midY - CGFloat(h) * 0.5, width: 2.5, height: CGFloat(h)))
            }
        }
    }
}

final class HakimiChatPanelController: NSObject, NSTextFieldDelegate {
    private let panel: FocusableCyberPanel
    private let barView: CyberChatBarView
    private let micButton: NSButton
    private let textField: NSTextField
    private let sendButton: NSButton
    private let closeButton: NSButton
    private var pulseTimer: Timer?
    var currentLanguage: AppLanguage = .zh

    var onSend: ((String, Bool) -> Void)?
    var onMicToggle: (() -> Void)?
    var onClose: (() -> Void)?
    var isVisible: Bool { panel.isVisible }
    var frame: NSRect { panel.frame }

    var isActivelyEditingOrHasText: Bool {
        if !textField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return true
        }
        guard panel.isKeyWindow, let responder = panel.firstResponder else { return false }
        if responder === textField { return true }
        if let editor = responder as? NSTextView, editor.delegate === textField {
            return true
        }
        return false
    }

    override init() {
        let size = NSSize(width: 356, height: 48)
        panel = FocusableCyberPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        barView = CyberChatBarView(frame: NSRect(origin: .zero, size: size))
        textField = NSTextField(frame: NSRect(x: 14, y: 13, width: 242, height: 22))
        micButton = NSButton(frame: NSRect(x: 262, y: 10, width: 28, height: 28))
        sendButton = NSButton(frame: NSRect(x: 294, y: 10, width: 28, height: 28))
        closeButton = NSButton(frame: NSRect(x: 328, y: 12, width: 20, height: 24))

        super.init()

        micButton.title = ""
        micButton.toolTip = "点击开始/结束语音说话（免打字语音互动）"
        micButton.isBordered = false
        micButton.imagePosition = .imageOnly
        micButton.wantsLayer = true
        micButton.layer?.backgroundColor = NSColor.clear.cgColor
        micButton.layer?.borderWidth = 0
        micButton.target = self
        micButton.action = #selector(handleMicClick)

        textField.isBordered = false
        textField.drawsBackground = false
        textField.focusRingType = .none
        textField.font = NSFont.systemFont(ofSize: 12.2, weight: .medium)
        textField.textColor = .white
        textField.placeholderAttributedString = NSAttributedString(
            string: "和哈基米说点什么...",
            attributes: [.foregroundColor: NSColor(calibratedWhite: 0.72, alpha: 0.65), .font: NSFont.systemFont(ofSize: 11.8)]
        )
        textField.delegate = self

        sendButton.title = ""
        sendButton.toolTip = "发送"
        sendButton.isBordered = false
        sendButton.imagePosition = .imageOnly
        sendButton.wantsLayer = true
        sendButton.layer?.cornerRadius = 14
        sendButton.layer?.borderWidth = 0
        let sendCfg = NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        sendButton.image = NSImage(systemSymbolName: "arrow.right", accessibilityDescription: "发送")?.withSymbolConfiguration(sendCfg)
        sendButton.contentTintColor = NSColor(calibratedRed: 10/255, green: 14/255, blue: 18/255, alpha: 1.0)
        sendButton.target = self
        sendButton.action = #selector(handleSendClick)

        closeButton.title = ""
        closeButton.toolTip = "关闭"
        closeButton.isBordered = false
        closeButton.imagePosition = .imageOnly
        let closeCfg = NSImage.SymbolConfiguration(pointSize: 11, weight: .medium)
        closeButton.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "关闭")?.withSymbolConfiguration(closeCfg)
        closeButton.target = self
        closeButton.action = #selector(handleCloseClick)

        barView.addSubview(textField)
        barView.addSubview(micButton)
        barView.addSubview(sendButton)
        barView.addSubview(closeButton)
        panel.contentView = barView
        applyLanguage(.zh)
    }

    func applyLanguage(_ lang: AppLanguage) {
        currentLanguage = lang
        micButton.toolTip = L10n.chatMicTooltip(lang)
        sendButton.toolTip = L10n.chatSendTooltip(lang)
        closeButton.toolTip = L10n.chatCloseTooltip(lang)
        updatePlaceholder()
    }

    private func updatePlaceholder() {
        if barView.isListeningMic {
            textField.placeholderAttributedString = NSAttributedString(
                string: L10n.chatPlaceholderListening(currentLanguage),
                attributes: [.foregroundColor: NSColor(calibratedRed: 103/255, green: 232/255, blue: 249/255, alpha: 0.95), .font: NSFont.systemFont(ofSize: 11.8, weight: .semibold)]
            )
        } else {
            textField.placeholderAttributedString = NSAttributedString(
                string: L10n.chatPlaceholderIdle(currentLanguage),
                attributes: [.foregroundColor: NSColor(calibratedWhite: 0.72, alpha: 0.65), .font: NSFont.systemFont(ofSize: 11.8)]
            )
        }
    }

    func applyTheme(mode: String, world: String, geminiConnected: Bool) {
        let pal = CyberBubblePalette.resolve(mode: mode, world: world, isHiss: false)
        barView.palette = pal
        barView.isGeminiConnected = geminiConnected
        textField.textColor = pal.text
        styleMicButton()
        sendButton.layer?.backgroundColor = pal.accent2.cgColor
        sendButton.layer?.borderWidth = 0
        sendButton.contentTintColor = NSColor(calibratedRed: 10/255, green: 14/255, blue: 18/255, alpha: 1.0)
        closeButton.contentTintColor = pal.text.withAlphaComponent(0.48)
        barView.needsDisplay = true
    }

    func setListening(_ listening: Bool) {
        barView.isListeningMic = listening
        styleMicButton()
        if listening {
            textField.frame = NSRect(x: 38, y: 13, width: 218, height: 22)
            textField.stringValue = ""
            textField.isEditable = false
            textField.isSelectable = false
            updatePlaceholder()
            pulseTimer?.invalidate()
            pulseTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.barView.micPulsePhase += 1.0 / 30.0
                self.barView.needsDisplay = true
            }
        } else {
            textField.frame = NSRect(x: 14, y: 13, width: 242, height: 22)
            textField.isEditable = true
            textField.isSelectable = true
            pulseTimer?.invalidate(); pulseTimer = nil
            updatePlaceholder()
        }
        barView.needsDisplay = true
    }

    func updateLiveVoiceText(_ text: String) { textField.stringValue = text }

    private func styleMicButton() {
        let pal = barView.palette
        let cfg = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        micButton.layer?.backgroundColor = NSColor.clear.cgColor
        micButton.layer?.borderWidth = 0
        if barView.isListeningMic {
            micButton.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "正在录音")?.withSymbolConfiguration(cfg)
            micButton.contentTintColor = NSColor(calibratedRed: 255/255, green: 102/255, blue: 178/255, alpha: 1.0)
        } else {
            micButton.image = NSImage(systemSymbolName: "mic", accessibilityDescription: "语音输入")?.withSymbolConfiguration(cfg)
            micButton.contentTintColor = pal.text.withAlphaComponent(0.75)
        }
    }

    /// Offline Retina preview helper for QA verification.
    func renderPreviewSnapshot(mode: String, world: String, listening: Bool, to path: String, scale: CGFloat = 2.0) {
        applyTheme(mode: mode, world: world, geminiConnected: true)
        setListening(listening)
        barView.micPulsePhase = 0.25
        barView.layoutSubtreeIfNeeded()
        barView.displayIfNeeded()
        let size = barView.bounds.size
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * scale),
            pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return }
        rep.size = size
        barView.cacheDisplay(in: barView.bounds, to: rep)
        if let png = rep.representation(using: .png, properties: [:]) {
            let url = URL(fileURLWithPath: path)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? png.write(to: url, options: .atomic)
        }
        setListening(false)
    }

    func positionBelow(petPanelFrame: NSRect) {
        let w = panel.frame.width, h = panel.frame.height
        let x = floor(petPanelFrame.midX - w * 0.5)
        let y = floor(max(12, petPanelFrame.minY - h + 16))
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    func show(below petPanelFrame: NSRect, mode: String, world: String, geminiConnected: Bool, language: AppLanguage = .zh, focusInput: Bool = true) {
        applyLanguage(language)
        applyTheme(mode: mode, world: world, geminiConnected: geminiConnected)
        positionBelow(petPanelFrame: petPanelFrame)
        if focusInput {
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(textField)
        } else {
            panel.orderFront(nil)
        }
    }

    func hide() { setListening(false); panel.orderOut(nil) }

    @objc private func handleMicClick() { onMicToggle?() }
    @objc private func handleSendClick() { submitCurrentText() }
    @objc private func handleCloseClick() { hide(); onClose?() }

    private func submitCurrentText() {
        let text = textField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        textField.stringValue = ""
        onSend?(text, false)
        panel.makeFirstResponder(nil)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) { submitCurrentText(); return true }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) { hide(); onClose?(); return true }
        return false
    }
}
