import AppKit
import SwiftUI

// MARK: - Snooze Popover State & Calm Neutral Theme

@MainActor
private final class SnoozePopoverState: ObservableObject {
    @Published var alarmId: String = ""
    @Published var maxSnoozeMinutes: Int = 15
    @Published var palette: CyberBubblePalette = .showaClear
    @Published var mode: String = "sunny"
    @Published var world: String = "showa"
    @Published var language: AppLanguage = .zh
    @Published var inputText: String = ""
    @Published var validationError: String? = nil
    @Published var refusedMinutes: Int? = nil

    var isRefused: Bool { refusedMinutes != nil }

    var quickOptions: [Int] {
        let defaults = [5, 10, 15]
        if maxSnoozeMinutes == 0 || maxSnoozeMinutes >= 15 { return defaults }
        let filtered = defaults.filter { $0 <= maxSnoozeMinutes }
        if filtered.isEmpty { return [max(1, maxSnoozeMinutes)] }
        if !filtered.contains(maxSnoozeMinutes) { return (filtered + [maxSnoozeMinutes]).sorted() }
        return filtered
    }
}

private struct SnoozeMinimalTheme {
    let surface: Color
    let elevated: Color
    let hairline: Color
    let primaryText: Color
    let secondaryText: Color
    let tertiaryText: Color
    let accent: Color
    let danger: Color

    init(palette: CyberBubblePalette, mode: String, world: String) {
        // Calm neutral dark charcoal (#111216) with barely-there ~4% theme tint
        let r = Double(palette.bg.redComponent) * 0.08 + (17.0 / 255.0) * 0.92
        let g = Double(palette.bg.greenComponent) * 0.08 + (18.0 / 255.0) * 0.92
        let b = Double(palette.bg.blueComponent) * 0.08 + (22.0 / 255.0) * 0.92
        self.surface = Color(red: r, green: g, blue: b)
        self.elevated = Color.white.opacity(0.045)
        self.hairline = Color.white.opacity(0.09)
        self.primaryText = Color(red: 242/255, green: 243/255, blue: 245/255)
        self.secondaryText = Color(red: 161/255, green: 166/255, blue: 176/255)
        self.tertiaryText = Color(red: 115/255, green: 120/255, blue: 130/255)
        // Single calm accent resolved cleanly from mode/world (zero localized string matching!)
        if world == "kowloon" {
            self.accent = mode == "rainy"
                ? Color(red: 103/255, green: 169/255, blue: 196/255)
                : Color(red: 95/255, green: 179/255, blue: 161/255)
        } else {
            self.accent = mode == "rainy"
                ? Color(red: 111/255, green: 168/255, blue: 220/255)
                : Color(red: 139/255, green: 156/255, blue: 246/255)
        }
        self.danger = Color(red: 217/255, green: 107/255, blue: 120/255)
    }
}

// MARK: - Minimalist Snooze Popover View (280x116 Normal / 280x156 Refused)

private struct SnoozePopoverRootView: View {
    @ObservedObject var state: SnoozePopoverState
    let onSubmitMinutes: (Int) -> Void
    let onReturnNow: () -> Void
    let onCancel: () -> Void

    @FocusState private var inputFocused: Bool

    private var theme: SnoozeMinimalTheme {
        SnoozeMinimalTheme(palette: state.palette, mode: state.mode, world: state.world)
    }
    private var lang: AppLanguage { state.language }

    var body: some View {
        VStack(alignment: .leading, spacing: state.isRefused ? 12 : 10) {
            // Header — zero emojis, crisp monochrome typography
            HStack(spacing: 6) {
                Text(state.isRefused ? L10n.snoozeRefuseTitle(state.maxSnoozeMinutes, lang) : L10n.snoozeTitle(lang))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(state.isRefused ? theme.danger : theme.primaryText)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if !state.isRefused {
                    Text(L10n.snoozeCap(state.maxSnoozeMinutes, lang))
                        .font(.system(size: 10.5))
                        .foregroundStyle(theme.tertiaryText)
                }

                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(theme.tertiaryText)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if let refusedMin = state.refusedMinutes {
                refusalBody(requested: refusedMin)
            } else {
                normalBody
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .frame(width: 280, height: state.isRefused ? 156 : 116)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(theme.surface.opacity(0.97))
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    state.isRefused ? theme.danger.opacity(0.72) : Color.white.opacity(0.11),
                    lineWidth: state.isRefused ? 1.1 : 0.8
                )
        )
        .preferredColorScheme(.dark)
        .onAppear {
            if !state.isRefused {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    inputFocused = true
                }
            }
        }
    }

