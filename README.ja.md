# ハキミ・サイバーナイト (Hakimi Cyber Night)

[简体中文](./.github/README.md) | [English](./README.en.md) | **日本語**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma%20(Apple%20Silicon%20%26%20Intel)-black.svg)](#クイックスタートソースからのビルド)
[![Swift Zero-Dep](https://img.shields.io/badge/Swift-Zero%20Dependencies-orange.svg)](./ARCHITECTURE.md)

**ハキミ・サイバーナイト (`hakimi-cyber-night`)** は、**Antigravity** 向けの **32-bit レトロサイバーパンク・ドット絵ダークテーマ（4 種）** と、**外部依存ゼロのネイティブ macOS 60fps ドット絵猫娘デスクトップペット (`HakimiPet.app`)** を組み合わせたプラグインです。

昭和／九龍ネオン夜景の落ち着いた雰囲気に、フリップ時計スマートアラーム、8 プロバイダ対応 AI ボイスチャット、音声／効果音の独立音量設定、3 言語対応コンソールを統合。**API キーなしでもそのまま利用できます。**

> ⬇️ **macOS ビルド済み直接ダウンロード（v1.0.1 · Apple Silicon & Intel ユニバーサル · 15.3 MB）**：[`Hakimi-CyberNight-v1.0.1-macOS-Universal.zip` を直接ダウンロード](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip)（解凍して `Install-Hakimi.command` を右クリック→開くだけ、ターミナル＆Xcode 不要｜[全リリース一覧](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases)）

---

## デモ紹介動画

https://github.com/user-attachments/assets/8abaaeae-3c4c-4c0b-844d-292478dac63a

> 🎬 **高画質オリジナル**：[`docs/hakimi_demo.mp4` をダウンロード](./docs/hakimi_demo.mp4)（1920×1080 1080p · 30fps · 32.5s · City Pop Lo-Fi BGM＆音声シーン同期済み、v1.3.8 画面対応・プロンプトぼかし済み）

---

## 多言語ボイス試聴デモ

インストール前に **中国語 / English / 日本語** の音声サンプルをそのまま試聴できます（3 本とも `Fish Audio s3-pro-free`＋Hans 氏の `星小喵` モデル `c681a1f17b0c41beb5aebda74a945e1b` で合成）：

| 言語 | 試聴ファイル | サンプル台詞 |
| :--- | :--- | :--- |
| 简体中文 | [試聴 `hakimi_demo_zh.mp3`](./docs/audio/hakimi_demo_zh.mp3) | 喂——人类，总算上线啦？才不是特意在这儿等你的呢……尾巴只是自动开机摇起来而已，快过来吧！✨ |
| English | [試聴 `hakimi_demo_en.mp3`](./docs/audio/hakimi_demo_en.mp3) | Hey there! Welcome back to Antigravity. I wasn't waiting for you or anything, my tail just started wagging on its own—come on, let's get some coding done! |
| 日本語 | [試聴 `hakimi_demo_ja.mp3`](./docs/audio/hakimi_demo_ja.mp3) | おかえりなさい！別にずっと待ってたわけじゃないんだからね、しっぽが勝手に揺れてるだけ！さあ、一緒にコードを書こうよ！ |

---

## 主な機能

### 1. 2 つの世界 × 4 種の 32-bit レトロ暗夜テーマ（全 OS 対応）
- **昭和夜城・晴 (`showa-clear`) / 雨 (`showa-rain`)**：深い藍紫の星空と温かみのある屋上シルエット。
- **九龍夜城・晴 (`kowloon-clear`) / 雨 (`kowloon-rain`)**：濃紺の雨夜と控えめなネオンサイン。
- **テーマの変更方法**：Antigravity で **Plugins（プラグイン）** を開き、**Hakimi Cyber Night** を選んでお好みのテーマプリセットに切り替えます。ペットとコンソールの配色は自動で背景テーマに同期されます。

### 2. ネイティブ macOS 60fps ドット絵ペット（11 ポーズ＋ホバーチャットバー＋透過判定）
- **11 種類の 60fps 関節アニメーション**：頬杖傾聴、手振り、横寝、3 チャンネルミニ TV、のぞき見、伸び、429 威嚇、丸まり睡眠、うるうる構って、ホットドリンク、ヘッドホン。
- **ホバーで自動表示するチャットバー**：通常時は非表示。ハキミ本体にカーソルを乗せると約 `0.1s` で入力欄とマイクが自動表示され、離すと約 `0.35s` で自動収納（入力中・録音中は維持）。ショートカットや常時表示設定は不要です。
- **精密クリックスルー**：キャラクター本体と表示中の吹き出し／ボタンのみ反応し、周囲の透明領域は 100% 背面へ透過します。
- **整理された右クリック／メニューバー**：`コンソールを開く` / `アラーム…` / `APIと音声…` / `ペルソナとセリフ…` → `クイックタイマー ▸`（選ぶと即開始） / `音声チャット` → ポーズ・サウンド・吸着・追従・表示切替 → 終了。

### 3. フリップ時計・クイックタイマー＆定時アラーム
- **クイックタイマー（トップレベルカード）**：`+ 新規タイマー`・外側の赤い削除ボタン・ワンクリック **`▶ 開始`** で即座にカウントダウン開始。
- **定時アラーム（曜日繰り返し／日付指定）**：独立マルチスイッチ、統一 **`1 分 ～ 30 日`** 事前通知、外側削除ボタン、**自動リマインダー停止** を搭載。
- **統一アラームモデル＋可変ポップアップ＋7 本の応答ボイス**：冗長な「作業に戻る／一般リマインダー」切替を廃止し、`再通知`／`確認間隔` は `0` でオフ。確認オフ時は 2 ボタン（`了解`／`延長…`）、オン時は 3 ボタン（`戻った`／`延長…`／`終了`）に自動切替。
- **音声／効果音の独立音量（0%〜100%）＋おやすみ静音起動**：音声と効果音を個別に調整でき、`0%` にすると吹き出しを残したまま静音化。おやすみ時間中は起動あいさつやテーマ切替通知も鳴りません。

### 4. 8 プロバイダ LLM ドロップダウン＋4-in-1 TTS＋3 言語コンソール
- **8 プロバイダ対応 LLM（ドロップダウン選択）**：**Gemini**（`gemini-3.5-flash-lite`）、**DeepSeek**（`https://api.deepseek.com/v1`）、**Qwen**（`https://dashscope.aliyuncs.com/compatible-mode/v1`）、**Kimi (Moonshot)**（`https://api.moonshot.cn/v1` · `kimi-k2`）、**MiniMax**（`https://api.minimax.io/v1` · `MiniMax-M4`）、**Zhipu GLM**（`https://open.bigmodel.cn/api/paas/v4` · `glm-4-flash`）、**OpenAI（互換含む）**、**Claude** ＋キー不要のローカル応答。
- **4-in-1 TTS**：**Fish Audio**・**OpenAI TTS**・**Edge Neural TTS**・**macOS `AVSpeechSynthesizer`**。
- **ネイティブスライダー**：`CalmSliderNSView` により、スライダーをドラッグしてもコンソールウィンドウごと動きません。

---

## 動作環境と起動方式（macOS / Windows）

- **Windows ユーザー**：本プラグインを導入しても **4 種の Antigravity テーマのみ適用**されます。`HakimiPet.app` は macOS ネイティブバイナリのため Windows 上では **起動せず、PC に一切影響を与えません**。
- **macOS ユーザー（14.0 Sonoma 以降）**：テーマは即反映されます。デスクトップペットは初回のみ `./scripts/install.sh` を実行してビルド・自己検証・LaunchAgent 登録を済ませると、以後 Antigravity やログイン時に自動で伴走起動します。

---

## ペルソナ切替とキャラクター全体のカスタマイズ

Tab 3「ペルソナ」には、同梱 40 本のオフライン音声と 1:1 で一致する **既定ペルソナ 1 種類（ツンデレ）** のみを用意しています。右上の **`+ ペルソナ追加`** から**カスタムペルソナを無制限に新規作成**（例：優しい先輩・勉強仲間・落ち着いたメンター）でき、名前変更・削除（既定ペルソナは削除不可）・保存も自由に行えます。`[mood:...]` タグを書かず自然な文章で設定可能です。

別のキャラクター（例：優しい先輩・勉強仲間・落ち着いたメンター等）へ作り変えたい場合は次の 3 層を差し替えます：
1. **性格と専用セリフ庫（Tab 3）**：**`+ ペルソナ追加`** で新規作成すると、専用セリフ庫は **`0` 件の空白** から始まります（`pet/voices/personas/<id>/` に分離保存）。ツンデレに戻せば既定 40 本がそのまま復元され、削除時は確認ダイアログが表示されます。
2. **声色の試聴と設定（Tab 2）**：Fish Audio で見つけたボイスの **Model ID** を入力（または OpenAI TTS / Edge / システム音声を選択）し、**「試聴」** で声色を確認して保存。Tab 3 でセリフを追加し **`▶`** で合成できます。
3. **ドット絵（`pet/sprites/`）**：透過 PNG スプライト一式を差し替え。

> [!IMPORTANT]
> 同梱の **40 本のオフライン音声** と既定プロンプトは中国語（簡体字・Hans 氏の Fish Audio `星小喵` モデル）です。右上の **`中文 / EN / 日本語`** を切り替えると全 UI・吹き出し・音声認識（`ja-JP`）が切り替わり、Tab 3 でセリフを日本語化して `▶` を押せば日本語音声が自動合成されます。

---

## クイックスタート（ビルド済み配布版／ソースからのビルド）

### 方法 A：macOS ビルド済みワンクリック版（推奨・ターミナル＆Xcode 不要）
**Apple Silicon (M1〜M4)＋Intel ユニバーサルバイナリ**同梱（`macOS 14.0+`）：
1. [**`Hakimi-CyberNight-v1.0.1-macOS-Universal.zip` を直接ダウンロード**（15.3 MB）](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/download/v1.0.1/Hakimi-CyberNight-v1.0.1-macOS-Universal.zip)（または [GitHub Releases](https://github.com/vash-dak-wu/Hakimi-CyberNight/releases/latest)）して解凍します。
2. **`Install-Hakimi.command` を右クリック →「開く」**（Gatekeeper の警告が出た場合は「開く」、または「システム設定 → プライバシーとセキュリティ」から許可してください）。
3. Antigravity を再起動／更新 → **Plugins（プラグイン）** → **Hakimi Cyber Night** → テーマの **Apply** をクリックします。完了後、ダウンロードフォルダ内の zip と解凍フォルダは削除して構いません。

### 方法 B：macOS ソースからのビルド（開発者向け）
1. クローンしてインストールスクリプトを実行：
   ```bash
   git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git
   cd Hakimi-CyberNight

   # Antigravity 連携、HakimiPet.app ビルド、42 項目の自己検証、LaunchAgent 登録を実行
   ./scripts/install.sh
   ```
2. **Antigravity でテーマを有効化**：Antigravity を再起動／更新 → **Plugins（プラグイン）** を開く → **Hakimi Cyber Night** を選択 → お好みのテーマ（昭和晴／雨・九龍晴／雨）で **Apply** をクリックします。

### Windows（4 種の暗夜テーマのみ）
Windows では `.sh` スクリプト不要です。プラグインフォルダへ直接クローンして Antigravity を再起動し、**Plugins → Hakimi Cyber Night** からテーマを適用してください：
```powershell
git clone https://github.com/vash-dak-wu/Hakimi-CyberNight.git "%USERPROFILE%\.gemini\config\plugins\hakimi-cyber-night"
```

> *macOS 権限について：ローカルビルドは ad-hoc 署名（`Signature=adhoc`）のため、マイク・音声認識の許可は同一バイナリであれば永続的に保持されます。アップグレード等で `HakimiPet.app` を再ビルドした場合のみ（CDHash 変更により）一度だけ再確認が表示されます。*

```bash
./scripts/build.sh
HAKIMI_UNIVERSAL=1 ./scripts/build.sh
./pet/HakimiPet.app/Contents/MacOS/HakimiPet --verify-v8
```

---

## API キー設定とオフライン利用

**API キー未設定でもそのまま利用可能**です。クラウド LLM や高品質音声を使う場合は、コンソール **「APIと音声」** へ入力してください（`pet/config/secrets.local.json` に本人のみ読み取り可で保存）：
- **Gemini**: [Google AI Studio](https://aistudio.google.com/apikey)
- **DeepSeek**: [DeepSeek Platform](https://platform.deepseek.com/)（`https://api.deepseek.com/v1`）
- **Qwen**: [Alibaba Cloud DashScope](https://bailian.console.aliyun.com/)（`https://dashscope.aliyuncs.com/compatible-mode/v1`）
- **Kimi (Moonshot)**: [Moonshot Platform](https://platform.moonshot.cn/)（`https://api.moonshot.cn/v1`）
- **MiniMax**: [MiniMax Platform](https://platform.minimax.io/)（`https://api.minimax.io/v1`）
- **Zhipu GLM**: [Zhipu Open Platform](https://open.bigmodel.cn/)（`https://open.bigmodel.cn/api/paas/v4`）
- **OpenAI / 互換 API**: [OpenAI Platform](https://platform.openai.com/api-keys)
- **Claude**: [Anthropic Console](https://console.anthropic.com/)
- **Fish Audio**: [Fish Audio](https://fish.audio/)

テンプレート：`pet/config/secrets.example.json`。

---

## ビジュアル操作ガイド

### ステップ 1：デスクトップペットとホバー音声チャットバー
![デスクトップペットとミニチャットバー](./docs/images/guide_01_pet_chat.png)
- **① 吹き出し**：テーマ表示、チャット応答、アラーム通知、セリフテキストを同期表示。
- **② 本体判定枠**：ホバー（約 `0.1s`）でチャットバー表示・離すと収納。クリックで反応、ドラッグで移動、透明領域は背面へ透過。
- **③ テキスト入力欄**：メッセージ送信（API キー未設定時はローカル応答）。
- **④ マイク／送信／閉じる**：音声会話、送信、チャットバー収納。

### ステップ 2：コンソールホーム — フリップ時計・クイックタイマー・定時アラーム（Tab 1）
![アラームタブ](./docs/images/guide_02_tab1_alarms.png)
- **① 3 言語切替**：`中文 / EN / 日本語` を即時切替（UI・メニュー・音声認識に連動）。
- **② フリップ時計**：残り時間・予定時刻・プログレスバー表示、右上 `×` でキャンセル。
- **③ クイックタイマー**：`+ 新規タイマー`・外側削除・ワンクリック `▶ 開始` に対応。
- **④ 定時アラーム**：曜日繰り返し・日付指定に対応し、外側削除と個別オン／オフが可能。

### ステップ 3：定時アラーム・統一 30 日事前通知エディタ
![定時アラームエディタ](./docs/images/guide_03_alarm_editor.png)
- **① モード切替**：「曜日繰り返し」と「日付指定」を切替。
- **② 日付と数値直接入力の時刻**：対象日／曜日を選び、時 `0–23`・分 `0–59` を直接入力（リアルタイム検証付き）。
- **③ 事前通知**：`1 分〜30 日` を数値で直接入力（分／時間／日）。
- **④ 再通知・確認・おやすみ設定**：再通知間隔（`0 = オフ`）、延長上限（無制限可）、ランダム確認／15 分後再確認、おやすみ無視を設定。

### ステップ 4：8 プロバイダ LLM と 4-in-1 TTS エンジン（Tab 2）
![API・音声タブ](./docs/images/guide_04_tab2_api.png)
- **① プロバイダ選択**：Gemini / DeepSeek / Qwen / Kimi / MiniMax / Zhipu GLM / OpenAI / Claude をドロップダウンで選択。
- **② キー・URL・モデル**：API キーはローカル（`chmod 600`）に分離保存し、Base URL やモデルタグを設定。
- **③ 接続テストと保存**：疎通・レイテンシを確認して保存。
- **④ 音声エンジン**：Fish Audio / OpenAI TTS / Edge Neural / macOS 音声を切替し、モデル・ボイス ID・話速を調整。

### ステップ 5：ペルソナと専用セリフ音声管理（Tab 3）
![ペルソナ・セリフタブ](./docs/images/guide_05_tab3_persona.png)
- **① ペルソナ選択・追加**：既定「ツンデレ猫娘」に加え、`+ 新規ペルソナ` で専用セリフ庫付きキャラを無制限作成。
- **② プロンプトと保存**：自然言語で性格を記述（既定プロンプトはぼかし処理済み）。復元・保存に対応。
- **③ カテゴリと追加**：すべて／あいさつ／インタラクション／アラームで絞り込み、`+ セリフ追加` が可能。
- **④ リストと一括合成**：編集・削除・`▶` 試聴／再合成、下部ボタンで変更済みを一括再合成。

---

## 謝辞とライセンス

- **音声モデル**：Fish Audio にて [**「星小喵」** 音声モデル](https://fish.audio/m/c681a1f17b0c41beb5aebda74a945e1b/)を公開されている **Hans** 様に深く感謝いたします。
- **ライセンス**：ソースコード・テーマ・スクリプト・ドキュメントは **[MIT License](./LICENSE)** で公開しています。同梱のスプライト・壁紙・デモ音声は自由に差し替え可能です。

## 関連ドキュメント

- アーキテクチャ：[ARCHITECTURE.md](./ARCHITECTURE.md)
- スキル定義：[skills/hakimi-pet/SKILL.md](./skills/hakimi-pet/SKILL.md)
- コントリビューション：[CONTRIBUTING.md](./CONTRIBUTING.md)
