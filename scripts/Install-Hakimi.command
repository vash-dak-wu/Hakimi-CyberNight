#!/usr/bin/env bash
set -euo pipefail

# Double-clickable zero-terminal macOS installer for Hakimi Cyber Night.
# Copies the plugin & pre-built Universal HakimiPet.app into ~/.gemini/config/plugins/hakimi-cyber-night
# while preserving any existing user configs, secrets, alarms, and custom personas.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [[ -f "${SCRIPT_DIR}/plugin.json" ]]; then
  SRC_ROOT="${SCRIPT_DIR}"
else
  SRC_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
fi

PLUGIN_DIR="${ANTIGRAVITY_PLUGIN_DIR:-${HOME}/.gemini/config/plugins/hakimi-cyber-night}"

pause_exit() {
  local code="${1:-0}"
  echo ""
  read -r -p "按回车键关闭窗口 / Press Enter to close... " _ || true
  exit "${code}"
}

echo "============================================================"
echo "  哈基米赛博夜城 · Hakimi Cyber Night 一键安装器 (macOS)"
echo "============================================================"
echo ""

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误：HakimiPet 仅支持 macOS 14.0+；Windows 用户只需复制主题文件到插件目录即可。" >&2
  echo "Error: HakimiPet requires macOS 14.0+. On Windows, copy this folder into your Antigravity plugins dir." >&2
  pause_exit 1
fi

HOST_MACOS="$(sw_vers -productVersion 2>/dev/null || echo "0.0")"
HOST_MAJOR="${HOST_MACOS%%.*}"
if [[ -z "${HOST_MAJOR}" || "${HOST_MAJOR}" -lt 14 ]]; then
  echo "错误：需要 macOS 14.0 (Sonoma) 或更高版本（当前检测到 macOS ${HOST_MACOS}）。" >&2
  pause_exit 1
fi

if [[ ! -f "${SRC_ROOT}/plugin.json" || ! -d "${SRC_ROOT}/pet" ]]; then
  echo "错误：未在当前目录找到完整的插件文件 (${SRC_ROOT})，请先完整解压压缩包。" >&2
  pause_exit 1
fi

echo "==> 正在安装到: ${PLUGIN_DIR}"
mkdir -p "${PLUGIN_DIR}"

if [[ "${SRC_ROOT}" != "${PLUGIN_DIR}" ]]; then
  rsync -a \
    --exclude='.git' \
    --exclude='.DS_Store' \
    --exclude='*.part' \
    --exclude='Install-Hakimi.command' \
    --exclude='pet/config/secrets.local.json' \
    --exclude='pet/config/chat.json' \
    --exclude='pet/config/alarms.json' \
    --exclude='pet/config/behaviors.json' \
    --exclude='pet/config/position.json' \
    --exclude='pet/config/nudge.json' \
    --exclude='pet/voices/personas/' \
    --exclude='pet/voices/alarm_cache/' \
    --exclude='pet/voices_edge_backup/' \
    "${SRC_ROOT}/" "${PLUGIN_DIR}/"
fi

chmod +x "${PLUGIN_DIR}/scripts/install.sh" "${PLUGIN_DIR}/scripts/build.sh" 2>/dev/null || true
if [[ -d "${PLUGIN_DIR}/pet/HakimiPet.app" ]]; then
  xattr -dr com.apple.quarantine "${PLUGIN_DIR}/pet/HakimiPet.app" 2>/dev/null || true
  chmod +x "${PLUGIN_DIR}/pet/HakimiPet.app/Contents/MacOS/HakimiPet" 2>/dev/null || true
fi

echo "==> 正在完成自检并启动哈基米桌宠..."
"${PLUGIN_DIR}/scripts/install.sh"

echo ""
echo "============================================================"
echo "  安装完成！ / Installation Complete!"
echo "============================================================"
echo "1. 哈基米桌宠已启动，以后开机也会自动陪伴运行。"
echo "2. 重启或刷新 Antigravity -> 打开 Plugins -> 选中 Hakimi Cyber Night -> 点击 Apply 应用主题。"
echo "3. 现在你可以安全删除下载目录里的压缩包和解压文件夹！"
echo ""
echo "1. HakimiPet is now running and registered to launch at login."
echo "2. Restart Antigravity -> Plugins -> Hakimi Cyber Night -> Apply a theme."
echo "3. You can safely delete the downloaded zip and extracted folder."
echo "============================================================"

pause_exit 0