    private var normalBody: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                ForEach(state.quickOptions, id: \.self) { mins in
                    Button {
                        onSubmitMinutes(mins)
                    } label: {
                        Text("+\(L10n.minutesCompact(mins, lang))")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(theme.primaryText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5.5)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(theme.elevated)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(theme.hairline, lineWidth: 0.7)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 7) {
                HStack(spacing: 4) {
                    TextField(L10n.snoozePlaceholder(lang), text: $state.inputText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.primaryText)
                        .focused($inputFocused)
                        .onSubmit { submitFreeInput() }
                        .onChange(of: state.inputText) { _, _ in
                            if state.validationError != nil { state.validationError = nil }
                        }

                    if let err = state.validationError {
                        Text(err)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(theme.danger)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.black.opacity(0.28))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(
                            state.validationError != nil ? theme.danger.opacity(0.8) : theme.hairline,
                            lineWidth: 0.7
                        )
                )

                Button(action: submitFreeInput) {
                    Text(L10n.snoozeSubmit(lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color(red: 14/255, green: 15/255, blue: 20/255))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5.5)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(theme.accent)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func refusalBody(requested: Int) -> some View {
        let cap = state.maxSnoozeMinutes
        return VStack(alignment: .leading, spacing: 14) {
            Text(L10n.snoozeRefuseDetail(requested, cap, lang))
                .font(.system(size: 12))
                .foregroundStyle(theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Button {
                    onSubmitMinutes(cap)
                } label: {
                    Text(L10n.snoozeUseCap(cap, lang))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color(red: 20/255, green: 12/255, blue: 14/255))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(theme.danger)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button(action: onReturnNow) {
                    Text(L10n.snoozeReturnNow(lang))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(theme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(theme.elevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 0.7)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func submitFreeInput() {
        let trimmed = state.inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let minutes = parseDurationMinutes(trimmed), minutes > 0 else {
            state.validationError = L10n.snoozeInvalid(lang)
            return
        }
        state.validationError = nil
        onSubmitMinutes(minutes)
    }
}

// MARK: - AppKit Controller (FocusableCyberPanel + windowDidResignKey Auto-Dismiss)

@MainActor
final class SnoozePopoverController: NSObject, NSWindowDelegate {
    var onConfirmSnooze: ((String, Int) -> Void)?
    var onRefuseOverCap: ((String, Int, Int) -> Void)?
    var onReturnNow: ((String) -> Void)?
    var onDismissed: (() -> Void)?

    private let state = SnoozePopoverState()
    private var panel: FocusableCyberPanel?
    private var anchorRect: NSRect = .zero
    private var escMonitor: Any?
    private var isClosingProgrammatically = false

    private let panelWidth: CGFloat = 280
    private let normalHeight: CGFloat = 116
    private let refusedHeight: CGFloat = 156

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func show(
        alarmId: String,
        maxSnoozeMinutes: Int,
        anchorRect: NSRect,
        palette: CyberBubblePalette,
        language: AppLanguage = .zh,
        mode: String = "sunny",
        world: String = "showa"
    ) {
        let clampedCap = maxSnoozeMinutes == 0 ? 0 : max(1, maxSnoozeMinutes)
        self.anchorRect = anchorRect
        state.alarmId = alarmId
        state.maxSnoozeMinutes = clampedCap
        state.palette = palette
        state.mode = mode
        state.world = world
        state.language = language
        state.inputText = ""
        state.validationError = nil
        state.refusedMinutes = nil

        let targetPanel = ensurePanel()
        let frame = computeFrame(height: normalHeight, anchor: anchorRect)
        targetPanel.setFrame(frame, display: true)

        installEscMonitor()
        NSApp.activate(ignoringOtherApps: true)
        targetPanel.makeKeyAndOrderFront(nil)
    }

    func hide() {
        removeEscMonitor()
        guard let targetPanel = panel, targetPanel.isVisible else { return }
        isClosingProgrammatically = true
        targetPanel.orderOut(nil)
        isClosingProgrammatically = false
        onDismissed?()
    }

    /// Offline 2x Retina preview renderer for QA inspection (normal or over-cap refusal state).
    func renderPreview(
        to path: String,
        maxSnoozeMinutes: Int = 15,
        refusedOverCap: Int? = nil,
        palette: CyberBubblePalette = .showaClear,
        language: AppLanguage = .zh,
        mode: String = "sunny",
        world: String = "showa"
    ) {
        let previewState = SnoozePopoverState()
        previewState.alarmId = "preview-alarm"
        previewState.maxSnoozeMinutes = maxSnoozeMinutes == 0 ? 0 : max(1, maxSnoozeMinutes)
        previewState.palette = palette
        previewState.mode = mode
        previewState.world = world
        previewState.language = language
        previewState.refusedMinutes = refusedOverCap

        let height: CGFloat = refusedOverCap != nil ? refusedHeight : normalHeight
        let size = NSSize(width: panelWidth, height: height)
        let hosting = NSHostingView(rootView: SnoozePopoverRootView(
            state: previewState,
            onSubmitMinutes: { _ in },
            onReturnNow: {},
            onCancel: {}
        ))
        hosting.frame = NSRect(origin: .zero, size: size)

        let offscreen = NSWindow(
            contentRect: NSRect(x: -5000, y: -5000, width: size.width, height: size.height),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        offscreen.isOpaque = false
        offscreen.backgroundColor = .clear
        offscreen.contentView = hosting
        offscreen.layoutIfNeeded()
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.08))

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * 2),
            pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            offscreen.close()
            return
        }
        rep.size = size
        hosting.cacheDisplay(in: hosting.bounds, to: rep)

        if let png = rep.representation(using: .png, properties: [:]) {
            let url = URL(fileURLWithPath: path)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? png.write(to: url, options: .atomic)
        }
        offscreen.close()
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        guard !isClosingProgrammatically else { return }
        hide()
    }

    // MARK: - Private

    private func ensurePanel() -> FocusableCyberPanel {
        if let existing = panel { return existing }

        let hosting = NSHostingView(rootView: SnoozePopoverRootView(
            state: state,
            onSubmitMinutes: { [weak self] minutes in
                self?.handleMinutesSubmitted(minutes)
            },
            onReturnNow: { [weak self] in
                guard let self = self else { return }
                let id = self.state.alarmId
                self.hide()
                self.onReturnNow?(id)
            },
            onCancel: { [weak self] in
                self?.hide()
            }
        ))
        hosting.frame = NSRect(x: 0, y: 0, width: panelWidth, height: normalHeight)

        let newPanel = FocusableCyberPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: normalHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.isFloatingPanel = true
        newPanel.level = .popUpMenu
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true
        newPanel.hidesOnDeactivate = false
        newPanel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        newPanel.contentView = hosting
        newPanel.delegate = self

        panel = newPanel
        return newPanel
    }

    private func handleMinutesSubmitted(_ minutes: Int) {
        let cap = state.maxSnoozeMinutes
        let alarmId = state.alarmId

        if cap > 0 && minutes > cap {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                state.refusedMinutes = minutes
            }
            if let targetPanel = panel {
                let newFrame = computeFrame(height: refusedHeight, anchor: anchorRect)
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.20
                    ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    targetPanel.animator().setFrame(newFrame, display: true)
                }
            }
            onRefuseOverCap?(alarmId, minutes, cap)
            return
        }

        let safeMinutes = cap == 0 ? max(1, min(minutes, 720)) : max(1, min(minutes, cap))
        hide()
        onConfirmSnooze?(alarmId, safeMinutes)
    }

    private func computeFrame(height: CGFloat, anchor: NSRect) -> NSRect {
        let screen = NSScreen.screens.first(where: { $0.frame.intersects(anchor) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var x = anchor.midX - panelWidth * 0.5
        var y = anchor.maxY + 8
        if y + height > visible.maxY - 8 {
            y = anchor.minY - height - 8
        }
        x = max(visible.minX + 8, min(x, visible.maxX - panelWidth - 8))
        y = max(visible.minY + 8, min(y, visible.maxY - height - 8))
        return NSRect(x: round(x), y: round(y), width: panelWidth, height: height)
    }

    private func installEscMonitor() {
        removeEscMonitor()
        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isVisible else { return event }
            if event.keyCode == 53 { // Escape
                self.hide()
                return nil
            }
            return event
        }
    }

    private func removeEscMonitor() {
        if let monitor = escMonitor {
            NSEvent.removeMonitor(monitor)
            escMonitor = nil
        }
    }
}
