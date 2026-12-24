import Foundation

// MARK: - Hakimi v8.1 Trilingual Localization (zh / en / ja)
// Uses `AppLanguage` defined in `ModelsAndAudio.swift` (single source of truth).
// Zero emojis in UI chrome — crisp, calm copy designed for Apple / Linear / Raycast aesthetics.

enum L10n {
    // MARK: - Generic Picker Helper

    static func t(_ lang: AppLanguage, _ zh: String, _ en: String, _ ja: String) -> String {
        switch lang {
        case .zh: return zh
        case .en: return en
        case .ja: return ja
        }
    }

    // MARK: - Window Chrome & Tabs

    static func appTitle(_ lang: AppLanguage) -> String { "Hakimi" }
    static func closeHelp(_ lang: AppLanguage) -> String {
        t(lang, "关闭控制台（不退出桌宠）", "Close console (pet keeps running)", "コンソールを閉じる（ペットは継続）")
    }
    static func tabAlarms(_ lang: AppLanguage) -> String { t(lang, "闹钟", "Alarms", "アラーム") }
    static func tabAPI(_ lang: AppLanguage) -> String { t(lang, "接口与模型", "API & Voice", "APIと音声") }
    static func tabPersona(_ lang: AppLanguage) -> String { t(lang, "人设与台词", "Persona", "ペルソナ") }

    // MARK: - Shared Actions

    static func save(_ lang: AppLanguage) -> String { t(lang, "保存", "Save", "保存") }
    static func cancel(_ lang: AppLanguage) -> String { t(lang, "取消", "Cancel", "キャンセル") }
    static func delete(_ lang: AppLanguage) -> String { t(lang, "删除", "Delete", "削除") }
    static func duplicate(_ lang: AppLanguage) -> String { t(lang, "复制", "Duplicate", "複製") }
    static func reset(_ lang: AppLanguage) -> String { t(lang, "恢复默认", "Reset", "初期化") }
    static func done(_ lang: AppLanguage) -> String { t(lang, "完成", "Done", "完了") }
    static func edit(_ lang: AppLanguage) -> String { t(lang, "编辑", "Edit", "編集") }
    static func close(_ lang: AppLanguage) -> String { t(lang, "关闭", "Close", "閉じる") }
    static func off(_ lang: AppLanguage) -> String { t(lang, "关闭", "Off", "オフ") }
    static func on(_ lang: AppLanguage) -> String { t(lang, "开启", "On", "オン") }

