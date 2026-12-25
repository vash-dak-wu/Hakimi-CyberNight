---
name: hakimi-pet
description: Manage and customize the Hakimi Cyber Night v1.0.1 companion macOS 32-bit pixel desktop pet (11 poses at 60fps, hover-to-reveal voice chat bar, tight click-through bounding box, Braun flip-clock & weekly/date smart alarms, 8-provider LLM dropdown, 4-in-1 TTS, dual voice/SFX volume controls, unlimited custom personas with isolated voice banks, trilingual CN/EN/JA Control Console, and chmod-0600 local secret isolation).
---

# 哈基米赛博夜城 · 伴生桌宠控制指南 (v1.0.1)

`HakimiPet.app` 是随「哈基米赛博夜城 (`hakimi-cyber-night`)」附带的原生 macOS 32-bit 像素猫娘桌宠（Swift / AppKit / SwiftUI 零第三方依赖），内置 **11 套 60fps 像素关节动画**、**悬停自动弹出语音聊天条**、**精准透明穿透点击热区**、**博朗机械翻页钟 + 快捷倒计时 + 按星期/指定日期双模式智能闹钟引擎**、**独立双音量控制（语音 / 提示音效）**、**八接口 AI 大脑（下拉选择器）**、**四合一语音合成**、**1 套默认傲娇猫娘 + 无限自定义人设与隔离台词库**，以及 **中/英/日三语极简控制台**。

## 关键文件路径

- 桌宠程序：`~/.gemini/config/plugins/hakimi-cyber-night/pet/HakimiPet.app`（由 `./scripts/build.sh` 本地编译或通过预编译安装包部署）
- 行为与偏好配置（热重载，含语言 / 独立双音量 `voiceVolume` 与 `sfxVolume` / 声音开关 / 动作权重）：`pet/config/behaviors.json`
- AI 大脑、TTS 与人设配置（热重载，**严禁包含任何 API Key**）：`pet/config/chat.json`
- **本地加密隔离密钥库（权限 `chmod 600`，严禁提交或泄露）**：`pet/config/secrets.local.json`
- 智能闹钟与定时规则库（热重载）：`pet/config/alarms.json`（模板见 `alarms.example.json`）
- 台词与语音映射库（热重载）：`pet/config/dialogues.json`
- 离线语音与像素音效目录：`pet/voices/`（内置 40 条默认中文离线语音、像素音效及 `manifest.json`）；自定义人设专属隔离台词库位于 `pet/voices/personas/<id>/`

## 安全与密钥隔离原则

- **绝不把 API Key 写入 `chat.json`、`alarms.json` 或日志！** 所有密钥（Gemini / DeepSeek / Qwen / Kimi / MiniMax / 智谱 GLM / OpenAI / Claude / Fish Audio / OpenAI TTS）均统一保存在 `pet/config/secrets.local.json`（文件权限强制 `0600`）。
- **零 Key 离线即用**：不配置任何 API Key 时，哈基米默认以离线本地猫脑 + 离线语音包 / macOS 原生语音正常运行，绝不阻断使用。
- **输入与路径安全校验**：自定义 Base URL 强制限制为 `http://` 或 `https://`，模型标识符与音频/人设文件名均实施路径穿越校验。
- 控制台「接口与模型」页的 **测试连接** / **试听** 仅测试当前草稿，不会覆盖已保存的有效配置；点击「导出脱敏配置」会输出完全不含密钥的 `hakimi-sanitized-config.json`。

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

### 1. 精准透明穿透热区 & 悬停自动聊天条（不挡窗口点击）
- **精准透明穿透**：哈基米所在的无边框悬浮 `NSPanel` 实时追踪鼠标位置：仅在鼠标落在**角色像素本体包围盒**或**当前可见对话气泡/按钮区域**时拦截事件；上方与周围全部透明空白区域 100% 原生穿透给 Antigravity 与其他桌面窗口。
- **悬停自动弹出语音聊天条**：默认隐藏不占空间；鼠标悬停在角色本体约 `0.1s` 自动显现文字输入与麦克风语音按钮，从角色滑向输入框具备防闪退过渡走廊，移开约 `0.35s` 自动收起（打字或录音时保持常显，无需快捷键或常显开关）。

