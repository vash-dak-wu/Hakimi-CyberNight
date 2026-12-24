#!/usr/bin/env bash
set -euo pipefail

# Install (or uninstall) Hakimi Cyber Night for Antigravity + macOS LaunchAgent (macOS 14.0+).
# Usage:
#   ./scripts/install.sh                  # Use pre-built binary if present (else build), bootstrap configs, register & start LaunchAgent
#   ./scripts/install.sh --rebuild        # Force rebuilding HakimiPet.app from Swift source
#   ./scripts/install.sh --no-launchagent # Install & bootstrap configs without auto-start LaunchAgent
#   ./scripts/install.sh --uninstall      # Stop and remove LaunchAgent (keeps your configs & secrets safe)
#
# Environment overrides:
#   HAKIMI_BUNDLE_ID        LaunchAgent & app bundle ID (default: io.github.hakimi-cyber-night.pet)
#   ANTIGRAVITY_PLUGIN_DIR  Target plugin path (default: $HOME/.gemini/config/plugins/hakimi-cyber-night)

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="${ANTIGRAVITY_PLUGIN_DIR:-${HOME}/.gemini/config/plugins/hakimi-cyber-night}"
BUNDLE_ID="${HAKIMI_BUNDLE_ID:-io.github.hakimi-cyber-night.pet}"
LAUNCH_AGENTS_DIR="${HOME}/Library/LaunchAgents"
PLIST_DEST="${LAUNCH_AGENTS_DIR}/${BUNDLE_ID}.plist"
PLIST_TEMPLATE="${ROOT_DIR}/scripts/com.hakimi.pet.plist.template"
LOG_DIR="${HOME}/Library/Logs/HakimiPet"

NO_LAUNCHAGENT=0
UNINSTALL=0
REBUILD=0

for arg in "$@"; do
  case "${arg}" in
    --no-launchagent) NO_LAUNCHAGENT=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --rebuild) REBUILD=1 ;;
    -h|--help)
      sed -n '3,12p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: ${arg}" >&2
      exit 1
      ;;
  esac
done

UID_NUM="$(id -u)"

if [[ "${UNINSTALL}" -eq 1 ]]; then
  echo "==> Uninstalling LaunchAgent (${BUNDLE_ID})..."
  launchctl bootout "gui/${UID_NUM}" "${PLIST_DEST}" 2>/dev/null || true
  rm -f "${PLIST_DEST}"
  echo "==> LaunchAgent removed. Your configs and secrets.local.json were NOT deleted."
  exit 0
fi

# 1. Link plugin directory into Antigravity plugins folder if cloned elsewhere
if [[ "${ROOT_DIR}" != "${PLUGIN_DIR}" ]]; then
  mkdir -p "$(dirname "${PLUGIN_DIR}")"
  if [[ -L "${PLUGIN_DIR}" ]]; then
    ln -sfn "${ROOT_DIR}" "${PLUGIN_DIR}"
    echo "==> Updated Antigravity plugin symlink: ${PLUGIN_DIR} -> ${ROOT_DIR}"
  elif [[ -e "${PLUGIN_DIR}" ]]; then
    echo "==> Note: ${PLUGIN_DIR} already exists as a directory; installing in place from ${ROOT_DIR}."
  else
    ln -s "${ROOT_DIR}" "${PLUGIN_DIR}"
    echo "==> Linked plugin into Antigravity: ${PLUGIN_DIR} -> ${ROOT_DIR}"
  fi
fi

# 2. Use pre-built HakimiPet.app if present (Release download), otherwise compile natively
APP_EXEC="${ROOT_DIR}/pet/HakimiPet.app/Contents/MacOS/HakimiPet"
if [[ "${REBUILD}" -eq 0 && -x "${APP_EXEC}" ]]; then
  echo "==> Using pre-built HakimiPet.app at ${ROOT_DIR}/pet/HakimiPet.app"
  xattr -dr com.apple.quarantine "${ROOT_DIR}/pet/HakimiPet.app" 2>/dev/null || true
else
  "${ROOT_DIR}/scripts/build.sh"
