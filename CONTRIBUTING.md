# Contributing to Hakimi Cyber Night

Thank you for your interest in improving **Hakimi Cyber Night**!

## Development Setup

1. Requirements: macOS 13+ (Apple Silicon or Intel) with Xcode Command Line Tools (`xcode-select --install`).
2. Build the companion desktop pet from source:
   ```bash
   ./scripts/build.sh
   ```
3. Run the built-in self-verification suite:
   ```bash
   ./pet/HakimiPet.app/Contents/MacOS/HakimiPet --verify-v8
   ```

## Security & Hygiene Rules

- **Never commit secrets**: API keys live exclusively in `pet/config/secrets.local.json` (`chmod 600`), which is gitignored. Never place keys in `chat.json`, `SKILL.md`, PR screenshots, or commit logs.
- **No personal paths or state**: Never hardcode `/Users/<name>` paths, personal bundle IDs, or personal `alarms.json` history. Use `$HOME`, relative repo paths, or `HAKIMI_BUNDLE_ID`.
- **No compiled binaries in PRs**: Keep `pet/HakimiPet.app/Contents/MacOS/HakimiPet` untracked; users build locally via `scripts/build.sh`.

## UI & Localization Guidelines

- Keep `pet/src/Localization.swift` synchronized across **all three languages** (`zh`, `en`, `ja`) — never hardcode user-facing copy directly in views or engines.
- Use SF Symbols (monochrome / semantic accent) in the Control Console and Menu Bar rather than raw UI emojis.
- Use `.contentShape(Rectangle())` on interactive buttons/rows so full hit targets respond cleanly.
- Preserve strict bounding-box click-through hit-testing (`HakimiPetView.isPointInteractive`) so transparent areas never block clicks on underlying macOS windows.

## Pull Request Checklist

- [ ] `./scripts/build.sh` compiles cleanly with zero errors.
- [ ] `./pet/HakimiPet.app/Contents/MacOS/HakimiPet --verify-v8` passes all checks.
- [ ] New user-facing text has `zh`, `en`, and `ja` translations in `Localization.swift`.
- [ ] No secrets, personal paths, `.DS_Store`, or runtime `alarms.json` state staged in git.
