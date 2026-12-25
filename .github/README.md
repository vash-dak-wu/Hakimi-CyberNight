# 哈基米赛博夜城 · Hakimi Cyber Night

**简体中文** | [English](../README.en.md) | [日本語](../README.ja.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](../LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma%20(Apple%20Silicon%20%26%20Intel)-black.svg)](#快速开始免编译下载--源码构建)
[![Swift Zero-Dep](https://img.shields.io/badge/Swift-Zero%20Dependencies-orange.svg)](../ARCHITECTURE.md)

**哈基米赛博夜城 (`hakimi-cyber-night`)** 是一套专为 **Antigravity** 打造的 **32-bit 复古赛博像素暗夜主题插件**，并附带一只**零第三方依赖的原生 macOS 60fps 像素猫娘桌宠 (`HakimiPet.app`)**。

它把 80 年代昭和 / 九龙赛博夜景的静谧陪伴感，与实用的博朗翻页钟智能闹钟、八接口 AI 语音聊天、双通道独立音量控制和极简三语控制台融为一体——**不填任何 API Key 也能开箱即用**。

> ⬇️ **macOS 免编译直接下载（v1.0.1 · Apple Silicon & Intel 通用 · 15.3 MB）**：[点击直接下载 `Hakimi-CyberNight-v1.0.1-macOS-Universal.zip`](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip)（解压后右键 `Install-Hakimi.command` → 打开即可，无需终端与 Xcode｜[查看所有版本 Releases](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases)）

---

## 宣传演示视频

https://github.com/user-attachments/assets/8abaaeae-3c4c-4c0b-844d-292478dac63a

> 🎬 **高清原片**：[下载 `docs/hakimi_demo.mp4`](../docs/hakimi_demo.mp4)（1920×1080 1080p · 30fps · 32.5s · 含 City Pop Lo-Fi BGM 与实录星小喵语音，已更新至 v1.0.1 界面，提示词区域已模糊处理）

---

## 多语言语音试听 Demo

无需安装插件，即可直接点击试听 **中文 / English / 日本語** 三条实录合成样本（均由 `Fish Audio s3-pro-free` + Hans 分享的 `星小喵` 音色 `c681a1f17b0c41beb5aebda74a945e1b` 生成，方便提前感受音色与多语言效果）：

| 语言 | 试听文件 | 示例台词 |
| :--- | :--- | :--- |
| 简体中文 | [试听 `hakimi_demo_zh.mp3`](../docs/audio/hakimi_demo_zh.mp3) | 喂——人类，总算上线啦？才不是特意在这儿等你的呢……尾巴只是自动开机摇起来而已，快过来吧！✨ |
| English | [试听 `hakimi_demo_en.mp3`](../docs/audio/hakimi_demo_en.mp3) | Hey there! Welcome back to Antigravity. I wasn't waiting for you or anything, my tail just started wagging on its own—come on, let's get some coding done! |
| 日本語 | [试听 `hakimi_demo_ja.mp3`](../docs/audio/hakimi_demo_ja.mp3) | おかえりなさい！別にずっと待ってたわけじゃないんだからね、しっぽが勝手に揺れてるだけ！さあ、一緒にコードを書こうよ！ |

---

## 核心特性

### 1. 双世界 × 四套 32-bit 暗夜像素主题（全平台可用）
- **昭和夜城 · 晴 (`showa-clear`) / 昭和夜城 · 雨 (`showa-rain`)**：靛紫星夜与暖色屋顶天际线，低干扰暗色 UI 配色。
- **九龙夜城 · 晴 (`kowloon-clear`) / 九龙夜城 · 雨 (`kowloon-rain`)**：冷调墨蓝与霓虹雨夜层次，建筑立面自然融入微缩霓虹招牌，代码与正文保持高对比清晰度。
- **更换主题方式**：在 Antigravity 中打开 **Plugins（插件）** → 选中 **哈基米赛博夜城（Hakimi Cyber Night）** → 选择对应主题预设即可切换；桌宠与控制台配色默认自动跟随当前背景主题同步，无需手动设置。

### 2. 原生 macOS 60fps 像素猫娘桌宠（11 形态 + 悬停聊天条 + 精准穿透）
- **11 套 60fps 像素关节活体动画**：晴夜托腮倾听、站姿招手、侧躺晃脚、沉迷三频道复古小电视、雨夜扒边偷看、伸懒腰打哈欠、429 炸毛飞机耳哈气、猫猫球呼呼大睡、委屈星星眼求关注、捧热饮马克杯、霓虹随身听耳机摇摆。
- **悬停自动弹出聊天框（无需点击或快捷键）**：默认隐藏不占空间；鼠标移到哈基米身上约 `0.1s` 自动显现文字输入与语音按钮，从角色滑向输入框有防闪退过渡走廊，移开约 `0.35s` 自动收起；录音或打字中保持常显。
- **精准透明穿透点击热区**：仅在**角色像素本体包围盒**与**当前可见气泡 / 按钮**区域响应点击；周围全部透明空白区域 100% 穿透给 Antigravity 及其他桌面窗口。
- **右键 / 菜单栏清晰分组**：`打开控制台` / `闹钟…` / `接口与模型…` / `人设与台词…` → `快速倒计时 ▸`（一键直接开始计时） / `语音对话` → 动作、声音、吸附、跟随与显隐 → 退出。

### 3. 博朗翻页钟、快捷倒计时 & 双模式智能闹钟
- **博朗机械翻页钟 Hero**：实时显示当前倒计时、预计到点时间与进度条，右上角 `×` 随时取消。
- **快捷倒计时（一级卡片）**：可复用预设模板，支持 `+ 新建倒计时`、外置红色删除按钮与一键 **`▶ 开始`**（立即从当前时间开表）；点击行可编辑时长及提醒规则。
- **定时闹钟（按星期 / 指定日期）**：单一调度引擎支持每周重复独立多开关与指定日历日期单次提醒；统一 **`1 分钟 ～ 30 天`** 提前提醒（分钟 / 小时 / 天）；外置红色删除按钮，并内置「暂停自动提醒」一键静默。
- **统一闹钟模型 + 自适应弹窗 + 7 条回应语音**：移除冗余的「返回工作 / 通用提醒」分类与无用下拉项，所有参数所见即所得（`再次提醒` 与 `复核间隔` 填 `0` 即关闭）；未开抽查/复核时弹窗仅显示 `收到 / 延长…`，开启后显示 `我回来了 / 延长… / 结束`，7 套星小喵回应语音完整保留。
- **独立双音量控制（0%–100%）+ 免打扰静默启动**：在 Tab 1「音量设置」与 Tab 3「桌宠外观」分别调节 **哈基米语音音量** 与 **提示音效音量**，任一拖至 `0%` 可静音而不中断气泡文字；免打扰时段内启动、切主题与非忽略型休眠补响均保持静默。

### 4. 八接口 AI 大脑（下拉菜单）+ 四合一 TTS 语音 + 中 / 英 / 日三语控制台
- **八接口 LLM 下拉选择器**：原生支持 **Gemini**（`gemini-3.5-flash-lite`）、**DeepSeek**（`https://api.deepseek.com/v1` · `deepseek-chat` / `deepseek-reasoner`）、**Qwen**（`https://dashscope.aliyuncs.com/compatible-mode/v1` · `qwen-plus` / `qwen-turbo` / `qwen-max`）、**Kimi (月之暗面)**（`https://api.moonshot.cn/v1` · `kimi-k2`）、**MiniMax**（`https://api.minimax.io/v1` · `MiniMax-M4` / `MiniMax-M3.1-Flash`）、**智谱 GLM**（`https://open.bigmodel.cn/api/paas/v4` · `glm-4-flash` / `glm-4-plus`）、**OpenAI（兼容中转）** 与 **Claude**（Anthropic Messages API）；无 Key 时自动使用内置本地猫脑。
- **四合一 TTS 语音引擎**：支持 **Fish Audio**、**OpenAI TTS**、**Edge Neural TTS**（自动探测 `python3`，缺失 `edge-tts` 时静默回退）与 **macOS 原生 `AVSpeechSynthesizer`**（自动匹配 `zh-CN` / `en-US` / `ja-JP`）。
- **三语实时切换与原生滑块**：控制台界面、菜单栏、气泡、聊天条与语音识别支持 **简体中文 / English / 日本語** 实时切换；所有滑块采用原生 `CalmSliderNSView`，拖动时绝不连带移动窗口。

---

## 平台兼容性与启动方式（macOS vs Windows）

- **Windows 用户**：安装本插件后，**仅会启用 4 套 Antigravity 暗夜动态主题**；`HakimiPet.app` 是原生 macOS 程序，在 Windows 上**不会被启动，也不会对电脑造成任何影响**。
- **macOS 用户（14.0 Sonoma+）**：主题装入即生效；**桌宠需在首次安装时运行一次 `./scripts/install.sh`** 以完成本机编译、自检与 LaunchAgent 自启注册。注册后登录系统或打开 Antigravity 时桌宠即自动伴随运行（不会因仅切换主题而自动安装/启动二进制）。

---

## 角色人设说明与完全自定义角色指南

Tab 3「人设与台词」默认内置 **1 套基础人设「傲娇猫娘」**，与插件自带的 40 条离线语音 100% 匹配；点击右上角 **`+ 新建人设`** 即可创建**无限个自定义角色**（例如温柔学姐、元气同桌、冷静导师等），并在下拉框右侧随时重命名、删除（默认傲娇猫娘不可删）及永久保存各自的提示词——直接用自然语言编写性格即可，系统会自动补全表情动作标签。

如果你想把她改成**完全不同的角色（例如温柔学姐、元气同桌、冷静导师等）**，只需替换以下 3 层：
1. **人设与专属台词库（Tab 3）**：点击 **`+ 新建人设`**（新建后下方台词库自动初始化为空白 `0` 条，独立保存于 `pet/voices/personas/<id>/`，切回「傲娇猫娘」立即完整恢复默认 40 条语音；删除自定义人设会弹出二次确认并同步清理专属台词）。
2. **音色试听与绑定（Tab 2）**：在 Fish Audio 搜索喜欢的声音并把 **Model ID** 填入「音色 ID」（或选用 OpenAI TTS / Edge / 系统语音），点击 **「试听」** 确认满意后点保存；再回到 Tab 3 新增台词点 `▶` 即可按该音色合成专属语音。
3. **像素立绘（`pet/sprites/`）**：将 `pet/sprites/` 下对应形态的 PNG 序列替换为新角色透明背景像素图即可。

> [!IMPORTANT]
> **关于默认语音与英文 / 日文用户的自定义方式：**
> - 本项目内置的 **40 条离线演示语音包** 与默认人设提示词均为**简体中文**（基于 Hans 分享的 Fish Audio `星小喵` 音色制作）。
> - 切换右上角 **`中文 / EN / 日本語`** 后，所有界面、菜单栏、气泡、聊天条和语音识别语言（`zh-CN` / `en-US` / `ja-JP`）立即切换；如需让桌宠开口说英文或日文，只需在 Tab 3 改写系统提示词与台词后点击 **`▶`** 即可自动合成新语音。

---

## 快速开始（免编译下载 & 源码构建）

### 方式 A：macOS 免编译一键安装（推荐，无需终端和 Xcode）
适合不懂命令行的新手，包内已内置 **Apple Silicon (M1–M4) + Intel 通用二进制**（`macOS 14.0+`）：
1. [点击直接下载 **`Hakimi-CyberNight-v1.0.1-macOS-Universal.zip`**（15.3 MB）](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip)（也可前往 [GitHub Releases](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/latest) 查看历史版本）并双击解压。
2. 打开解压后的文件夹，**右键点击 `Install-Hakimi.command` → 打开**（如 macOS 提示未公证开发者，点「仍要打开」或在「系统设置 → 隐私与安全性」点「仍要打开」）。
3. 重启或刷新 Antigravity → 打开 **Plugins（插件）** → 选中 **哈基米赛博夜城（Hakimi Cyber Night）** → 点击任意主题上的 **Apply**。安装完成后可安全删除下载目录里的压缩包与解压文件夹。

### 方式 B：macOS 从源码构建（开发者）

#### 环境要求
- **macOS 14.0 (Sonoma) 或更高版本**（支持 Apple Silicon `arm64` 与 Intel `x86_64`）
- **Xcode Command Line Tools**（提供 `swiftc` 编译器）：
  ```bash
  xcode-select --install
  ```
- *可选*：若使用 `Edge Neural TTS`，需安装 Python 3 与 `edge-tts`（`pip3 install edge-tts`；未安装时会自动静默回退到 macOS 系统语音）。

#### 一键构建并安装
1. 克隆并运行安装脚本：
   ```bash
   git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git
   cd Hakimi-CyberNight

   # 自动链接到 Antigravity 插件目录、编译 HakimiPet.app、运行 42 项自检并注册 LaunchAgent
   ./scripts/install.sh
   ```
2. **在 Antigravity 中启用主题**：重启或刷新 Antigravity → 打开 **Plugins（插件）** → 选中 **哈基米赛博夜城（Hakimi Cyber Night）** → 点击任意一套主题预设（昭和晴/雨、九龙晴/雨）上的 **Apply** 即可生效。

### Windows 安装（仅启用 4 套暗夜主题）
Windows 无需运行 `.sh` 脚本，直接克隆到 Antigravity 插件目录后重启 Antigravity，并在 **Plugins → Hakimi Cyber Night** 中选择主题即可：
```powershell
git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git "%USERPROFILE%\.gemini\config\plugins\hakimi-cyber-night"
```

常用脚本选项：
```bash
# 仅从源码编译本机架构 HakimiPet.app
./scripts/build.sh

# 编译 Apple Silicon + Intel 通用二进制（Universal Binary）
HAKIMI_UNIVERSAL=1 ./scripts/build.sh

# 运行内置 42 项自检套件（穿透热区、悬停保持、原生滑块、双音量、免打扰、8 接口路由与安全校验）
./pet/HakimiPet.app/Contents/MacOS/HakimiPet --verify-v8

# 安装但不启用开机自启
./scripts/install.sh --no-launchagent

# 卸载 LaunchAgent（保留你的配置文件与 secrets.local.json）
./scripts/install.sh --uninstall
```

---

## API Key 配置与零 Key 离线模式

**无需任何 API Key 即可开箱使用！**
如需解锁大模型对话或云端拟人语音，请在控制台 **「接口与模型」** 填入密钥（仅保存在本机 `pet/config/secrets.local.json`，仅当前用户可读）：
- **Gemini**：[Google AI Studio](https://aistudio.google.com/apikey)（默认 `gemini-3.5-flash-lite`）
- **DeepSeek**：[DeepSeek 开放平台](https://platform.deepseek.com/)（默认 `https://api.deepseek.com/v1` · `deepseek-chat` / `deepseek-reasoner`）
- **Qwen**：[阿里云百炼 DashScope](https://bailian.console.aliyun.com/)（默认 `https://dashscope.aliyuncs.com/compatible-mode/v1` · `qwen-plus` / `qwen-turbo` / `qwen-max`）
- **Kimi (月之暗面)**：[Moonshot 开放平台](https://platform.moonshot.cn/)（默认 `https://api.moonshot.cn/v1` · `kimi-k2` / `moonshot-v1-8k`）
- **MiniMax**：[MiniMax 开放平台](https://platform.minimaxi.com/)（默认 `https://api.minimax.io/v1` · `MiniMax-M4` / `MiniMax-M3.1-Flash` / `MiniMax-M2.5`）
- **智谱 GLM**：[智谱开放平台](https://open.bigmodel.cn/)（默认 `https://open.bigmodel.cn/api/paas/v4` · `glm-4-flash` / `glm-4-plus`）
- **OpenAI / 兼容中转**：[OpenAI Platform](https://platform.openai.com/api-keys) 或任意 `http`/`https` OpenAI 兼容端点
- **Claude**：[Anthropic Console](https://console.anthropic.com/)
- **Fish Audio**：[Fish Audio](https://fish.audio/)

参考模板见 `pet/config/secrets.example.json`。

---

## 图文操作指南

### 第一步：桌宠交互与悬停语音聊天条
![桌宠交互与迷你聊天条红框指引](../docs/images/guide_01_pet_chat.png)
- **① 像素对话框**：同步展示当前主题、聊天回应、闹钟督促与台词文字。
- **② 像素本体热区**：鼠标悬停约 `0.1s` 自动弹出聊天条，移开自动收起；单击互动、拖动换位，透明空白处穿透至下层窗口。
- **③ 文字输入框**：直接输入消息与哈基米对话（无 API Key 时自动使用内置本地猫脑）。
- **④ 语音 / 发送 / 收起**：麦克风支持口语直接对话并语音回复，右侧为发送与收起按钮。

### 第二步：控制台首页 — 翻页钟、快捷倒计时与定时闹钟（Tab 1）
![闹钟主界面红框指引](../docs/images/guide_02_tab1_alarms.png)
- **① 三语实时切换**：一键在 `中文 / EN / 日本語` 之间切换界面、菜单与语音识别语言。
- **② 博朗翻页钟主卡**：实时显示倒计时、预计到点时间与进度条，右上角 `×` 取消。
- **③ 快捷倒计时**：一级预设卡片，支持 `+ 新建倒计时`、外置删除与一键 `▶ 开始` 立即开表。
- **④ 定时闹钟**：支持按星期重复与指定日期单次提醒，外置删除并可独立开关。

### 第三步：定时闹钟与统一 30 天提前提醒编辑器
![定时闹钟编辑器红框指引](../docs/images/guide_03_alarm_editor.png)
- **① 模式切换**：在「按星期重复」与「指定日期」之间切换。
- **② 日期与纯数字响铃时间**：设定单次日历日期或重复星期；小时 `0–23`、分钟 `0–59` 直接键盘输入（实时校验、越界标红）。
- **③ 提前提醒**：统一支持 `1 分钟 ～ 30 天`（分钟 / 小时 / 天直接数字输入）。
- **④ 再次提醒、抽查与免打扰**：`再次提醒` 支持 `0 = 关闭`；可独立开关 `延长上限`、`随机抽查`、`15 分钟后复查` 与 `忽略免打扰时段`。

### 第四步：八接口 AI 大脑与四合一语音引擎（Tab 2）
![接口与模型红框指引](../docs/images/guide_04_tab2_api.png)
- **① 服务商下拉菜单**：支持 Gemini / DeepSeek / Qwen / Kimi / MiniMax / 智谱 GLM / OpenAI / Claude 八大接口。
- **② 密钥、端点与模型**：填写 API Key（仅本机 `chmod 600` 隔离存储）、Base URL 与快捷模型标签。
- **③ 测试连接与保存**：实时探测延迟与连通性，确认后保存。
- **④ 语音引擎**：自由切换 Fish Audio / OpenAI TTS / Edge Neural / macOS 系统语音，并调节模型、音色 ID 与语速。

### 第五步：角色人设与台词语音管理（Tab 3）
![人设与台词红框指引](../docs/images/guide_05_tab3_persona.png)
- **① 角色人设与新增**：内置默认「傲娇猫娘」并支持 `+ 新建人设` 无限创建自定义角色（专属台词库完全隔离）。
- **② 提示词与保存**：编辑自然语言性格设定（演示截图已对默认提示词做平滑模糊处理），支持恢复默认与保存。
- **③ 台词分类与新增**：按「全部 / 问候 / 互动 / 闹钟」筛选，随时 `+ 新增台词`。
- **④ 台词列表与合成**：逐条编辑、删除或点 `▶` 试听/按当前音色重新合成，底部支持一键重合成已修改条目。

---

## macOS 权限与安全说明

- **麦克风与语音识别权限**：仅在点击聊天框 **麦克风按钮** 时按需申请，平时零录音、零监听。本地源码编译采用 ad-hoc 自签名，同一份构建允许一次后即长期记住；仅在升级并重新编译 `HakimiPet.app`（二进制签名哈希变化）后，macOS 才会重新确认一次。
- **Ad-hoc 签名与 Gatekeeper**：`./scripts/build.sh` 本地编译并自签名；如从其他设备拷贝导致隔离，可执行 `xattr -dr com.apple.quarantine pet/HakimiPet.app`。
- **安全防护机制**：所有自定义 Base URL 强制校验为 `http://` 或 `https://`，模型标识符与音频文件名均实施路径穿越校验。
- **零隐私分心检测**：仅通过 macOS 只读 API 读取系统空闲时长与前台应用 Bundle ID，不截屏、不记录键盘内容。

---

## 鸣谢与许可

- **语音模型致谢**：特别感谢 **Hans** 在 Fish Audio 制作并分享的 [**「星小喵」** 语音模型](https://fish.audio/m/c681a1f17b0c41beb5aebda74a945e1b/)，本项目内置的 40 条中文演示语音包及 Fish Audio 实时语音合成均基于该音色制作。
- **开源许可**：源代码、主题 JSON、构建脚本与文档基于 **[MIT License](../LICENSE)** 开源；内置像素贴图、壁纸与示例语音包为本项目演示素材，可自由替换。

## 更多文档

- 架构设计与状态机说明：[ARCHITECTURE.md](../ARCHITECTURE.md)
- Antigravity 技能说明：[skills/hakimi-pet/SKILL.md](../skills/hakimi-pet/SKILL.md)
- 参与贡献指南：[CONTRIBUTING.md](../CONTRIBUTING.md)