### 2. 三标签页极简控制台（中 / 英 / 日实时切换）
右键哈基米或点击菜单栏图标打开控制台（`520 × 690`，所有滑块采用原生 `CalmSliderNSView`，拖动时绝不连带移动窗口）：
- **闹钟（Alarms）**：
  - **博朗机械翻页钟 Hero**：实时显示倒计时、预计到点时间与进度条，右上角 `×` 随时取消。
  - **快捷倒计时（一级卡片）**：可复用预设模板，支持 `+ 新建倒计时`、外置删除按钮与一键 **`▶ 开始`**。
  - **定时闹钟（按星期重复 / 指定日期单次）**：单一调度引擎支持每周多开关与指定日历日期单次提醒，统一 **`1 分钟 ～ 30 天`** 提前提醒，并内置「暂停自动提醒」一键静默。
  - **统一闹钟模型 + 自适应弹窗 + 7 条回应语音**：取消冗余分类，参数所见即所得（`再次提醒` 与 `复核间隔` 填 `0` 即关闭）；未开抽查/复核时弹窗显示 `收到 / 延长…`，开启后显示 `我回来了 / 延长… / 结束`，三阶段递进督促与防重启误响机制完整保留。
  - **双通道独立音量（0%–100%）+ 免打扰静默**：分别独立调节 **哈基米语音音量** 与 **提示音效音量**（任一拖至 `0%` 可静音同时保留气泡文字）；免打扰时段内启动、切主题与非忽略型休眠补响均保持静默。
- **接口与模型（API & Voice）**：
  - **八接口 LLM 下拉选择器**：原生支持 `Gemini`（默认 `gemini-3.5-flash-lite`）、`DeepSeek`（`https://api.deepseek.com/v1`）、`Qwen`（`https://dashscope.aliyuncs.com/compatible-mode/v1`）、`Kimi (月之暗面)`（`https://api.moonshot.cn/v1` · `kimi-k2`）、`MiniMax`（`https://api.minimax.io/v1` · `MiniMax-M4`）、`智谱 GLM`（`https://open.bigmodel.cn/api/paas/v4` · `glm-4-flash`）、`OpenAI（兼容中转）` 与 `Claude`（Anthropic Messages API）；无 Key 时自动使用内置本地猫脑。
  - **四合一 TTS 语音引擎**：`Fish Audio`（默认 `s3-pro-free` + `星小喵` 音色）、`OpenAI TTS`、`Edge Neural TTS`（自动查找 `python3`，缺失 `edge-tts` 时静默回退）与 `macOS AVSpeechSynthesizer`（按当前语言自动匹配 `zh-CN` / `en-US` / `ja-JP`）。
  - 实时语音输入（`SFSpeechRecognizer`）按界面语言自动切换识别语种，仅在点击麦克风时按需申请权限。
- **人设与台词（Persona & Lines）**：
  - 默认内置 **1 套基础人设「傲娇猫娘」**（与 40 条内置离线中文语音 100% 匹配，受保护不可删除）；点击 **`+ 新建人设`** 可无限创建自定义角色，支持重命名、删除（带二次确认）及自然语言编写系统提示词（无需手写 `[mood:...]` 标签）。
  - **专属隔离台词库**：新建自定义人设自动初始化为空白 `0` 条并独立保存于 `pet/voices/personas/<id>/`，切回「傲娇猫娘」立即完整恢复默认 40 条语音；支持按分类筛选、`+ 新增台词`、行内编辑、`▶` 试听/按当前音色合成、底部一键批量重合成已修改条目、删除撤销与恢复默认。

### 3. 四世界主题联动与平台说明
- 本插件提供 4 套暗夜像素主题：`昭和夜城 · 晴/雨`、`九龙夜城 · 晴/雨`（macOS / Windows 全平台可用；Windows 仅启用 4 套主题，不运行 `HakimiPet.app`；macOS 14.0+ 支持原生桌宠）。
- 当在 Antigravity 内切换主题时，开启 `autoSyncTheme` 的哈基米会自动同步配色、昼雨表现与气泡霓虹风格。
- **平台说明**：Antigravity 的主题切换由客户端自身接管，桌宠不会篡改 Antigravity 内部私有存储文件；同样地，Antigravity 仅在主对话区与首页渲染主题壁纸，侧边栏保持原生纯色背景。