fi

# 3. Bootstrap non-destructive runtime configs from examples if missing
CONFIG_DIR="${ROOT_DIR}/pet/config"
if [[ ! -f "${CONFIG_DIR}/alarms.json" && -f "${CONFIG_DIR}/alarms.example.json" ]]; then
  cp "${CONFIG_DIR}/alarms.example.json" "${CONFIG_DIR}/alarms.json"
  echo "==> Initialized ${CONFIG_DIR}/alarms.json from alarms.example.json"
fi
if [[ ! -f "${CONFIG_DIR}/chat.json" && -f "${CONFIG_DIR}/chat.example.json" ]]; then
  cp "${CONFIG_DIR}/chat.example.json" "${CONFIG_DIR}/chat.json"
  echo "==> Initialized ${CONFIG_DIR}/chat.json from chat.example.json"
fi
if [[ ! -f "${CONFIG_DIR}/behaviors.json" && -f "${CONFIG_DIR}/behaviors.example.json" ]]; then
  cp "${CONFIG_DIR}/behaviors.example.json" "${CONFIG_DIR}/behaviors.json"
  echo "==> Initialized ${CONFIG_DIR}/behaviors.json from behaviors.example.json"
fi

if [[ -f "${CONFIG_DIR}/secrets.local.json" ]]; then
  chmod 600 "${CONFIG_DIR}/secrets.local.json"
fi

# 4. Run built-in self-verification
echo "==> Running self-verification (--verify-v8)..."
"${APP_EXEC}" --verify-v8

# 5. Optionally register & launch macOS LaunchAgent
if [[ "${NO_LAUNCHAGENT}" -eq 1 ]]; then
  echo "==> Installed without LaunchAgent. Launch manually via:"
  echo "    open \"${ROOT_DIR}/pet/HakimiPet.app\""
  exit 0
fi

mkdir -p "${LAUNCH_AGENTS_DIR}" "${LOG_DIR}"

if [[ ! -f "${PLIST_TEMPLATE}" ]]; then
  echo "Error: LaunchAgent template missing: ${PLIST_TEMPLATE}" >&2
  exit 1
fi

echo "==> Installing LaunchAgent: ${PLIST_DEST}"
# Safe XML/literal substitution (avoids sed '&' / '|' metacharacter hazards in user paths!)
if command -v python3 >/dev/null 2>&1; then
  python3 - "${PLIST_TEMPLATE}" "${PLIST_DEST}" "${BUNDLE_ID}" "${APP_EXEC}" "${LOG_DIR}" <<'PY'
import html, sys
tpl_path, dst_path, bundle_id, app_exec, log_dir = sys.argv[1:6]
with open(tpl_path, "r", encoding="utf-8") as f:
    text = f.read()
text = (
    text.replace("__BUNDLE_ID__", html.escape(bundle_id))
        .replace("__APP_EXEC__", html.escape(app_exec))
        .replace("__LOG_DIR__", html.escape(log_dir))
)
with open(dst_path, "w", encoding="utf-8") as f:
    f.write(text)
PY
else
  esc() { printf '%s' "$1" | sed -e 's/[&|\\]/\\&/g'; }
  sed \
    -e "s|__BUNDLE_ID__|$(esc "${BUNDLE_ID}")|g" \
    -e "s|__APP_EXEC__|$(esc "${APP_EXEC}")|g" \
    -e "s|__LOG_DIR__|$(esc "${LOG_DIR}")|g" \
    "${PLIST_TEMPLATE}" > "${PLIST_DEST}"
fi

launchctl bootout "gui/${UID_NUM}" "${PLIST_DEST}" 2>/dev/null || true
launchctl bootstrap "gui/${UID_NUM}" "${PLIST_DEST}"
launchctl kickstart -k "gui/${UID_NUM}/${BUNDLE_ID}" 2>/dev/null || true

echo "==> Hakimi Cyber Night is installed and running!"
echo "    Restart or switch themes in Antigravity to enjoy the 4 retro night presets."
echo "    Right-click Hakimi or click the menu bar icon to open the Control Console."
