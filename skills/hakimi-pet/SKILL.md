---
name: hakimi-pet
description: Manage and customize the Hakimi Cyber Night v1.0 companion macOS 32-bit pixel desktop pet (11 poses at 60fps, tight click-through bounding box, Braun flip-clock & weekly smart alarms, 3-protocol LLM brain, 4-in-1 TTS, trilingual CN/EN/JA Control Console, and chmod-0600 local secret isolation).
---

# 哈基米赛博夜城 · 伴生桌宠控制指南 (v1.0)

`HakimiPet.app` 是随「哈基米赛博夜城 (`hakimi-cyber-night`)」附带的原生 macOS 32-bit 像素猫娘桌宠（Swift / AppKit / SwiftUI 零第三方依赖），内置 **11 套 60fps 像素关节动画**、**精准透明穿透点击热区**、**博朗机械翻页钟 + 多开关周计划智能闹钟引擎**、**三协议 AI 大脑**、**四合一语音合成**，以及 **中/英/日三语极简控制台**。

## 关键文件路径

- 桌宠程序：`~/.gemini/config/plugins/hakimi-cyber-night/pet/HakimiPet.app`（由 `./scripts/build.sh` 本地编译生成）
- 行为与偏好配置（热重载，含语言/音量/声音开关/动作权重）：`pet/config/behaviors.json`
- AI 大脑、TTS 与人设配置（热重载，**严禁包含任何 API Key**）：`pet/config/chat.json`
- **本地加密隔离密钥库（权限 `chmod 600`，严禁提交或泄露）**：`pet/config/secrets.local.json`
- 智能闹钟与周计划规则库（热重载）：`pet/config/alarms.json`（模板见 `alarms.example.json`）
- 台词与语音映射库（热重载）：`pet/config/dialogues.json`
- 离线语音与像素音效目录：`pet/voices/`（及 `manifest.json`）

## 安全与密钥隔离原则

- **绝不把 API Key 写入 `chat.json`、`alarms.json` 或日志！** 所有密钥（Gemini / OpenAI / Claude / Fish Audio / OpenAI TTS）均统一保存在 `pet/config/secrets.local.json`（文件权限强制 `0600`）。
- **零 Key 离线即用**：不配置任何 API Key 时，哈基米默认以离线本地猫脑 + 离线语音包 / macOS 原生语音正常运行，绝不阻断使用。
- 控制台「API & 语音」页的 **测试连接** / **试听** 仅测试当前草稿，不会覆盖已保存的有效配置；点击「导出脱敏配置」会输出完全不含密钥的 `hakimi-sanitized-config.json`。

## 11 套 60fps 像素活体动作

1. `sunny_rest` — 晴夜托腮倾听 `:3`（尾巴摆动 + 打字律动 + 眨眼 + 抖耳）
2. `stand_wave` — 完整站姿招手打招呼
3. `side_lounge_listen` — 侧躺摆烂倾听（交替晃脚 + 摇尾）
4. `watch_tv_ignore` — 沉迷复古三频道小电视（赛博飞车 / 太空猫猫 / 深夜拉面 + VHS 雪花切台）
5. `rainy_peek` — 雨夜扒边偷看主人
6. `stretch_yawn` — 站立伸懒腰打哈欠
7. `hiss_429` — 连续戳猫耳触发 429 炸毛飞机耳哈气
8. `sleep_curl` — 团成猫猫球呼呼大睡（点击会揉眼抱怨被吵醒）
9. `beg_attention` — 星星眼揪衣角（智能闹钟与唤回专属造型）
10. `snack_sip` — 捧热饮马克杯（像素热气上升）
11. `music_vibe` — 复古霓虹随身听耳机摇摆

## 核心功能速查

### 1. 精准透明穿透热区（不挡窗口点击）
- 哈基米所在的无边框悬浮 `NSPanel` 实时追踪鼠标位置：仅在鼠标落在**角色像素本体包围盒**或**当前可见对话气泡/按钮区域**时拦截事件；上方与周围全部透明空白区域 100% 原生穿透给 Antigravity 与其他桌面窗口。

### 2. 三标签页极简控制台（中 / 英 / 日实时切换）
右键哈基米或点击菜单栏图标打开控制台（`520 × 690`）：
- **闹钟（Alarms）**：
  - 博朗机械翻页钟 Hero + 一键快捷倒计时（`15m / 30m / 45m / 60m`）与自定义闹钟。
  - **多开关周计划定时闹钟（`ScheduledAlarmRule`）**：可同时开启多个周几/时间组合，与倒计时默认规则统一，不重复触发；支持「暂停自动提醒（开会勿扰）」一键静默所有分心与定时提醒。
  - 三阶段递进督促状态机（提前预告 → `Stage 1/2/3` 递进升级 → 假回工检测 → 15 分钟突袭查岗 → 5 分钟 Stage 3 复核），所有规则在创建闹钟时快照锁定，且关闭 Antigravity 时不会在重启后误响过期旧闹钟。
- **API & 语音（API & Voice）**：
  - **三协议 LLM 大脑**：支持 `Gemini`（默认 `gemini-3.5-flash-lite`）、`OpenAI`（兼容所有 OpenAI-compatible Base URL）与 `Claude`（Anthropic Messages API）。
  - **四合一 TTS 语音引擎**：`Fish Audio`（默认 `s3-pro-free`）、`OpenAI TTS`、`Edge Neural TTS`（自动查找系统/Homebrew `python3`，按语言默认匹配中/英/日女声）与 `macOS AVSpeechSynthesizer`（按当前语言自动匹配 `zh-CN` / `en-US` / `ja-JP`）。
  - 实时语音输入（`SFSpeechRecognizer`）按界面语言自动切换识别语种，仅在点击麦克风时按需申请权限。
- **性格 & 台词（Persona & Lines）**：
  - 内置 3 套零说教人设预设，支持自定义系统提示词。
  - 集中管理所有事件台词：支持行内编辑、点击播放自动合成、右键播放强制重合成、删除后一键撤销，以及一键恢复默认。

### 3. 四世界主题联动说明
- 本插件提供 4 套暗夜像素主题：`昭和夜城 · 晴/雨`、`九龙夜城 · 晴/雨`。
- 当在 Antigravity 内切换主题时，开启 `autoSyncTheme` 的哈基米会自动同步配色、昼雨表现与气泡霓虹风格。
- **平台说明**：Antigravity 的主题切换由客户端自身接管，桌宠不会篡改 Antigravity 内部私有存储文件；同样地，Antigravity 仅在主对话区与首页渲染主题壁纸，侧边栏保持原生纯色背景。