    static func minutesCompact(_ m: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "\(m)分"
        case .en: return "\(m)m"
        case .ja: return "\(m)分"
        }
    }

    static func minutesFull(_ m: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "\(m) 分钟"
        case .en: return m == 1 ? "1 min" : "\(m) min"
        case .ja: return "\(m) 分"
        }
    }

    // MARK: - Tab 1: Alarms

    static func ringingTitle(_ lang: AppLanguage) -> String { t(lang, "正在响铃", "Ringing", "鳴動中") }
    static func stopRinging(_ lang: AppLanguage) -> String { t(lang, "停止响铃", "Stop", "停止") }

    static func emptyAlarmTitle(_ lang: AppLanguage) -> String {
        t(lang, "暂无进行中的闹钟", "No active alarms", "進行中のアラームはありません")
    }
    static func emptyAlarmHint(_ lang: AppLanguage) -> String {
        t(lang, "点下方「开始」启动倒计时，或在聊天栏说「20 分钟后叫我」。", "Click Start below to begin a timer, or ask Hakimi in chat.", "下の「開始」でタイマーを起動するか、チャットで頼んでください。")
    }

    static func alarmImBack(_ lang: AppLanguage) -> String { t(lang, "我回来了", "I'm Back", "戻った") }
    static func alarmAck(_ lang: AppLanguage) -> String { t(lang, "完成", "Complete", "完了") }
    static func alarmExtend(_ lang: AppLanguage) -> String { t(lang, "延长", "Extend", "延長") }
    static func alarmUpcoming(_ lang: AppLanguage) -> String { t(lang, "其他闹钟", "Upcoming", "その他のアラーム") }
    static func alarmTargetAt(_ hhmm: String, _ lang: AppLanguage) -> String {
        t(lang, "预计 \(hhmm)", "at \(hhmm)", "\(hhmm) 予定")
    }
    static func alarmPreReminderPending(_ min: Int, _ lang: AppLanguage) -> String {
        t(lang, "提前 \(min) 分钟提醒", "\(min)m pre-reminder", "\(min)分前に事前通知")
    }
    static func alarmStepProgress(_ step: Int, _ maxSteps: Int, _ lang: AppLanguage) -> String {
        t(lang, "第 \(step)/\(maxSteps) 次", "Step \(step)/\(maxSteps)", "\(step)/\(maxSteps) 回目")
    }

    static func quickAddLabelPlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "提醒内容（可选）", "Label (optional)", "内容（任意）")
    }
    static func quickAddTimePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "25m / 15:30", "25m / 15:30", "25m / 15:30")
    }
    static func quickAddSet(_ lang: AppLanguage) -> String {
        t(lang, "添加", "Set", "設定")
    }

    static func modesSection(_ lang: AppLanguage) -> String {
        t(lang, "自定义快捷闹钟", "Quick Alarms", "カスタムアラーム")
    }
    static func specDefaultDuration(_ lang: AppLanguage) -> String { t(lang, "默认定时", "Default", "既定時間") }
    static func specPreReminder(_ lang: AppLanguage) -> String { t(lang, "提前预告", "Pre-alert", "事前通知") }
    static func specFollowUp(_ lang: AppLanguage) -> String { t(lang, "再次提醒", "Follow-up", "再通知") }
    static func specSnoozeCap(_ lang: AppLanguage) -> String { t(lang, "延长上限", "Extend Cap", "延長上限") }
    static func specEveryMinutes(_ m: Int, _ lang: AppLanguage) -> String {
        t(lang, "每 \(m) 分钟", "Every \(m)m", "\(m)分ごと")
    }
    static func unlimited(_ lang: AppLanguage) -> String { t(lang, "不限", "Unlimited", "上限なし") }
    static func unlimitedToggle(_ lang: AppLanguage) -> String { t(lang, "不设上限", "Unlimited", "上限なし") }
    static func emptyAlarmCompactHint(_ lang: AppLanguage) -> String {
        t(lang, "暂无进行中的闹钟 · 点下方「开始」即可计时", "No active alarms · Click Start below to begin", "進行中のアラームなし · 下の「開始」で計測開始")
    }
    static func alarmDueAt(_ hhmm: String, _ lang: AppLanguage) -> String {
        t(lang, "预计 \(hhmm) 到点", "Due at \(hhmm)", "\(hhmm) に通知予定")
    }
    static func settingsQuietHours(_ lang: AppLanguage) -> String { t(lang, "免打扰时段", "Quiet Hours", "おやすみ時間") }
    static func settingsQuietHoursOff(_ lang: AppLanguage) -> String { t(lang, "已关闭", "Off", "オフ") }
    static func settingsPauseAuto(_ lang: AppLanguage) -> String {
        t(lang, "暂停自动提醒", "Pause Auto Reminders", "自動リマインダー停止")
    }
    static func settingsMuteOnAgQuit(_ lang: AppLanguage) -> String {
        t(lang, "Antigravity 退出时静音", "Mute When Antigravity Quits", "Antigravity 終了時は静音")
    }
    static func settingsAlarmHistory(_ lang: AppLanguage) -> String {
        t(lang, "闹钟触发记录", "Alarm History", "アラーム履歴")
    }
    static func historyItemsCount(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "\(n) 条", "\(n)", "\(n) 件")
    }
    static func editMode(_ lang: AppLanguage) -> String { t(lang, "编辑", "Edit", "編集") }
    static func newMode(_ lang: AppLanguage) -> String { t(lang, "新建快捷闹钟", "New Quick Alarm", "新規カスタムアラーム") }
    static func testRing(_ lang: AppLanguage) -> String { t(lang, "试响", "Test Ring", "テスト鳴動") }

    // Hover Explanation Hints (InfoHintView)
    static func hintQuickAlarms(_ lang: AppLanguage) -> String {
        t(lang, "保存常用定时参数，作为新建倒计时预设。", "Saved timing presets for quick countdowns.", "よく使うタイマー時間の設定です。")
    }
    static func hintPreReminder(_ lang: AppLanguage) -> String {
        t(
            lang,
            "到点前按设定时间提前提醒一次，支持 1 分钟到 30 天。",
            "Sends one early alert before the alarm, from 1 minute to 30 days ahead.",
            "鳴動前の指定時刻に1回だけ事前通知します（1分〜30日）。"
        )
    }
    static func hintFollowUp(_ lang: AppLanguage) -> String {
        t(
            lang,
            "到点未回应时每隔该时间再次提醒；设为 0 则只提醒一次。",
            "Repeats at this interval when unanswered; set to 0 to ring once.",
            "未応答のときこの間隔で再通知します。0 で1回のみ。"
        )
    }
    static func hintSnoozeCap(_ lang: AppLanguage) -> String {
        t(lang, "每次点击「延长」最多可延长的分钟数。", "Max minutes allowed per Extend click.", "「延長」1回で増やせる最大分数です。")
    }
    static func hintQuietHours(_ lang: AppLanguage) -> String {
        t(lang, "此时段内屏蔽自动问候和背景提醒，开启「忽略免打扰」的闹钟除外。", "Silences auto greetings and background alerts in this window; alarms overriding Quiet Hours still ring.", "この時間帯は自動あいさつと背景通知を止めます（無視設定のアラームは鳴動）。")
    }
    static func hintPauseAuto(_ lang: AppLanguage) -> String {
        t(
            lang,
            "开启后暂停定时闹钟和离席提醒，不影响手动开始的倒计时。",
            "Pauses scheduled alarms and away nudges without affecting manual countdowns.",
            "オンの間は定時アラームと離席通知を止め、手動タイマーは継続します。"
        )
    }
    static func hintMuteOnAgQuit(_ lang: AppLanguage) -> String {
        t(lang, "Antigravity 退出时静音并暂停返回工作类闹钟，重开后恢复。", "Mutes and pauses return-to-work alarms when Antigravity quits, resuming on relaunch.", "Antigravity 終了中は作業復帰アラームを静音・停止し、再起動で再開します。")
    }
    static func hintRandomCheck(_ lang: AppLanguage) -> String {
        t(
            lang,
            "点「我回来了」几分钟后，随机弹窗确认一次是否在工作。",
            "Pops up once a few minutes after \"I'm Back\" to confirm you're working.",
            "「戻った」の数分後に一度だけ作業状況を確認します。"
        )
    }
    static func hintSurpriseCheck(_ lang: AppLanguage) -> String {
        t(lang, "点「我回来了」约 15 分钟后，自动检查电脑是否仍在操作。", "Checks whether the computer is still active about 15 minutes after \"I'm Back\".", "「戻った」から約15分後にPCの操作が続くか自動確認します。")
    }
    static func hintQuietOverride(_ lang: AppLanguage) -> String {
        t(
            lang,
            "开启后，免打扰时段内到点也会正常响铃。",
            "Rings on time even during Quiet Hours.",
            "オンにするとおやすみ時間中でも定刻どおり鳴動します。"
        )
    }
    static func hintReplyMode(_ lang: AppLanguage) -> String {
        t(lang, "控制聊天回复是否自动朗读及触发条件。", "Controls whether chat replies are read aloud and when.", "チャット返信を自動で読み上げるかとその条件を設定します。")
    }
    static func hintExportConfig(_ lang: AppLanguage) -> String {
        t(lang, "导出闹钟与人设设置到桌面 JSON，自动移除全部密钥。", "Exports alarms and persona settings to JSON on the Desktop with all keys removed.", "アラームとペルソナ設定をキー除外のうえデスクトップに書き出します。")
    }
    static func hintAlarmType(_ lang: AppLanguage) -> String {
        t(
            lang,
            "「返回工作」在点「我回来了」后会继续抽查；「通用提醒」点「收到」即结束。",
            "\"Return to Work\" keeps checking in after \"I'm Back\"; \"General\" ends on \"Got it\".",
            "「作業に戻る」は「戻った」後も確認を継続、「一般リマインダー」は「了解」で終了します。"
        )
    }
    static func hintStage3Verify(_ lang: AppLanguage) -> String {
        t(
            lang,
            "停掉循环闹铃后隔该时间检查一次电脑操作，无操作会重新响铃；设为 0 则关闭复核。",
            "After stopping the looping alarm, checks activity after this delay; set to 0 to disable.",
            "ループ停止後に操作有無を確認し、無操作なら再鳴動します。0 でオフ。"
        )
    }
    static func hintAwayTrigger(_ lang: AppLanguage) -> String {
        t(
            lang,
            "离开 Antigravity 达到该时间后主动唤回；设为「关闭」则不触发。",
            "Nudges you back after staying outside Antigravity this long; set to Off to disable.",
            "Antigravity 外での作業がこの時間に達すると声をかけます。「オフ」で無効。"
        )
    }
    static func hintToneStyle(_ lang: AppLanguage) -> String {
        t(
            lang,
            "选择提醒气泡的说话语气风格。",
            "Choose the tone style for reminder bubbles.",
            "リマインダー吹き出しの口調スタイルを選びます。"
        )
    }
    static func hintAfterMax(_ lang: AppLanguage) -> String {
        t(
            lang,
            "连续多次未回应时，选择继续循环响铃或先暂停。",
            "When unanswered repeatedly, choose to keep looping or pause.",
            "連続で未応答のとき、鳴動を続けるか一時停止するかを選びます。"
        )
    }
    static func hintTemperature(_ lang: AppLanguage) -> String {
        t(
            lang,
            "数值越低回答越稳重，越高越活泼发散。",
            "Lower values stay focused; higher values are more varied.",
            "低いほど落ち着いた応答、高いほど多彩な応答になります。"
        )
    }
    static func hintHistoryTurns(_ lang: AppLanguage) -> String {
        t(
            lang,
            "对话时保留并发送给模型的最近聊天轮数。",
            "Number of recent chat turns kept as context for the model.",
            "モデルに送る直近の会話ターン数です。"
        )
    }
    static func offLabel(_ lang: AppLanguage) -> String {
        t(lang, "关闭", "Off", "オフ")
    }
    static func settingsSoundVolume(_ lang: AppLanguage) -> String {
        t(lang, "音量设置", "Volume", "音量設定")
    }
    static func soundVolumeSummary(enabled: Bool, voicePct: Int, sfxPct: Int, _ lang: AppLanguage) -> String {
        if !enabled || (voicePct == 0 && sfxPct == 0) {
            return t(lang, "已静音", "Muted", "ミュート")
        }
        return t(lang, "语音 \(voicePct)% · 音效 \(sfxPct)%", "Voice \(voicePct)% · SFX \(sfxPct)%", "音声 \(voicePct)% · 効果音 \(sfxPct)%")
    }
    static func soundSettingsTitle(_ lang: AppLanguage) -> String {
        t(lang, "音量与提示音", "Volume & Sound", "音量とサウンド")
    }
    static func soundMasterToggle(_ lang: AppLanguage) -> String {
        t(lang, "启用全部声音", "Enable Sound", "サウンドを有効にする")
    }
    static func fieldVoiceVolume(_ lang: AppLanguage) -> String {
        t(lang, "哈基米语音音量", "Hakimi Voice", "Hakimi 音声")
    }
    static func fieldSfxVolume(_ lang: AppLanguage) -> String {
        t(lang, "提示音效音量", "Sound Effects", "効果音")
    }
    static func fieldVoiceVolumeShort(_ lang: AppLanguage) -> String {
        t(lang, "语音", "Voice", "音声")
    }
    static func fieldSfxVolumeShort(_ lang: AppLanguage) -> String {
        t(lang, "音效", "SFX", "効果音")
    }
    static func soundPreviewButton(_ lang: AppLanguage) -> String {
        t(lang, "试听", "Test", "試聴")
    }
    static func soundZeroHint(_ lang: AppLanguage) -> String {
        t(
            lang,
            "将任意音量调到 0% 即可单独静音该类声音，文字气泡不受影响。",
            "Set either slider to 0% to mute that channel without hiding text bubbles.",
            "各音量を 0% にすると吹き出しを保ったまま個別にミュートできます。"
        )
    }

    static func modeSummary(_ mode: AlarmModePreset, _ lang: AppLanguage) -> String {
        let dur = minutesFull(mode.defaultDurationMin, lang)
        let pre = (mode.preReminderEnabled && mode.preReminderMinutes > 0)
            ? t(lang, "提前 \(mode.preReminderMinutes) 分钟", "\(mode.preReminderMinutes)m pre", "\(mode.preReminderMinutes)分前通知")
            : t(lang, "不预提醒", "no pre-alert", "事前通知なし")
        let follow = specEveryMinutes(mode.followUpIntervalMin, lang)
        let cap = mode.maxSnoozeMinutes == 0 ? unlimited(lang) : minutesFull(mode.maxSnoozeMinutes, lang)
        return "\(dur) · \(pre) · \(follow) · \(cap)"
    }

    static func quietHoursPrefix(_ hours: String, _ lang: AppLanguage) -> String {
        if hours.isEmpty {
            return t(lang, "免打扰已关", "Quiet Off", "おやすみオフ")
        }
        return t(lang, "免打扰 \(hours)", "Quiet \(hours)", "静音 \(hours)")
    }
    static func quietHoursTitle(_ lang: AppLanguage) -> String {
        t(lang, "免打扰时段", "Quiet Hours", "おやすみ時間")
    }
    static func quietHoursHint(_ lang: AppLanguage) -> String {
        t(lang, "格式 HH:mm-HH:mm，留空则关闭。", "Format HH:mm-HH:mm. Leave blank to disable.", "形式 HH:mm-HH:mm。空欄で無効。")
    }
    static func pauseBackground(_ lang: AppLanguage) -> String {
        t(lang, "暂缓定时", "Pause Auto", "自動一時停止")
    }
    static func muteOnAgQuit(_ lang: AppLanguage) -> String {
        t(lang, "Antigravity 退出时静音", "Mute When Antigravity Quits", "Antigravity 終了時は静音")
    }
    static func historyTitle(_ lang: AppLanguage) -> String {
        t(lang, "历史记录", "History", "履歴")
    }
    static func historyCount(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "记录 (\(n))", "History (\(n))", "履歴 (\(n))")
    }
    static func historyEmpty(_ lang: AppLanguage) -> String {
        t(lang, "暂无记录", "No recent records", "履歴はありません")
    }
    static func awayMinutes(_ m: Int, _ lang: AppLanguage) -> String {
        t(lang, "已离开 Antigravity \(m) 分钟", "Away from Antigravity \(m)m", "Antigravity 離席 \(m)分")
    }

    // Mode Editor Fields
    static func fieldName(_ lang: AppLanguage) -> String { t(lang, "名称", "Name", "名前") }
    static func fieldType(_ lang: AppLanguage) -> String { t(lang, "类型", "Type", "種別") }
    static func fieldDefaultDuration(_ lang: AppLanguage) -> String { t(lang, "默认时长（分钟）", "Default (min)", "既定時間（分）") }
    static func fieldDefaultLabel(_ lang: AppLanguage) -> String { t(lang, "默认文案", "Default Label", "既定ラベル") }
    static func fieldPreReminder(_ lang: AppLanguage) -> String { t(lang, "提前提醒", "Pre-reminder", "事前通知") }
    static func fieldFollowUp(_ lang: AppLanguage) -> String { t(lang, "再次提醒（分钟）", "Repeat (min)", "再通知（分）") }
    static func fieldMaxSnooze(_ lang: AppLanguage) -> String { t(lang, "延长上限（分钟）", "Snooze Cap (min)", "延長上限（分）") }
    static func fieldStage3Verify(_ lang: AppLanguage) -> String { t(lang, "复核间隔（分钟）", "Verify (min)", "再確認（分）") }
    static func fieldAwayTrigger(_ lang: AppLanguage) -> String { t(lang, "离席触发（分钟）", "Away Trigger (min)", "離席検知（分）") }
    static func fieldScheduledTimes(_ lang: AppLanguage) -> String { t(lang, "每日定时", "Scheduled Times", "定時時刻") }
    static func fieldScheduledPlaceholder(_ lang: AppLanguage) -> String { "14:30, 20:00" }
    static func fieldTone(_ lang: AppLanguage) -> String { t(lang, "语气风格", "Tone", "トーン") }
    static func fieldAfterMax(_ lang: AppLanguage) -> String { t(lang, "多次未回应时", "If Unanswered", "未応答が続く時") }
    static func toggleRandomCheck(_ lang: AppLanguage) -> String { t(lang, "随机抽查", "Random check-in", "ランダム確認") }
    static func toggleSurpriseCheck(_ lang: AppLanguage) -> String { t(lang, "15 分钟后复查", "15m follow-up check", "15分後の再確認") }
    static func toggleQuietOverride(_ lang: AppLanguage) -> String { t(lang, "忽略免打扰时段", "Override quiet hours", "おやすみ時間を無視") }

    // MARK: - Tab 2: API & Voice

    static func llmSection(_ lang: AppLanguage) -> String { t(lang, "模型接口", "Model API", "モデル API") }
    static func voiceSection(_ lang: AppLanguage) -> String { t(lang, "语音引擎", "Voice Engine", "音声エンジン") }
    static func fieldProvider(_ lang: AppLanguage) -> String { t(lang, "服务商", "Provider", "プロバイダ") }
    static func providerQwen(_ lang: AppLanguage) -> String { "Qwen" }
    static func providerKimi(_ lang: AppLanguage) -> String { t(lang, "Kimi (月之暗面)", "Kimi (Moonshot)", "Kimi (Moonshot)") }
    static func providerMiniMax(_ lang: AppLanguage) -> String { "MiniMax" }
    static func providerZhipu(_ lang: AppLanguage) -> String { t(lang, "智谱 GLM", "Zhipu GLM", "Zhipu GLM") }
    static func providerOpenAICompat(_ lang: AppLanguage) -> String { t(lang, "OpenAI（兼容中转）", "OpenAI (Compatible)", "OpenAI（互換含む）") }
    static func providerOpenAI(_ lang: AppLanguage) -> String { "OpenAI" }
    static func providerSystem(_ lang: AppLanguage) -> String { t(lang, "系统语音", "System", "システム") }
    static func providerEdge(_ lang: AppLanguage) -> String { "Edge" }

    static func fieldAPIKey(_ lang: AppLanguage) -> String { "API Key" }
    static func fieldBaseURL(_ lang: AppLanguage) -> String { "Base URL" }
    static func fieldModel(_ lang: AppLanguage) -> String { t(lang, "模型", "Model", "モデル") }
    static func fieldVoiceID(_ lang: AppLanguage) -> String { t(lang, "音色 ID", "Voice ID", "音声 ID") }
    static func fieldVoice(_ lang: AppLanguage) -> String { t(lang, "音色", "Voice", "ボイス") }
    static func fieldSpeed(_ lang: AppLanguage) -> String { t(lang, "语速", "Speed", "話速") }
    static func fieldPitch(_ lang: AppLanguage) -> String { t(lang, "音调", "Pitch", "ピッチ") }
    static func fieldTemperature(_ lang: AppLanguage) -> String { t(lang, "温度", "Temperature", "温度") }
    static func fieldHistoryTurns(_ lang: AppLanguage) -> String { t(lang, "记忆轮数", "History", "履歴ターン") }
    static func advancedOptions(_ lang: AppLanguage) -> String { t(lang, "高级选项", "Advanced", "詳細設定") }

    static func keyNotSet(_ lang: AppLanguage) -> String { t(lang, "未配置", "Not set", "未設定") }
    static func keyReplacePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "输入新密钥以替换", "Enter new key to replace", "新しいキーを入力して置換")
    }
    static func keyPastePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "粘贴 API Key", "Paste API key", "API キーを貼り付け")
    }
    static func keyConfigured(_ masked: String, _ lang: AppLanguage) -> String {
        t(lang, "已保存 \(masked)", "Saved \(masked)", "保存済 \(masked)")
    }
    static func keyVisibleNow(_ lang: AppLanguage) -> String {
        t(lang, "临时显示中", "Visible", "一時表示中")
    }
    static func keyRevealHelp(_ lang: AppLanguage) -> String {
        t(lang, "临时显示（切页或关闭自动隐藏）", "Reveal temporarily (auto-hides on switch or close)", "一時表示（切替・閉じる操作で自動非表示）")
    }

    static func testConnection(_ lang: AppLanguage) -> String { t(lang, "测试连接", "Test", "接続テスト") }
    static func testing(_ lang: AppLanguage) -> String { t(lang, "测试中…", "Testing…", "テスト中…") }
    static func replyMode(_ lang: AppLanguage) -> String { t(lang, "播报时机", "Reply Mode", "再生タイミング") }
    static func replyModeMic(_ lang: AppLanguage) -> String { t(lang, "仅语音提问", "Voice Input", "音声入力時") }
    static func replyModeAlways(_ lang: AppLanguage) -> String { t(lang, "总是播报", "Always", "常に") }
    static func replyModeOff(_ lang: AppLanguage) -> String { t(lang, "关闭", "Off", "オフ") }
    static func previewSampleDefault(_ lang: AppLanguage) -> String {
        t(lang, "你好，今天过得怎么样？", "Hi there, how is your day going?", "こんにちは、今日の調子はどうですか？")
    }
    static func previewVoice(_ lang: AppLanguage) -> String { t(lang, "试听", "Preview", "試聴") }
    static func noKeyNeeded(_ lang: AppLanguage) -> String { t(lang, "免密钥 · 本地运行", "No API key required", "キー不要・ローカル動作") }
    static func securityFootnote(_ lang: AppLanguage) -> String {
        t(lang, "密钥仅保存在本机 secrets.local.json，仅当前用户可读。", "Keys stay in local secrets.local.json, readable only by your user account.", "キーはローカルの secrets.local.json に保存され、現在のユーザーのみ読取可能です。")
    }

    // MARK: - Tab 3: Persona & Voice Lines

    static func personaSection(_ lang: AppLanguage) -> String { t(lang, "角色人设", "Persona", "ペルソナ") }
    static func addCustomPersona(_ lang: AppLanguage) -> String { t(lang, "新建人设", "New Persona", "ペルソナ追加") }
    static func newPersonaSheetTitle(_ lang: AppLanguage) -> String { t(lang, "新建自定义人设", "New Custom Persona", "カスタムペルソナ作成") }
    static func editPersonaSheetTitle(_ lang: AppLanguage) -> String { t(lang, "编辑人设名称", "Edit Persona", "ペルソナ編集") }
    static func personaNameField(_ lang: AppLanguage) -> String { t(lang, "角色名称", "Name", "名前") }
    static func personaNamePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "例如：温柔学姐、元气同桌、冷静导师", "e.g. Gentle Senior, Study Buddy, Calm Mentor", "例：優しい先輩、勉強仲間、落ち着いたメンター")
    }
    static func personaSummaryField(_ lang: AppLanguage) -> String { t(lang, "简短描述（可选）", "Tagline (Optional)", "ひとこと説明（任意）") }
    static func personaSummaryPlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "例如：轻声鼓励、简洁直爽", "e.g. Warm and encouraging", "例：穏やかで励ましてくれる")
    }
    static func personaPromptField(_ lang: AppLanguage) -> String { t(lang, "人设提示词（System Prompt）", "System Prompt", "システムプロンプト") }
    static func personaPromptPlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "直接用自然语言描述角色身份、性格和说话口吻即可，无需手写情绪标签。", "Describe the character's identity, personality, and speaking style in plain language.", "キャラクターの性格や口調を自然な文章で入力してください。")
    }
    static func personaStartBlank(_ lang: AppLanguage) -> String { t(lang, "空白编写", "Start Blank", "白紙から作成") }
    static func personaCopyCurrent(_ lang: AppLanguage) -> String { t(lang, "复制当前人设", "Copy Current", "現在をコピー") }
    static func personaCreateAndUse(_ lang: AppLanguage) -> String { t(lang, "创建并启用", "Create & Use", "作成して適用") }
    static func personaCustomBadge(_ lang: AppLanguage) -> String { t(lang, "自定义人设", "Custom Persona", "カスタム") }
    static func personaDeleteHelp(_ lang: AppLanguage) -> String { t(lang, "删除自定义人设", "Delete custom persona", "カスタムペルソナを削除") }
    static func personaBuiltInNoDeleteHelp(_ lang: AppLanguage) -> String { t(lang, "默认人设不可删除", "Default persona cannot be deleted", "既定ペルソナは削除できません") }
    static func confirmDeletePersonaTitle(_ name: String, _ lang: AppLanguage) -> String {
        t(lang, "确认删除「\(name)」？", "Delete \"\(name)\"?", "「\(name)」を削除しますか？")
    }
    static func confirmDeletePersonaMessage(_ lang: AppLanguage) -> String {
        t(
            lang,
            "将同时删除该人设的提示词与专属台词语音，此操作无法撤销。",
            "This permanently removes this persona's prompt and custom voice lines.",
            "このペルソナのプロンプトと専用セリフ音声も完全に削除されます。"
        )
    }
    static func emptyCustomVoiceLines(_ lang: AppLanguage) -> String {
        t(
            lang,
            "该人设暂无专属台词。点击右上角「+ 新增台词」从零创建，并在「接口与模型」配置音色后试听合成。",
            "No voice lines for this persona yet. Click \"+ Add Line\" above and configure/preview a voice in API & Voice.",
            "このペルソナの専用セリフはまだありません。右上の「+ セリフを追加」から作成し、「APIと音声」で声色を設定・試聴してください。"
        )
    }
    static func personaRenameHelp(_ lang: AppLanguage) -> String { t(lang, "修改名称与描述", "Rename persona", "名前と説明を編集") }
    static func voiceLinesSection(_ lang: AppLanguage) -> String { t(lang, "台词与语音", "Voice Lines", "セリフと音声") }
    static func appearanceSection(_ lang: AppLanguage) -> String { t(lang, "桌宠外观", "Pet Appearance", "ペット外観") }

    static func categoryAll(_ lang: AppLanguage) -> String { t(lang, "全部", "All", "すべて") }
    static func dirtyCount(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "\(n) 条待合成", "\(n) unsynthesized", "\(n) 件未再合成")
    }
    static func rerecordDirty(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "重新合成已改的 \(n) 条", "Re-synthesize \(n) Modified", "変更した \(n) 件を再合成")
    }
    static func missingAudio(_ lang: AppLanguage) -> String { t(lang, "缺音频", "No audio", "音声なし") }
    static func playHelp(_ lang: AppLanguage) -> String { t(lang, "试听", "Play", "再生") }
    static func rerecordHelp(_ lang: AppLanguage) -> String { t(lang, "重新合成此条", "Re-synthesize", "再合成") }

    static func fieldScale(_ lang: AppLanguage) -> String { t(lang, "缩放", "Scale", "サイズ") }
    static func expandAllLines(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "展开全部 (\(n) 条)", "Show all (\(n))", "すべて表示（\(n) 件）")
    }
    static func collapseLines(_ lang: AppLanguage) -> String {
        t(lang, "收起（仅显示前 3 条）", "Collapse (first 3)", "折りたたむ（先頭 3 件）")
    }
    static func addCustomLine(_ lang: AppLanguage) -> String {
        t(lang, "新增台词", "Add Line", "セリフを追加")
    }
    static func customBadge(_ lang: AppLanguage) -> String {
        t(lang, "自定义", "Custom", "カスタム")
    }
    static func generateAndPlayHelp(_ lang: AppLanguage) -> String {
        t(lang, "生成并试听", "Generate & Play", "生成して再生")
    }
    // MARK: - v8.3 Scheduled Multi-Switch Alarms & Tab 3 Additions

    static func activeAlarmCountBadge(_ n: Int, _ lang: AppLanguage) -> String {
        t(lang, "进行中 · 共 \(n) 个", "Active · \(n)", "進行中 · \(n) 件")
    }
    static func nextScheduledSummary(weekdayTime: String, label: String, _ lang: AppLanguage) -> String {
        t(lang, "下一个定时：\(weekdayTime) · \(label)", "Next: \(weekdayTime) · \(label)", "次の定時：\(weekdayTime) · \(label)")
    }
    static func scheduledAlarmsSection(_ lang: AppLanguage) -> String {
        t(lang, "定时闹钟", "Scheduled Alarms", "定時アラーム")
    }
    static func hintScheduledAlarms(_ lang: AppLanguage) -> String {
        t(
            lang,
            "按星期或指定日期自动触发的闹钟，可同时开启多个。",
            "Alarms triggered by weekday or specific date; multiple can run together.",
            "曜日または日付指定で鳴るアラーム。複数を同時に有効にできます。"
        )
    }
    static func newScheduledAlarm(_ lang: AppLanguage) -> String {
        t(lang, "新建闹钟", "New Alarm", "新規アラーム")
    }
    static func editScheduledAlarm(_ lang: AppLanguage) -> String {
        t(lang, "编辑定时闹钟", "Edit Alarm", "アラーム編集")
    }
    static func emptyScheduledAlarms(_ lang: AppLanguage) -> String {
        t(
            lang,
            "暂无定时闹钟，点「新建闹钟」添加。",
            "No scheduled alarms yet. Click New Alarm to add one.",
            "定時アラームはありません。「新規アラーム」から追加できます。"
        )
    }
    static func fieldTime(_ lang: AppLanguage) -> String {
        t(lang, "响铃时间", "Time", "時刻")
    }
    static func fieldRepeatDays(_ lang: AppLanguage) -> String {
        t(lang, "重复星期", "Repeat", "繰り返し")
    }
    static func weekdayShort(_ wd: Int, _ lang: AppLanguage) -> String {
        switch wd {
        case 2: return t(lang, "一", "Mon", "月")
        case 3: return t(lang, "二", "Tue", "火")
        case 4: return t(lang, "三", "Wed", "水")
        case 5: return t(lang, "四", "Thu", "木")
        case 6: return t(lang, "五", "Fri", "金")
        case 7: return t(lang, "六", "Sat", "土")
        case 1: return t(lang, "日", "Sun", "日")
        default: return ""
        }
    }
    static func weekdayLabel(_ wd: Int, _ lang: AppLanguage) -> String {
        switch wd {
        case 2: return t(lang, "周一", "Mon", "月")
        case 3: return t(lang, "周二", "Tue", "火")
        case 4: return t(lang, "周三", "Wed", "水")
        case 5: return t(lang, "周四", "Thu", "木")
        case 6: return t(lang, "周五", "Fri", "金")
        case 7: return t(lang, "周六", "Sat", "土")
        case 1: return t(lang, "周日", "Sun", "日")
        default: return ""
        }
    }
    static func repeatEveryday(_ lang: AppLanguage) -> String {
        t(lang, "每天", "Every day", "毎日")
    }
    static func repeatWeekdays(_ lang: AppLanguage) -> String {
        t(lang, "工作日", "Weekdays", "平日")
    }
    static func repeatWeekends(_ lang: AppLanguage) -> String {
        t(lang, "周末", "Weekends", "週末")
    }
    static func weekdaySummary(_ weekdays: [Int], _ lang: AppLanguage) -> String {
        let normalized = Set(weekdays.filter { (1...7).contains($0) })
        if normalized.isEmpty || normalized.count == 7 {
            return repeatEveryday(lang)
        }
        if normalized == Set([2, 3, 4, 5, 6]) {
            return repeatWeekdays(lang)
        }
        if normalized == Set([1, 7]) {
            return repeatWeekends(lang)
        }
        let order = [2, 3, 4, 5, 6, 7, 1]
        let names = order.filter { normalized.contains($0) }.map { weekdayLabel($0, lang) }
        switch lang {
        case .zh: return names.joined(separator: "、")
        case .en: return names.joined(separator: ", ")
        case .ja: return names.joined(separator: "・")
        }
    }
    // MARK: - v1.1 Calendar Specific-Date Alarms & Pre-Reminder

    static func scheduleModeWeekly(_ lang: AppLanguage) -> String {
        t(lang, "按星期重复", "Weekly", "曜日ごと")
    }
    static func scheduleModeCalendar(_ lang: AppLanguage) -> String {
        t(lang, "指定日期", "Specific Date", "日付指定")
    }
    static func fieldDate(_ lang: AppLanguage) -> String {
        t(lang, "日期", "Date", "日付")
    }
    static func unitMinutes(_ lang: AppLanguage) -> String {
        t(lang, "分钟", "minutes", "分")
    }
    static func unitHours(_ lang: AppLanguage) -> String {
        t(lang, "小时", "hours", "時間")
    }
    static func unitDays(_ lang: AppLanguage) -> String {
        t(lang, "天", "days", "日")
    }
    static func preReminderBeforeSuffix(_ lang: AppLanguage) -> String {
        t(lang, "前", "before", "前")
    }
    static func preReminderPreviewAt(_ formatted: String, _ lang: AppLanguage) -> String {
        t(lang, "将于 \(formatted) 轻声预告", "Gentle alert at \(formatted)", "\(formatted) に事前通知")
    }
    static func preReminderInPastWarn(_ lang: AppLanguage) -> String {
        t(
            lang,
            "提前时间已过，将跳过预告并按时响铃。",
            "Alert time has passed; the alarm will still ring on time.",
            "事前通知時刻を過ぎています。本アラームは定刻に鳴ります。"
        )
    }
    static func errInvalidClockTime(_ lang: AppLanguage) -> String {
        t(lang, "请输入有效时间：小时 0–23，分钟 0–59", "Invalid time: enter hour 0–23 and minute 0–59", "時刻が不正です：時 0–23、分 0–59 を入力してください")
    }
    static func errIntRange(_ minVal: Int, _ maxVal: Int, _ lang: AppLanguage) -> String {
        t(lang, "请输入 \(minVal)–\(maxVal) 之间的整数", "Enter an integer between \(minVal) and \(maxVal)", "\(minVal)〜\(maxVal) の整数を入力してください")
    }
    static func errInvalidQuietHours(_ lang: AppLanguage) -> String {
        t(lang, "格式错误，请输入如 23:30-09:00（留空关闭）", "Invalid format; use HH:MM-HH:MM (e.g. 23:30-09:00) or leave empty", "形式が不正です。23:30-09:00 のように入力（空欄でオフ）")
    }
    static func errFixInvalidFields(_ lang: AppLanguage) -> String {
        t(lang, "请先修正标红的时间输入", "Please fix the highlighted time fields", "赤枠の数値入力を修正してください")
    }
    static func zeroMeansOffHint(_ lang: AppLanguage) -> String {
        t(lang, "0 = 关闭", "0 = Off", "0 = オフ")
    }
    static func preReminderDurationHuman(_ minutes: Int, _ lang: AppLanguage) -> String {
        let m = max(0, minutes)
        if m == 0 { return off(lang) }
        let days = m / 1440
        let remAfterDays = m % 1440
        let hours = remAfterDays / 60
        let mins = remAfterDays % 60
        var parts: [String] = []
        if days > 0 {
            parts.append(t(lang, "\(days) 天", days == 1 ? "1 day" : "\(days) days", "\(days)日"))
        }
        if hours > 0 {
            parts.append(t(lang, "\(hours) 小时", hours == 1 ? "1 hr" : "\(hours) hrs", "\(hours)時間"))
        }
        if mins > 0 {
            parts.append(t(lang, "\(mins) 分钟", "\(mins)m", "\(mins)分"))
        }
        return parts.joined(separator: " ")
    }
    static func preReminderBubble(label: String, leadText: String, _ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "提醒一下哦～距离「\(label)」还有 \(leadText)，别忘了后面的行程，差不多可以提前准备一下啦✨"
        case .en: return "Heads-up — \"\(label)\" is in \(leadText). Don't forget your upcoming plan!"
        case .ja: return "ちょっとお知らせ〜「\(label)」まであと \(leadText) です。予定を忘れずに準備してくださいね✨"
        }
    }
    static func specificDateBadge(_ ymd: String, _ lang: AppLanguage) -> String {
        let parts = ymd.split(separator: "-")
        guard parts.count == 3, let mo = Int(parts[1]), let d = Int(parts[2]) else { return ymd }
        switch lang {
        case .zh: return "\(mo)月\(d)日"
        case .ja: return "\(mo)月\(d)日"
        case .en:
            let months = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
            let mName = (1...12).contains(mo) ? months[mo] : "\(mo)"
            return "\(mName) \(d)"
        }
    }
    static func scheduledRuleMeta(_ rule: ScheduledAlarmRule, _ lang: AppLanguage) -> String {
        var parts: [String] = []
        if rule.preReminderEnabled && rule.preReminderMinutes > 0 {
            parts.append(t(
                lang,
                "提前 \(preReminderDurationHuman(rule.preReminderMinutes, lang))",
                "\(preReminderDurationHuman(rule.preReminderMinutes, lang)) pre",
                "\(preReminderDurationHuman(rule.preReminderMinutes, lang))前"
            ))
        }
        if rule.followUpIntervalMin > 0 {
            parts.append(t(
                lang,
                "再提醒 \(rule.followUpIntervalMin) 分钟",
                "Repeat \(rule.followUpIntervalMin)m",
                "再通知 \(rule.followUpIntervalMin)分"
            ))
        } else {
            parts.append(t(lang, "提醒一次", "Ring once", "1回のみ"))
        }
        if rule.maxSnoozeMinutes == 0 {
            parts.append(t(lang, "延长不限", "Unlimited snooze", "延長無制限"))
        }
        if rule.enableRandomCheckIn || rule.enableSurpriseCheck {
            parts.append(t(lang, "抽查", "Check-in", "確認あり"))
        }
        return parts.joined(separator: " · ")
    }
    static func settingsDefaultTimerRule(_ lang: AppLanguage) -> String {
        t(lang, "倒计时默认规则", "Countdown Defaults", "タイマー既定ルール")
    }
    static func quickTimersSection(_ lang: AppLanguage) -> String {
        t(lang, "快捷倒计时", "Quick Timers", "クイックタイマー")
    }
    static func hintQuickTimers(_ lang: AppLanguage) -> String {
        t(
            lang,
            "保存常用倒计时预设；点行可编辑，点「开始」立刻计时。",
            "Reusable countdown presets. Click a row to edit, or Start to run immediately.",
            "よく使うタイマー設定。行で編集、「開始」で今すぐ計測します。"
        )
    }
    static func newQuickTimer(_ lang: AppLanguage) -> String {
        t(lang, "新建倒计时", "New Timer", "新規タイマー")
    }
    static func editQuickTimer(_ lang: AppLanguage) -> String {
        t(lang, "编辑倒计时预设", "Edit Timer Preset", "タイマー設定を編集")
    }
    static func startTimerButton(_ lang: AppLanguage) -> String {
        t(lang, "开始", "Start", "開始")
    }
    static func emptyQuickTimers(_ lang: AppLanguage) -> String {
        t(lang, "暂无快捷倒计时，点「新建倒计时」添加。", "No quick timers yet. Click New Timer to add one.", "クイックタイマーはありません。「新規タイマー」から追加できます。")
    }
    static func quickTimerStartedBubble(label: String, minutes: Int, dueHHMM: String, _ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "已开启「\(label)」\(minutes) 分钟倒计时，预计 \(dueHHMM) 提醒"
        case .en: return "Started \"\(label)\" (\(minutes)m), due at \(dueHHMM)"
        case .ja: return "「\(label)」を \(minutes) 分で開始しました（\(dueHHMM) に通知）"
        }
    }
    static func quickTimerRuleMeta(_ mode: AlarmModePreset, _ lang: AppLanguage) -> String {
        var parts: [String] = []
        if mode.preReminderEnabled && mode.preReminderMinutes > 0 {
            parts.append(t(
                lang,
                "提前 \(preReminderDurationHuman(mode.preReminderMinutes, lang))",
                "\(preReminderDurationHuman(mode.preReminderMinutes, lang)) pre",
                "\(preReminderDurationHuman(mode.preReminderMinutes, lang))前"
            ))
        }
        if mode.followUpIntervalMin > 0 {
            parts.append(t(
                lang,
                "再提醒 \(mode.followUpIntervalMin) 分钟",
                "Repeat \(mode.followUpIntervalMin)m",
                "再通知 \(mode.followUpIntervalMin)分"
            ))
        } else {
            parts.append(t(lang, "提醒一次", "Ring once", "1回のみ"))
        }
        if mode.maxSnoozeMinutes == 0 {
            parts.append(t(lang, "延长不限", "Unlimited snooze", "延長無制限"))
        } else {
            parts.append(t(lang, "延长上限 \(mode.maxSnoozeMinutes) 分钟", "Cap \(mode.maxSnoozeMinutes)m", "延長上限 \(mode.maxSnoozeMinutes)分"))
        }
        if mode.enableRandomCheckIn || mode.enableSurpriseCheck {
            parts.append(t(lang, "抽查", "Check-in", "確認あり"))
        }
        return parts.joined(separator: " · ")
    }
    static func hintDefaultTimerRule(_ lang: AppLanguage) -> String {
        t(
            lang,
            "新倒计时默认套用的提前提醒、再次提醒和延长上限。",
            "Default pre-alert, repeat, and extend cap applied to new countdowns.",
            "新規タイマーに適用される事前通知・再通知・延長上限の既定値です。"
        )
    }
    static func restoreDefaultLines(_ lang: AppLanguage) -> String {
        t(lang, "恢复默认", "Restore Defaults", "既定に戻す")
    }
    static func forceRerecordMenu(_ lang: AppLanguage) -> String {
        t(lang, "强制重新合成此条", "Force Re-synthesize", "このセリフを再生成")
    }

    static func addLineEventLabel(_ lang: AppLanguage) -> String {
        t(lang, "触发场景", "Trigger", "発生シーン")
    }
    static func addLineTextLabel(_ lang: AppLanguage) -> String {
        t(lang, "台词内容", "Line Text", "セリフ内容")
    }
    static func addLinePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "输入想让哈基米说的话", "Write a new voice line for Hakimi", "Hakimi に話してほしいセリフを入力")
    }
    static func eventDisplayName(_ key: String, _ lang: AppLanguage) -> String {
        switch key {
        case "greeting_sunny": return t(lang, "晴夜问候", "Sunny Greeting", "晴れ夜のあいさつ")
        case "greeting_rainy": return t(lang, "雨夜问候", "Rainy Greeting", "雨夜のあいさつ")
        case "click_happy": return t(lang, "摸头互动", "Head Pat", "なでなで反応")
        case "hiss_429": return t(lang, "429 哈气", "429 Hiss", "429 シャー")
        case "wake_sleep": return t(lang, "叫醒反应", "Wake Up", "起こされた反応")
        case "snack_sip": return t(lang, "热可可时间", "Snack Break", "おやつタイム")
        case "music_vibe": return t(lang, "听歌互动", "Music Vibe", "音楽モード")
        case "alarm_pre_reminder": return t(lang, "提前预告", "Pre-reminder", "事前通知")
        case "alarm_t0": return t(lang, "到点主提醒", "Alarm Ring", "アラーム開始")
        case "alarm_followup_2": return t(lang, "第 2 次提醒", "Follow-up 2", "2回目の呼びかけ")
        case "alarm_followup_2_snooze": return t(lang, "延长到期提醒", "Snooze Expired", "延長終了の呼びかけ")
        case "alarm_followup_3": return t(lang, "最终提醒", "Final Alert", "最終呼びかけ")
        case "alarm_checkin": return t(lang, "随机抽查", "Check-in", "ランダム確認")
        case "alarm_surprise_caught": return t(lang, "15 分钟后复查", "15m Follow-up", "15分後の再確認")
        case "alarm_snooze_refuse": return t(lang, "超限延长拒绝", "Snooze Refusal", "延長上限オーバー")
        case "alarm_return_provisional": return t(lang, "回来确认（待抽查）", "Returned (Check-in Armed)", "復帰確認（確認待ち）")
        case "alarm_return_verify": return t(lang, "停铃确认（复核中）", "Alarm Stopped (Verifying)", "鳴動停止（再確認）")
        case "alarm_ack_general": return t(lang, "通用提醒完成", "Reminder Done", "リマインダー完了")
        case "alarm_checkin_ok": return t(lang, "抽查回应（工作中）", "Check-in Confirmed", "確認OK（作業中）")
        case "alarm_checkin_caught": return t(lang, "抽查回应（未在工作）", "Check-in Caught", "確認バレた")
        case "alarm_verify_passed": return t(lang, "复核通过收工", "Verification Passed", "確認クリア")
        case "alarm_snooze_ok": return t(lang, "同意延长提醒", "Extend Approved", "延長OK")
        case "nudge_distract": return t(lang, "离席唤回", "Away Nudge", "離席お声かけ")
        case "nudge_weekend": return t(lang, "周末问候", "Weekend Check-in", "週末のお声かけ")
        default: return key
        }
    }
    static func exportSanitizedButton(_ lang: AppLanguage) -> String {
        t(lang, "脱敏导出配置", "Export Sanitized Config", "安全な設定を書き出し")
    }
    static func fieldVolume(_ lang: AppLanguage) -> String { t(lang, "音量", "Volume", "音量") }
    static func openAssets(_ lang: AppLanguage) -> String { t(lang, "打开文件夹", "Open Folder", "フォルダを開く") }
    static func exportConfig(_ lang: AppLanguage) -> String { t(lang, "导出配置", "Export Config", "設定を書き出し") }

    // MARK: - Snooze Popover

    static func snoozeTitle(_ lang: AppLanguage) -> String { t(lang, "延长提醒", "Extend Alarm", "アラーム延長") }
    static func snoozeCap(_ cap: Int, _ lang: AppLanguage) -> String {
        if cap == 0 { return unlimited(lang) }
        return t(lang, "上限 \(cap) 分", "Max \(cap)m", "上限 \(cap)分")
    }
    static func snoozePlaceholder(_ lang: AppLanguage) -> String {
        t(lang, "如 10、10m、2h", "e.g. 10, 10m, 2h", "例: 10, 10分, 2h")
    }
    static func snoozeSubmit(_ lang: AppLanguage) -> String { t(lang, "延长", "Extend", "延長") }
    static func snoozeInvalid(_ lang: AppLanguage) -> String { t(lang, "格式无效", "Invalid", "無効") }
    static func snoozeRefuseTitle(_ cap: Int, _ lang: AppLanguage) -> String {
        t(lang, "最多只能延长 \(cap) 分钟", "Maximum extend is \(cap) min", "延長は最大 \(cap) 分までです")
    }
    static func snoozeRefuseDetail(_ requested: Int, _ cap: Int, _ lang: AppLanguage) -> String {
        t(lang, "已请求 \(requested) 分钟，超过当前模式上限。", "Requested \(requested) min, which exceeds the current limit.", "\(requested) 分のリクエストは上限を超えています。")
    }
    static func snoozeUseCap(_ cap: Int, _ lang: AppLanguage) -> String {
        t(lang, "延长 \(cap) 分钟", "Use \(cap)m", "\(cap) 分にする")
    }
    static func snoozeReturnNow(_ lang: AppLanguage) -> String {
        t(lang, "现在回来", "Return Now", "今すぐ戻る")
    }

    // MARK: - Menu Bar Labels (Zero Emojis — Exact #106 Contract for main.swift)

    static func statusTooltip(_ lang: AppLanguage) -> String {
        t(lang, "Hakimi · 点击打开控制台", "Hakimi · Click to open console", "Hakimi · クリックしてコンソールを開く")
    }
    static func menuStopRinging(_ lang: AppLanguage) -> String {
        t(lang, "停止响铃", "Stop Ringing", "鳴動を停止")
    }
    static func menuOpenConsole(_ lang: AppLanguage) -> String {
        t(lang, "打开控制台", "Open Console", "コンソールを開く")
    }
    static func menuOpenAlarms(_ lang: AppLanguage) -> String {
        t(lang, "闹钟…", "Alarms…", "アラーム…")
    }
    static func menuSwitchMode(_ modeName: String, _ lang: AppLanguage) -> String {
        t(lang, "当前模式：\(modeName)", "Mode: \(modeName)", "モード：\(modeName)")
    }
    static func menuModeItem(_ modeName: String, defaultMin: Int, _ lang: AppLanguage) -> String {
        t(lang, "\(modeName)（\(defaultMin) 分钟）", "\(modeName) (\(defaultMin)m)", "\(modeName)（\(defaultMin)分）")
    }
    static func menuQuickTimersRoot(_ lang: AppLanguage) -> String {
        t(lang, "快速倒计时", "Start Quick Timer", "クイックタイマー")
    }
    static func menuManageAlarms(_ lang: AppLanguage) -> String {
        t(lang, "管理倒计时与闹钟…", "Manage Timers & Alarms…", "タイマーとアラームを管理…")
    }
    static func menuChatBarRoot(_ lang: AppLanguage) -> String {
        t(lang, "聊天框", "Chat Bar", "チャット欄")
    }
    static func menuChatBarToggleNow(isVisible: Bool, _ lang: AppLanguage) -> String {
        if isVisible {
            return t(lang, "收起当前聊天框", "Hide Chat Bar Now", "今すぐチャット欄を隠す")
        }
        return t(lang, "打开聊天框", "Open Chat Bar", "チャット欄を開く")
    }
    static func menuVoiceChat(_ lang: AppLanguage) -> String {
        t(lang, "语音对话", "Voice Chat", "音声チャット")
    }
    static func menuTextChat(_ lang: AppLanguage) -> String {
        t(lang, "文字对话", "Quick Chat", "クイックチャット")
    }
    static func menuChatBarAlwaysShow(_ lang: AppLanguage) -> String {
        t(lang, "始终显示聊天框", "Always Show Chat Bar", "チャット欄を常に表示")
    }
    static func menuOpenAPI(_ lang: AppLanguage) -> String {
        t(lang, "接口与模型…", "API & Voice…", "APIと音声…")
    }
    static func menuOpenPersona(_ lang: AppLanguage) -> String {
        t(lang, "人设与台词…", "Persona & Lines…", "ペルソナとセリフ…")
    }
    static func menuSoundEnabled(_ lang: AppLanguage) -> String {
        t(lang, "启用声音", "Sound Enabled", "サウンドを有効にする")
    }
    static func menuPosesRoot(_ lang: AppLanguage) -> String {
        t(lang, "切换动作", "Poses", "ポーズ")
    }
    static func menuPose(_ key: String, _ lang: AppLanguage) -> String {
        switch key {
        case "rest": return t(lang, "待机呼吸", "Rest", "待機")
        case "lounge": return t(lang, "侧躺倾听", "Lounge", "横になり聴く")
        case "watchTv": return t(lang, "看电视", "Watch TV", "テレビを見る")
        case "wave": return t(lang, "挥手打招呼", "Wave", "手を振る")
        case "stretch": return t(lang, "伸懒腰", "Stretch", "背伸び")
        case "sleep": return t(lang, "团球小憩", "Sleep", "丸まって眠る")
        case "beg": return t(lang, "求关注", "Seek Attention", "かまって")
        case "snack": return t(lang, "喝热可可", "Hot Cocoa", "ココア休憩")
        case "music": return t(lang, "听音乐", "Music", "音楽")
        case "peek": return t(lang, "探头观察", "Peek", "のぞき込む")
        case "hiss": return t(lang, "429 哈气", "429 Hiss", "429 シャー")
        default: return key
        }
    }
    static func menuSnapToComposer(_ lang: AppLanguage) -> String {
        t(lang, "吸附到输入框", "Snap to Composer", "入力欄に吸着")
    }
    static func menuFollowAntigravity(_ lang: AppLanguage) -> String {
        t(lang, "跟随 Antigravity", "Follow Antigravity", "Antigravity に追従")
    }
    static func menuToggleHidden(isHidden: Bool, _ lang: AppLanguage) -> String {
        if isHidden {
            return t(lang, "显示 Hakimi", "Show Hakimi", "Hakimi を表示")
        }
        return t(lang, "隐藏 Hakimi", "Hide Hakimi", "Hakimi を隠す")
    }
    static func menuQuickChat(_ lang: AppLanguage) -> String { menuTextChat(lang) }
    static func menuVoiceInput(_ lang: AppLanguage) -> String { menuVoiceChat(lang) }
    static func menuQuickAlarm(_ min: Int, _ lang: AppLanguage) -> String {
        t(lang, "快速闹钟（\(min) 分钟）", "Quick Alarm (\(min)m)", "クイックアラーム（\(min)分）")
    }
    static func menuMute(_ lang: AppLanguage) -> String { t(lang, "静音", "Mute", "ミュート") }
    static func menuRecenter(_ lang: AppLanguage) -> String { t(lang, "重置位置", "Reset Position", "位置をリセット") }
    static func menuQuit(_ lang: AppLanguage) -> String { t(lang, "退出 Hakimi", "Quit Hakimi", "Hakimi を終了") }

    // MARK: - Starter Mode & Persona Localization (exact #106 IDs, preserves user-renamed names!)

    static func modeDisplayName(_ mode: AlarmModePreset, lang: AppLanguage) -> String {
        switch mode.id {
        case "mode_gaming_break", "chill", "break", "play_break":
            if ["放风回神", "Break", "ひと休み"].contains(mode.name) {
                return t(lang, "放风回神", "Break", "ひと休み")
            }
        case "mode_workday_sprint", "work", "workday", "work_sprint":
            if ["工作日冲刺", "Workday", "集中作業"].contains(mode.name) {
                return t(lang, "工作日冲刺", "Workday", "集中作業")
            }
        case "mode_weekend_guard", "weekend", "weekend_guard":
            if ["周末防沉迷", "Weekend", "週末モード"].contains(mode.name) {
                return t(lang, "周末防沉迷", "Weekend", "週末モード")
            }
        case "mode_power_nap", "nap", "power_nap":
            if ["午休小憩", "Nap", "仮眠"].contains(mode.name) {
                return t(lang, "午休小憩", "Nap", "仮眠")
            }
        default: break
        }
        return mode.name
    }

    static func modeName(_ mode: AlarmModePreset, _ lang: AppLanguage) -> String {
        modeDisplayName(mode, lang: lang)
    }

    static func modeDefaultLabel(_ mode: AlarmModePreset, _ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return mode.defaultLabel
        case .en:
            switch mode.id {
            case "mode_gaming_break", "chill", "break", "play_break": return "Back to work"
            case "mode_workday_sprint", "work", "workday", "work_sprint": return "Sprint check-in"
            case "mode_weekend_guard", "weekend", "weekend_guard": return "Check back in"
            case "mode_power_nap", "nap", "power_nap": return "Wake up & hydrate"
            default: return mode.defaultLabel
            }
        case .ja:
            switch mode.id {
            case "mode_gaming_break", "chill", "break", "play_break": return "作業に戻る"
            case "mode_workday_sprint", "work", "workday", "work_sprint": return "集中チェック"
            case "mode_weekend_guard", "weekend", "weekend_guard": return "ちょっと戻る"
            case "mode_power_nap", "nap", "power_nap": return "起きて水を飲む"
            default: return mode.defaultLabel
            }
        }
    }

    static func personaName(_ preset: PersonaPreset, _ lang: AppLanguage) -> String {
        switch preset.id {
        case "tsundere_cat", "tsundere":
            return t(lang, "傲娇猫娘", "Tsundere", "ツンデレ")
        case "gentle_healer", "gentle", "healing":
            return t(lang, "温柔治愈", "Gentle", "癒やし系")
        case "energetic_coach", "cheerful", "energetic":
            return t(lang, "元气搭档", "Energetic", "元気系")
        default:
            return preset.name
        }
    }

    static func personaSummary(_ preset: PersonaPreset, _ lang: AppLanguage) -> String {
        switch preset.id {
        case "tsundere_cat", "tsundere":
            return t(lang, "嘴硬心软，轻快陪伴", "Playful, warm underneath", "強がりだけど優しい相棒")
        case "gentle_healer", "gentle", "healing":
            return t(lang, "柔和安静，放松对话", "Soft, calm companionship", "穏やかで落ち着いた話し方")
        case "energetic_coach", "cheerful", "energetic":
            return t(lang, "轻快打气，简短直接", "Upbeat and encouraging", "明るくテンポよく応援")
        default:
            return preset.summary
        }
    }

    // MARK: - Enum Display Strings

    static func alarmKind(_ kind: AlarmKind, _ lang: AppLanguage) -> String {
        switch kind {
        case .returnWork: return t(lang, "返回工作", "Return to Work", "作業に戻る")
        case .general: return t(lang, "通用提醒", "General", "一般リマインダー")
        }
    }

    static func alarmSource(_ raw: String, _ lang: AppLanguage) -> String {
        switch raw.lowercased() {
        case "llm": return "LLM"
        case "scheduled": return t(lang, "定时", "Scheduled", "定時")
        default: return t(lang, "手动", "Manual", "手動")
        }
    }

    static func toneStyle(_ style: AlarmToneStyle, _ lang: AppLanguage) -> String {
        switch style {
        case .escalatingTsundere: return t(lang, "递进傲娇", "Escalating", "段階ツンデレ")
        case .firmStrict: return t(lang, "利落直白", "Direct", "すっきり")
        case .playfulChill: return t(lang, "轻松俏皮", "Playful", "ゆるめ")
        case .gentleWake: return t(lang, "温柔叫醒", "Gentle", "やさしく")
        }
    }

    static func afterMaxMode(_ mode: AfterMaxMode, _ lang: AppLanguage) -> String {
        switch mode {
        case .loopStage3: return t(lang, "持续响铃", "Loop alarm", "鳴動を継続")
        case .pauseWithCatchup: return t(lang, "暂停待回补", "Pause & catch up", "一時停止・後で通知")
        }
    }

    static func alarmStatusLabel(_ status: AlarmStatus, stage3Min: Int, lastSnoozeMin: Int?, lang: AppLanguage) -> String? {
        switch status {
        case .ringing: return t(lang, "正在响铃", "Ringing", "鳴動中")
        case .verifyingStage3: return t(lang, "\(stage3Min) 分钟复核中", "Verifying (\(stage3Min)m)", "\(stage3Min)分再確認中")
        case .provisionalWorking: return t(lang, "待抽查", "Check-in pending", "確認待ち")
        case .snoozed:
            let m = lastSnoozeMin ?? 5
            return t(lang, "已延长 \(m) 分钟", "Extended \(m)m", "\(m)分延長済")
        case .pausedAgClosed: return t(lang, "Antigravity 已退出 · 静音", "Paused (Antigravity closed)", "Antigravity 終了で静音")
        case .deferredUntilReturn: return t(lang, "离席暂缓", "Deferred", "離席保留中")
        case .missedDuringSleep: return t(lang, "休眠错过", "Missed (sleep)", "スリープ中に経過")
        case .missedWhileAgClosed: return t(lang, "Antigravity 退出错过", "Missed (Antigravity closed)", "Antigravity 終了中に経過")
        default: return nil
        }
    }

    static func historyOutcome(_ raw: String, _ lang: AppLanguage) -> String {
        let low = raw.lowercased()
        if raw.contains("完成") || low == "acknowledged" || low == "completed" {
            return t(lang, "已完成", "Done", "完了")
        }
        if raw.contains("取消") || low == "canceled" || low == "cancelled" {
            return t(lang, "已取消", "Canceled", "取消")
        }
        if raw.contains("错过") || low.contains("missed") {
            return t(lang, "已错过", "Missed", "経過")
        }
        if raw.contains("延长") || low.contains("snooze") {
            return t(lang, "已延长", "Extended", "延長")
        }
        return raw
    }

    // MARK: - Dialogue Categories & All 33 Human-Readable Voice Line Titles

    static func dialogueCategory(_ raw: String, _ lang: AppLanguage) -> String {
        switch raw {
        case "问候", "greeting": return t(lang, "问候", "Greeting", "あいさつ")
        case "摸头互动", "petting", "interaction": return t(lang, "互动", "Interaction", "ふれあい")
        case "429哈气", "hiss": return t(lang, "哈气", "429 Hiss", "シャー")
        case "叫醒与日常", "daily": return t(lang, "日常", "Daily", "日常")
        case "闹钟与抽查", "alarm": return t(lang, "闹钟", "Alarm", "アラーム")
        case "陪伴提醒", "companion", "nudge": return t(lang, "陪伴", "Check-in", "お声かけ")
        default: return raw
        }
    }

    static func dialogueTitle(titleKey: String, filename: String, _ lang: AppLanguage) -> String {
        let cleanKey = titleKey.isEmpty
            ? filename.replacingOccurrences(of: "voice_", with: "").replacingOccurrences(of: ".mp3", with: "")
            : titleKey
        switch cleanKey {
        // Alarm & Check-in
        case "alarm_t0": return t(lang, "到点主提醒", "Alarm Ring (Stage 1)", "アラーム開始")
        case "pre_reminder": return t(lang, "提前预告提醒", "Pre-reminder", "事前通知")
        case "followup_2": return t(lang, "第 2 次提醒", "Follow-up (Stage 2)", "2回目の呼びかけ")
        case "followup_2_snooze": return t(lang, "延长到期提醒", "Snooze Expired Follow-up", "延長終了の呼びかけ")
        case "followup_3_intense": return t(lang, "最终提醒", "Final Alert (Stage 3)", "最終呼びかけ")
        case "checkin_working": return t(lang, "随机抽查", "Random Check-in", "ランダム確認")
        case "surprise_caught": return t(lang, "15 分钟后复查", "15m Follow-up Check", "15分後の再確認")
        case "snooze_refuse": return t(lang, "超限延长拒绝", "Snooze Cap Refusal", "延長上限オーバー")
        case "alarm_return_provisional": return t(lang, "回来确认（待抽查）", "Returned (Check-in Armed)", "復帰確認（確認待ち）")
        case "alarm_return_verify": return t(lang, "停铃确认（复核中）", "Alarm Stopped (Verifying)", "鳴動停止（再確認）")
        case "alarm_ack_general": return t(lang, "通用提醒完成", "Reminder Done", "リマインダー完了")
        case "alarm_checkin_ok": return t(lang, "抽查回应（工作中）", "Check-in Confirmed", "確認OK（作業中）")
        case "alarm_checkin_caught": return t(lang, "抽查回应（未在工作）", "Check-in Caught", "確認バレた")
        case "alarm_verify_passed": return t(lang, "复核通过收工", "Verification Passed", "確認クリア")
        case "alarm_snooze_ok": return t(lang, "同意延长提醒", "Extend Approved", "延長OK")

        // Greetings
        case "greet_sunny_1": return t(lang, "晴夜问候 1", "Sunny Greeting 1", "晴れ夜のあいさつ 1")
        case "greet_sunny_2": return t(lang, "晴夜问候 2", "Sunny Greeting 2", "晴れ夜のあいさつ 2")
        case "greet_sunny_3": return t(lang, "晴夜问候 3", "Sunny Greeting 3", "晴れ夜のあいさつ 3")
        case "greet_rainy_1": return t(lang, "雨夜问候 1", "Rainy Greeting 1", "雨夜のあいさつ 1")
        case "greet_rainy_2": return t(lang, "雨夜问候 2", "Rainy Greeting 2", "雨夜のあいさつ 2")
        case "greet_rainy_3": return t(lang, "雨夜问候 3", "Rainy Greeting 3", "雨夜のあいさつ 3")

        // Interaction (Petting)
        case "click_1": return t(lang, "摸头回应 1", "Head Pat 1", "なでなで反応 1")
        case "click_2": return t(lang, "摸头回应 2", "Head Pat 2", "なでなで反応 2")
        case "click_3": return t(lang, "摸头回应 3", "Head Pat 3", "なでなで反応 3")

        // 429 Hiss
        case "hiss_1": return t(lang, "连戳哈气 1", "429 Hiss 1", "429 シャー 1")
        case "hiss_2": return t(lang, "连戳哈气 2", "429 Hiss 2", "429 シャー 2")
        case "hiss_3": return t(lang, "连戳哈气 3", "429 Hiss 3", "429 シャー 3")

        // Daily & Wake
        case "wake_1": return t(lang, "叫醒反应 1", "Wake Up 1", "起こされた反応 1")
        case "wake_2": return t(lang, "叫醒反应 2", "Wake Up 2", "起こされた反応 2")
        case "music_1": return t(lang, "听歌互动 1", "Music Vibe 1", "音楽モード 1")
        case "music_2": return t(lang, "听歌互动 2", "Music Vibe 2", "音楽モード 2")
        case "snack_1": return t(lang, "热可可时间 1", "Snack Break 1", "おやつタイム 1")
        case "snack_2": return t(lang, "热可可时间 2", "Snack Break 2", "おやつタイム 2")

        // Proactive Nudges
        case "nudge_distract_1": return t(lang, "离席唤回 1", "Away Nudge 1", "離席お声かけ 1")
        case "nudge_distract_2": return t(lang, "离席唤回 2", "Away Nudge 2", "離席お声かけ 2")
        case "nudge_distract_3": return t(lang, "离席唤回 3", "Away Nudge 3", "離席お声かけ 3")
        case "nudge_distract_4": return t(lang, "离席唤回 4", "Away Nudge 4", "離席お声かけ 4")
        case "nudge_weekend_1": return t(lang, "周末问候 1", "Weekend Check-in 1", "週末のお声かけ 1")
        case "nudge_weekend_2": return t(lang, "周末问候 2", "Weekend Check-in 2", "週末のお声かけ 2")
        case "nudge_weekend_3": return t(lang, "周末问候 3", "Weekend Check-in 3", "週末のお声かけ 3")

        // Direct eventKey titles (for custom lines where titleKey == eventKey)
        case "greeting_sunny", "greeting_rainy", "click_happy", "hiss_429",
             "wake_sleep", "snack_sip", "music_vibe", "alarm_pre_reminder",
             "alarm_followup_2", "alarm_followup_3", "alarm_checkin",
             "alarm_surprise_caught", "alarm_snooze_refuse",
             "nudge_distract", "nudge_weekend":
            return eventDisplayName(cleanKey, lang)

        default:
            if cleanKey.contains("_") {
                // Support custom sequential names like voice_greet_sunny_4.mp3 -> "晴夜问候 4"
                let parts = cleanKey.split(separator: "_")
                if let last = parts.last, let num = Int(last) {
                    let prefix = parts.dropLast().joined(separator: "_")
                    let mapped: String
                    switch prefix {
                    case "greet_sunny", "greeting_sunny": mapped = eventDisplayName("greeting_sunny", lang)
                    case "greet_rainy", "greeting_rainy": mapped = eventDisplayName("greeting_rainy", lang)
                    case "click", "click_happy": mapped = eventDisplayName("click_happy", lang)
                    case "hiss", "hiss_429": mapped = eventDisplayName("hiss_429", lang)
                    case "wake", "wake_sleep": mapped = eventDisplayName("wake_sleep", lang)
                    case "snack", "snack_sip": mapped = eventDisplayName("snack_sip", lang)
                    case "music", "music_vibe": mapped = eventDisplayName("music_vibe", lang)
                    case "nudge_distract": mapped = eventDisplayName("nudge_distract", lang)
                    case "nudge_weekend": mapped = eventDisplayName("nudge_weekend", lang)
                    case "alarm_pre_reminder": mapped = eventDisplayName("alarm_pre_reminder", lang)
                    case "alarm_t0": mapped = eventDisplayName("alarm_t0", lang)
                    case "alarm_followup_2": mapped = eventDisplayName("alarm_followup_2", lang)
                    case "alarm_followup_2_snooze": mapped = eventDisplayName("alarm_followup_2_snooze", lang)
                    case "alarm_followup_3": mapped = eventDisplayName("alarm_followup_3", lang)
                    case "alarm_checkin": mapped = eventDisplayName("alarm_checkin", lang)
                    case "alarm_surprise_caught": mapped = eventDisplayName("alarm_surprise_caught", lang)
                    case "alarm_snooze_refuse": mapped = eventDisplayName("alarm_snooze_refuse", lang)
                    case "alarm_return_provisional": mapped = eventDisplayName("alarm_return_provisional", lang)
                    case "alarm_return_verify": mapped = eventDisplayName("alarm_return_verify", lang)
                    case "alarm_ack_general": mapped = eventDisplayName("alarm_ack_general", lang)
                    case "alarm_checkin_ok": mapped = eventDisplayName("alarm_checkin_ok", lang)
                    case "alarm_checkin_caught": mapped = eventDisplayName("alarm_checkin_caught", lang)
                    case "alarm_verify_passed": mapped = eventDisplayName("alarm_verify_passed", lang)
                    case "alarm_snooze_ok": mapped = eventDisplayName("alarm_snooze_ok", lang)
                    default: mapped = cleanKey.replacingOccurrences(of: "_", with: " ").capitalized
                    }
                    return "\(mapped) \(num)"
                }
            }
            return cleanKey.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }

    // MARK: - v1.0 Shared Contract Helpers (Speech, Bubbles, Chat Bar, Errors, Onboarding, Undo)

    static func speechLocale(_ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "zh-CN"
        case .en: return "en-US"
        case .ja: return "ja-JP"
        }
    }

    static func defaultEdgeVoice(_ lang: AppLanguage) -> String {
        switch lang {
        case .zh: return "zh-CN-XiaoyiNeural"
        case .en: return "en-US-AvaNeural"
        case .ja: return "ja-JP-NanamiNeural"
        }
    }

    static func bubbleTagLabel(mode: String, world: String, isHiss: Bool, isNudge: Bool, _ lang: AppLanguage) -> String {
        if isHiss {
            return t(lang, "429 · 哈气警告", "429 · Rate Limit", "429 · シャー警告")
        }
        if isNudge {
            return t(lang, "HAKIMI · 唤回闹钟", "HAKIMI · Reminder", "HAKIMI · アラーム")
        }
        if world == "kowloon" {
            return mode == "rainy"
                ? t(lang, "HAKIMI · 九龙雨夜", "HAKIMI · Kowloon Rain", "HAKIMI · 九龍・雨")
                : t(lang, "HAKIMI · 九龙晴夜", "HAKIMI · Kowloon Clear", "HAKIMI · 九龍・晴")
        }
        return mode == "rainy"
            ? t(lang, "HAKIMI · 昭和雨夜", "HAKIMI · Showa Rain", "HAKIMI · 昭和・雨")
            : t(lang, "HAKIMI · 昭和晴夜", "HAKIMI · Showa Clear", "HAKIMI · 昭和・晴")
    }

    static func bubbleBtnReturnAG(_ lang: AppLanguage) -> String {
        t(lang, "带我回 Antigravity", "Open Antigravity", "Antigravity へ戻る")
    }
    static func bubbleBtnLater(_ lang: AppLanguage) -> String {
        t(lang, "稍后再来", "Later", "あとで")
    }
    static func bubbleBtnGotIt(_ lang: AppLanguage) -> String {
        t(lang, "收到", "Got it", "了解")
    }
    static func bubbleBtnImBack(_ lang: AppLanguage) -> String {
        t(lang, "我回来了", "I'm back", "戻ったよ")
    }
    static func bubbleBtnExtend(_ lang: AppLanguage) -> String {
        t(lang, "延长...", "Extend...", "延長...")
    }
    static func bubbleBtnHardClose(_ lang: AppLanguage) -> String {
        t(lang, "彻底关闭", "Dismiss", "閉じる")
    }
    static func bubbleBtnEnd(_ lang: AppLanguage) -> String {
        t(lang, "结束", "End", "終了")
    }
    static func bubbleBtnYesWorking(_ lang: AppLanguage) -> String {
        t(lang, "是的", "Yes, working", "はい、作業中")
    }
    static func bubbleBtnCaught(_ lang: AppLanguage) -> String {
        t(lang, "被抓到了", "Caught me", "バレた")
    }

    static func chatPlaceholderIdle(_ lang: AppLanguage) -> String {
        t(lang, "和哈基米说点什么...", "Ask Hakimi anything...", "Hakimi に話しかける...")
    }
    static func chatPlaceholderListening(_ lang: AppLanguage) -> String {
        t(lang, "正在倾听... 说完自动回复", "Listening... speak to Hakimi", "聞き取り中... 話し終えると自動応答")
    }
    static func chatMicTooltip(_ lang: AppLanguage) -> String {
        t(lang, "开启或停止语音输入", "Toggle voice input", "音声入力の開始・終了")
    }
    static func chatSendTooltip(_ lang: AppLanguage) -> String {
        t(lang, "发送", "Send", "送信")
    }
    static func chatCloseTooltip(_ lang: AppLanguage) -> String {
        t(lang, "关闭", "Close", "閉じる")
    }

    static func starterRuleLabel(id: String, fallback: String, _ lang: AppLanguage) -> String {
        switch id {
        case "sched_mon_wed_fri":
            if ["周中回神提醒", "Midweek Check-in", "平日リマインダー"].contains(fallback) {
                return t(lang, "周中回神提醒", "Midweek Check-in", "平日リマインダー")
            }
        case "sched_weekend_afternoon":
            if ["周末午后回神", "Weekend Afternoon Check-in", "週末午後のリマインダー"].contains(fallback) {
                return t(lang, "周末午后回神", "Weekend Afternoon Check-in", "週末午後のリマインダー")
            }
        default: break
        }
        return fallback
    }

    static func connErrMissingKey(_ provider: String, _ lang: AppLanguage) -> String {
        t(lang, "未填写 \(provider) API Key（当前使用本地模式）", "Missing \(provider) API key (offline local mode active)", "\(provider) API キー未設定（ローカル動作中）")
    }
    static func connErrInvalidURL(_ lang: AppLanguage) -> String {
        t(lang, "Base URL 或模型名称无效", "Invalid Base URL or model name", "Base URL またはモデル名が無効です")
    }
    static func connErrNetwork(_ detail: String, _ lang: AppLanguage) -> String {
        t(lang, "网络错误：\(detail)", "Network error: \(detail)", "ネットワークエラー：\(detail)")
    }
    static func connErrAuth(_ code: Int, _ lang: AppLanguage) -> String {
        t(lang, "认证失败（HTTP \(code)，请检查 Key）", "Auth failed (HTTP \(code), check key)", "認証失敗（HTTP \(code)、キーを確認）")
    }
    static func connErrRateLimit(_ lang: AppLanguage) -> String {
        t(lang, "触发限流（HTTP 429）", "Rate limited (HTTP 429)", "レート制限（HTTP 429）")
    }
    static func connErrHTTP(_ code: Int, _ lang: AppLanguage) -> String {
        t(lang, "请求失败（HTTP \(code)）", "Request failed (HTTP \(code))", "リクエスト失敗（HTTP \(code)）")
    }
    static func connOk(_ model: String, _ lang: AppLanguage) -> String {
        t(lang, "连通正常（\(model)）", "Connected (\(model))", "接続正常（\(model)）")
    }

    static func alarmErrRange(_ lang: AppLanguage) -> String {
        t(lang, "时长需在 1–1440 分钟之间", "Duration must be between 1 and 1440 minutes", "時間は 1〜1440 分で入力してください")
    }
    static func alarmErrFormat(_ lang: AppLanguage) -> String {
        t(lang, "请填分钟数（如 30）或 HH:mm（如 15:30）", "Enter minutes (e.g. 30) or HH:mm (e.g. 15:30)", "分数（例: 30）または HH:mm（例: 15:30）で入力")
    }

    static func chatThinkingSpeech(_ lang: AppLanguage) -> String {
        t(lang, "正在组织语言…", "Composing reply…", "返事を準備中…")
    }
    static func chatThinkingText(_ lang: AppLanguage) -> String {
        t(lang, "思考中…", "Thinking…", "考え中…")
    }
    static func chatListeningBubble(_ lang: AppLanguage) -> String {
        t(lang, "我在听呢…", "Listening…", "聞いているよ…")
    }

    static func savedToast(_ lang: AppLanguage) -> String {
        t(lang, "已保存", "Saved", "保存しました")
    }
    static func zeroKeyOnboardingBanner(_ lang: AppLanguage) -> String {
        t(
            lang,
            "无需 API Key 也能直接使用本地离线模式；填写任意云端密钥即可解锁智能对话与语音合成。",
            "Local offline mode works with zero API keys. Add a provider key below to enable cloud chat and voice synthesis.",
            "API キーなしでもローカルのオフラインモードで利用できます。キーを設定するとクラウド会話と音声合成が使えます。"
        )
    }
    static func hintVoiceLinesUsage(_ lang: AppLanguage) -> String {
        t(
            lang,
            "点播放自动合成已改台词并试听；右键播放可强制重新合成。",
            "Click Play to auto-synthesize edited lines and preview; right-click Play to force re-synthesis.",
            "再生で編集済みセリフを自動合成して試聴。右クリックで強制再合成します。"
        )
    }
    static func deletedUndoBanner(_ title: String, _ lang: AppLanguage) -> String {
        t(lang, "已删除「\(title)」", "Deleted \"\(title)\"", "「\(title)」を削除しました")
    }
    static func undo(_ lang: AppLanguage) -> String {
        t(lang, "撤销", "Undo", "元に戻す")
    }

    // MARK: - v1.4.0 Custom Persona Guidance & Neutral Alarm Fallbacks

    static func customPersonaNoLinesBubble(_ name: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "「\(name)」还没有设置专属台词和语音，点击右上角「控制台」→「人设与台词」去添加吧。",
            "\"\(name)\" has no custom voice lines yet. Click Console → Persona & Lines to add them.",
            "「\(name)」の専用セリフと音声はまだ未設定です。右上の「コンソール」→「ペルソナとセリフ」から追加できます。"
        )
    }

    static func customPersonaNoPromptBubble(_ name: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "「\(name)」还没有填写人设提示词，点击右上角「控制台」→「人设与台词」补充后再聊吧。",
            "\"\(name)\" has no system prompt yet. Click Console → Persona & Lines to write one.",
            "「\(name)」のプロンプトが未入力です。「コンソール」→「ペルソナとセリフ」で設定してから話しかけてください。"
        )
    }

    static func customPersonaNoApiKeyChatBubble(_ name: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "当前未配置大模型 API Key，无法以「\(name)」人设对话。点击右上角「控制台」→「接口与模型」填写密钥。",
            "No LLM API key configured to chat as \"\(name)\". Click Console → API & Voice to add a key.",
            "LLM API キーが未設定のため「\(name)」で会話できません。「コンソール」→「APIと音声」で設定してください。"
        )
    }

    static func customPersonaBlankPromptHint(_ lang: AppLanguage) -> String {
        t(
            lang,
            "可先留空创建，之后随时在「人设与台词」里补充。",
            "Optional — you can leave this blank and fill it in later.",
            "空欄のまま作成し、あとから「ペルソナとセリフ」で入力することもできます。"
        )
    }

    static func customAlarmT0(_ label: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "提醒：「\(label)」时间到了。",
            "Reminder: \"\(label)\" is due now.",
            "リマインダー：「\(label)」の時間です。"
        )
    }

    static func customAlarmFollowUp(_ label: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "再次提醒：「\(label)」已到时间，请确认。",
            "Follow-up: \"\(label)\" is still waiting for confirmation.",
            "再通知：「\(label)」の時間です。確認してください。"
        )
    }

    static func customAlarmPreReminder(_ label: String, _ mins: Int, _ lang: AppLanguage) -> String {
        t(
            lang,
            "提前预告：「\(label)」将在 \(mins) 分钟后到点。",
            "Heads up: \"\(label)\" is in \(mins) min.",
            "事前通知：「\(label)」まであと \(mins) 分です。"
        )
    }

    static func customAlarmReturnAck(_ lang: AppLanguage) -> String {
        t(
            lang,
            "已确认收到。",
            "Confirmed.",
            "確認しました。"
        )
    }

    static func customAlarmNudgeAway(_ mins: Int, _ lang: AppLanguage) -> String {
        t(
            lang,
            "已离开 Antigravity \(mins) 分钟，记得回来继续处理任务。",
            "You've been away from Antigravity for \(mins) min.",
            "Antigravity を離れて \(mins) 分経過しました。"
        )
    }

    static func customAlarmVerifyPassed(_ lang: AppLanguage) -> String {
        t(
            lang,
            "复核通过，继续保持状态。",
            "Check-in passed. Keep it up.",
            "確認完了。このまま集中しましょう。"
        )
    }

    static func customAlarmSnoozeRefuse(_ cap: Int, _ lang: AppLanguage) -> String {
        t(
            lang,
            "最多只能延长 \(cap) 分钟。",
            "Maximum extend is \(cap) minutes.",
            "延長は最大 \(cap) 分までです。"
        )
    }

    static func customAlarmLocalActionOk(_ summary: String, _ lang: AppLanguage) -> String {
        t(
            lang,
            "已执行：\(summary)",
            "Done: \(summary)",
            "実行しました：\(summary)"
        )
    }
}
