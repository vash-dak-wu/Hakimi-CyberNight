import AppKit
import SwiftUI

// MARK: - Hakimi v1.0 Minimalist Control Console (520 x 690)
// Braun / Linear / Raycast calm dark charcoal minimalism.
// ZERO emojis in UI chrome, 1 calm muted accent, split-flap Flip-Clock Hero,
// 4-column plain spec strip, proper clickable Settings card, hover InfoHintView (!),
// 100% full-box hit targets (.contentShape(Rectangle()) everywhere), and collapsible 3-row Tab 3.

@MainActor
private final class ConsoleClock: ObservableObject {
    @Published var now: Date = Date()
    @Published var selectedTab: Int = 0
    @Published var previewHintKey: String? = nil
    private var timer: Timer?

    func start() {
        guard timer == nil else { return }
        now = Date()
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.now = Date()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Calm Design System

struct CalmTheme {
    let surface: Color
    let card: Color
    let field: Color
    let hairline: Color
    let primary: Color
    let secondary: Color
    let tertiary: Color
    let disabled: Color
    let accent: Color
    let accentInk: Color
    let danger: Color

    static func resolve(mode: String, world: String) -> CalmTheme {
        let p = CyberBubblePalette.resolve(mode: mode, world: world, isHiss: false, isNudge: false)
        let r = Double(p.bg.redComponent) * 0.08 + (17.0 / 255.0) * 0.92
        let g = Double(p.bg.greenComponent) * 0.08 + (18.0 / 255.0) * 0.92
        let b = Double(p.bg.blueComponent) * 0.08 + (22.0 / 255.0) * 0.92

        let accentColor: Color
        if world == "kowloon" {
            accentColor = mode == "rainy"
                ? Color(red: 103/255, green: 169/255, blue: 196/255)
                : Color(red: 95/255, green: 179/255, blue: 161/255)
        } else {
            accentColor = mode == "rainy"
                ? Color(red: 111/255, green: 168/255, blue: 220/255)
                : Color(red: 139/255, green: 156/255, blue: 246/255)
        }

        return CalmTheme(
            surface: Color(red: r, green: g, blue: b),
            card: Color.white.opacity(0.036),
            field: Color.black.opacity(0.28),
            hairline: Color.white.opacity(0.08),
            primary: Color(red: 242/255, green: 243/255, blue: 245/255),
            secondary: Color(red: 161/255, green: 166/255, blue: 176/255),
            tertiary: Color(red: 115/255, green: 120/255, blue: 130/255),
            disabled: Color(red: 78/255, green: 82/255, blue: 90/255),
            accent: accentColor,
            accentInk: Color(red: 13/255, green: 14/255, blue: 18/255),
            danger: Color(red: 217/255, green: 107/255, blue: 120/255)
        )
    }
}

// MARK: - Reusable Hover Info Hint (!)

private struct InfoHintBubbleCard: View {
    let text: String
    let theme: CalmTheme

    var body: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(theme.primary.opacity(0.92))
            .lineSpacing(2.5)
            .multilineTextAlignment(.leading)
            .frame(width: 224, alignment: .leading)
            .fixedSize(horizontal: true, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(red: 28/255, green: 30/255, blue: 38/255))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.white.opacity(0.15), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.50), radius: 12, x: 0, y: 5)
    }
}

private struct InfoHintView: View {
    let text: String
    let theme: CalmTheme
    var forceShow: Bool = false
    var popUpward: Bool = false
    var alignTrailing: Bool = false

    @State private var isHovered = false

    var body: some View {
        Image(systemName: "exclamationmark.circle")
            .font(.system(size: 11.2, weight: .regular))
            .foregroundStyle((isHovered || forceShow) ? theme.primary.opacity(0.88) : Color.white.opacity(0.35))
            .frame(width: 15, height: 15)
            .contentShape(Rectangle())
            .onHover { hovering in
                isHovered = hovering
            }
            .help(text)
            .popover(isPresented: $isHovered, arrowEdge: popUpward ? .top : .bottom) {
                InfoHintBubbleCard(text: text, theme: theme)
                    .padding(1)
            }
            .overlay(alignment: overlayAlignment) {
                if forceShow {
                    InfoHintBubbleCard(text: text, theme: theme)
                        .offset(x: alignTrailing ? 16 : -12, y: popUpward ? -26 : 36)
                        .allowsHitTesting(false)
                }
            }
            .zIndex(forceShow ? 80 : 0)
    }

    private var overlayAlignment: Alignment {
        if popUpward {
            return alignTrailing ? .bottomTrailing : .bottomLeading
        }
        return alignTrailing ? .topTrailing : .topLeading
    }
}

// MARK: - Minimal Shared Components (100% Full-Box Hit Targets!)

private struct CalmCard<Content: View>: View {
    let theme: CalmTheme
    var padding: CGFloat = 14
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(theme.hairline, lineWidth: 0.8)
            )
    }
}

private struct CalmTextField: View {
    let placeholder: String
    @Binding var text: String
    let theme: CalmTheme
    var monospaced: Bool = false

    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(.system(size: 12, design: monospaced ? .monospaced : .default))
            .foregroundStyle(theme.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(theme.field)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(theme.hairline, lineWidth: 0.7)
            )
    }
}

private struct CalmSegmented<T: Equatable>: View {
    let items: [(T, String)]
    @Binding var selection: T
    let theme: CalmTheme
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                let isActive = item.0 == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        selection = item.0
                    }
                } label: {
                    Text(item.1)
                        .font(.system(size: compact ? 10.5 : 11.5, weight: isActive ? .semibold : .regular))
                        .foregroundStyle(isActive ? theme.primary : theme.secondary)
                        .lineLimit(1)
                        .padding(.horizontal, compact ? 9 : 6)
                        .padding(.vertical, compact ? 4 : 5.5)
                        .frame(maxWidth: compact ? nil : .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isActive ? Color.white.opacity(0.11) : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.black.opacity(0.28))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(theme.hairline, lineWidth: 0.7)
        )
    }
}

final class CalmSliderNSView: NSView {
    var value: Double = 0
    var range: ClosedRange<Double> = 0...1
    var step: Double? = nil
    var isEnabled: Bool = true
    var accentColor: NSColor = NSColor(calibratedRed: 139/255, green: 156/255, blue: 246/255, alpha: 1.0)
    var knobColor: NSColor = NSColor(calibratedRed: 242/255, green: 243/255, blue: 245/255, alpha: 1.0)
    var onChange: ((Double) -> Void)?

    override var mouseDownCanMoveWindow: Bool { false }

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: 16)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    static func computeValue(fraction: CGFloat, range: ClosedRange<Double>, step: Double?) -> Double {
        let clampedFrac = max(0.0, min(1.0, Double(fraction)))
        let span = max(0.0001, range.upperBound - range.lowerBound)
        var next = range.lowerBound + clampedFrac * span
        if let s = step, s > 0 {
            next = (next / s).rounded() * s
        }
        return max(range.lowerBound, min(range.upperBound, next))
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let w = max(1, bounds.width)
        let midY = bounds.midY
        let knob: CGFloat = 12
        let trackH: CGFloat = 3
        let span = max(0.0001, range.upperBound - range.lowerBound)
        let frac = CGFloat(max(0.0, min(1.0, (value - range.lowerBound) / span)))
        let x = frac * max(0, w - knob)

        let trackRect = NSRect(x: 0, y: midY - trackH * 0.5, width: w, height: trackH)
        let trackPath = NSBezierPath(roundedRect: trackRect, xRadius: trackH * 0.5, yRadius: trackH * 0.5)
        NSColor(white: 1.0, alpha: 0.12).setFill()
        trackPath.fill()

        let fillW = max(trackH, x + knob * 0.5)
        let fillRect = NSRect(x: 0, y: midY - trackH * 0.5, width: min(w, fillW), height: trackH)
        let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: trackH * 0.5, yRadius: trackH * 0.5)
        accentColor.setFill()
        fillPath.fill()

        let knobRect = NSRect(x: x, y: midY - knob * 0.5, width: knob, height: knob)
        let knobPath = NSBezierPath(ovalIn: knobRect)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.shadowBlurRadius = 2.0
        shadow.shadowOffset = NSSize(width: 0, height: -1.0)
        shadow.set()
        knobColor.setFill()
        knobPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        updateValue(for: event)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled else { return }
        updateValue(for: event)
    }

    override func mouseUp(with event: NSEvent) {
        guard isEnabled else { return }
        updateValue(for: event)
    }

    private func updateValue(for event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        let knob: CGFloat = 12
        let usable = max(1, bounds.width - knob)
        let frac = (pt.x - knob * 0.5) / usable
        let next = Self.computeValue(fraction: frac, range: range, step: step)
        if abs(next - value) > 1e-9 {
            value = next
            needsDisplay = true
            onChange?(next)
        } else {
            value = next
            needsDisplay = true
        }
    }
}

private struct CalmSliderRepresentable: NSViewRepresentable {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?
    let theme: CalmTheme
    let isEnabled: Bool

    func makeNSView(context: Context) -> CalmSliderNSView {
        let view = CalmSliderNSView(frame: NSRect(x: 0, y: 0, width: 120, height: 16))
        configure(view)
        return view
    }

    func updateNSView(_ nsView: CalmSliderNSView, context: Context) {
        configure(nsView)
    }

    private func configure(_ view: CalmSliderNSView) {
        let accent = NSColor(theme.accent)
        let knob = NSColor(theme.primary)
        let valueChanged = abs(view.value - value) > 1e-9
        let rangeChanged = view.range != range
        let enabledChanged = view.isEnabled != isEnabled
        let colorChanged = view.accentColor != accent || view.knobColor != knob
        view.value = value
        view.range = range
        view.step = step
        view.isEnabled = isEnabled
        view.accentColor = accent
        view.knobColor = knob
        view.onChange = { [valueBinding = $value] next in
            valueBinding.wrappedValue = next
        }
        if valueChanged || rangeChanged || enabledChanged || colorChanged {
            view.needsDisplay = true
        }
    }
}

private struct CalmSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    let theme: CalmTheme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        CalmSliderRepresentable(
            value: $value,
            range: range,
            step: step,
            theme: theme,
            isEnabled: isEnabled
        )
        .frame(height: 16)
    }
}

private struct CalmSwitch: View {
    let isOn: Bool
    let theme: CalmTheme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? theme.accent : Color.white.opacity(0.14))
                    .frame(width: 28, height: 16)
                Circle()
                    .fill(Color.white)
                    .frame(width: 12, height: 12)
                    .padding(2)
            }
            .padding(2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.16), value: isOn)
    }
}

private struct CalmPrimaryButton: View {
    let title: String
    let theme: CalmTheme
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(disabled ? theme.disabled : theme.accentInk)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 6.5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(disabled ? Color.white.opacity(0.06) : theme.accent)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

private struct CalmOutlineButton: View {
    let title: String
    let theme: CalmTheme
    var tint: Color? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.8, weight: .medium))
                .foregroundStyle(tint ?? theme.primary)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(tint?.opacity(0.45) ?? theme.hairline, lineWidth: 0.8)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Braun / Split-Flap Mechanical Flip-Clock Tile

private struct FlipDigitTile: View {
    let text: String
    let theme: CalmTheme
    var isDimmed: Bool = false
    var isUrgent: Bool = false
    var compact: Bool = false

    private var tileW: CGFloat { compact ? 64 : 84 }
    private var tileH: CGFloat { compact ? 60 : 72 }
    private var fontSize: CGFloat { compact ? 34 : 44 }

    var body: some View {
        ZStack {
            // Two-tone split-flap housing
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [
                        Color(red: 36/255, green: 39/255, blue: 48/255),
                        Color(red: 28/255, green: 30/255, blue: 38/255)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                LinearGradient(
                    colors: [
                        Color(red: 24/255, green: 26/255, blue: 33/255),
                        Color(red: 19/255, green: 21/255, blue: 27/255)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            // Crisp tabular numeral
            Text(text)
                .font(.system(size: fontSize, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(isUrgent ? theme.danger : (isDimmed ? theme.tertiary.opacity(0.48) : theme.primary))
                .offset(y: -0.5)

            // Center mechanical split seam + micro lip highlight
            VStack(spacing: 0) {
                Rectangle()
                    .fill(Color.black.opacity(0.62))
                    .frame(height: 1.0)
                Rectangle()
                    .fill(Color.white.opacity(0.055))
                    .frame(height: 0.5)
            }

            // Tiny side hinge notches
            HStack {
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.black.opacity(0.68))
                    .frame(width: 2.5, height: 6)
                Spacer()
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.black.opacity(0.68))
                    .frame(width: 2.5, height: 6)
            }
        }
        .frame(width: tileW, height: tileH)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            isUrgent ? theme.danger.opacity(0.55) : Color.white.opacity(0.11),
                            Color.black.opacity(0.35)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.85
                )
        )
        .shadow(color: Color.black.opacity(0.42), radius: 8, x: 0, y: 4)
    }
}

private struct FlipColon: View {
    let color: Color
    var body: some View {
        VStack(spacing: 9) {
            Circle().fill(color).frame(width: 4.5, height: 4.5)
            Circle().fill(color).frame(width: 4.5, height: 4.5)
        }
        .padding(.horizontal, 4)
    }
}

private struct AlarmProgressRail: View {
    let progress: Double
    let preReminderMarker: Double?
    let theme: CalmTheme
    var isUrgent: Bool = false

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let clamped = max(0, min(1, progress))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 3)
                if clamped > 0 {
                    Capsule()
                        .fill(isUrgent ? theme.danger : theme.accent)
                        .frame(width: max(3, w * clamped), height: 3)
                }
                if let m = preReminderMarker, m > 0.04, m < 0.96 {
                    Capsule()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 1.5, height: 7)
                        .offset(x: w * m - 0.75)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .frame(height: 8)
    }
}

private func splitFlapParts(_ interval: TimeInterval) -> (hours: String?, main: String, sec: String) {
    let total = max(0, Int(ceil(interval)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 {
        return (String(format: "%02d", h), String(format: "%02d", m), String(format: "%02d", s))
    }
    return (nil, String(format: "%02d", m), String(format: "%02d", s))
}

private func formatCountdown(_ interval: TimeInterval) -> String {
    let total = max(0, Int(ceil(interval)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
    return String(format: "%02d:%02d", m, s)
}

private func formatHHMM(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return f.string(from: date)
}

// MARK: - Root Console View (520 x 640)

private struct ControlConsoleRootView: View {
    @ObservedObject var bridge: ConsoleBridge
    @ObservedObject var clock: ConsoleClock
    let onClose: () -> Void
    var consoleHeight: CGFloat = 690
    var initialShowAdvanced: Bool = false

    /// Ephemeral secret reveal buffer — strictly local `@State`, wiped on tab switch / save / hide / disappear!
    @State private var revealedSecrets: [String: String] = [:]

    private var theme: CalmTheme {
        CalmTheme.resolve(mode: bridge.currentMode, world: bridge.currentWorld)
    }

    private var lang: AppLanguage { bridge.language }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            Rectangle()
                .fill(theme.hairline)
                .frame(height: 0.8)

            Group {
                switch clock.selectedTab {
                case 0:
                    CalmAlarmsTabView(bridge: bridge, clock: clock, theme: theme, lang: lang)
                case 1:
                    CalmAPITabView(bridge: bridge, clock: clock, theme: theme, lang: lang, revealedSecrets: $revealedSecrets, initialShowAdvanced: initialShowAdvanced)
                default:
                    CalmPersonaTabView(bridge: bridge, clock: clock, theme: theme, lang: lang)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            Rectangle()
                .fill(theme.hairline)
                .frame(height: 0.8)
                .zIndex(9)

            bottomTabBar
                .zIndex(10)
        }
        .frame(width: 520, height: consoleHeight)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.11), lineWidth: 0.8)
        )
        .preferredColorScheme(.dark)
        .onChange(of: clock.selectedTab) { _, _ in
            revealedSecrets.removeAll()
        }
        .onChange(of: bridge.isConsoleVisible) { _, visible in
            if !visible { revealedSecrets.removeAll() }
        }
        .onDisappear {
            revealedSecrets.removeAll()
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            Text(L10n.appTitle(lang))
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(theme.primary)

            Spacer()

            CalmSegmented(
                items: [(.zh, "中文"), (.en, "EN"), (.ja, "日本語")],
                selection: Binding(
                    get: { bridge.language },
                    set: { next in
                        bridge.language = next
                        bridge.onSetLanguage(next)
                    }
                ),
                theme: theme,
                compact: true
            )

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L10n.closeHelp(lang))
        }
        .padding(.horizontal, 20)
        .frame(height: 48)
    }

    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            tabItem(index: 0, symbol: "alarm", title: L10n.tabAlarms(lang))
            tabItem(index: 1, symbol: "network", title: L10n.tabAPI(lang))
            tabItem(index: 2, symbol: "person.text.rectangle", title: L10n.tabPersona(lang))
        }
        .frame(height: 52)
        .background(theme.surface.overlay(Color.black.opacity(0.22)))
        .clipped()
    }

    private func tabItem(index: Int, symbol: String, title: String) -> some View {
        let active = clock.selectedTab == index
        return Button {
            withAnimation(.easeInOut(duration: 0.14)) {
                clock.selectedTab = index
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: active ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 11.5, weight: active ? .semibold : .regular))
            }
            .foregroundStyle(active ? theme.primary : theme.tertiary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) {
                if active {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(theme.accent)
                        .frame(width: 44, height: 2)
                        .padding(.bottom, 6)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tab 1: Alarms (Flip-Clock Hero, Quick Alarms + 4-Col Spec Strip, Proper Settings Card)

private struct CalmAlarmsTabView: View {
    @ObservedObject var bridge: ConsoleBridge
    @ObservedObject var clock: ConsoleClock
    let theme: CalmTheme
    let lang: AppLanguage

    @State private var editingMode: AlarmModePreset? = nil
    @State private var editingScheduledRule: ScheduledAlarmRule? = nil
    @State private var showSoundSheet = false
    @State private var showQuietSheet = false
    @State private var showHistorySheet = false

    private var activeMode: AlarmModePreset? {
        bridge.alarmModes.first(where: { $0.id == bridge.activeModeId }) ?? bridge.alarmModes.first
    }

    private var heroAlarm: AlarmRecord? {
        bridge.activeAlarms.first
    }

    private var secondaryAlarms: [AlarmRecord] {
        Array(bridge.activeAlarms.dropFirst())
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 11) {
                if bridge.isStage3Looping {
                    ringingBanner
                }

                flipClockHeroSection

                if !secondaryAlarms.isEmpty {
                    upcomingListSection
                }

                quickTimersSection
                    .zIndex(clock.previewHintKey == "quick_timers" ? 90 : 2)

                scheduledAlarmsSection
                    .zIndex(clock.previewHintKey == "scheduled_alarms" ? 80 : 1)

                settingsCardSection
                    .zIndex(clock.previewHintKey == "mute_ag_quit" ? 80 : 0)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .sheet(item: $editingScheduledRule) { rule in
            ScheduledAlarmEditorSheet(
                initialRule: rule,
                isExisting: bridge.scheduledRules.contains(where: { $0.id == rule.id }),
                theme: theme,
                lang: lang,
                onSave: { updated in
                    bridge.onSaveScheduledRule(updated)
                    editingScheduledRule = nil
                },
                onDelete: { id in
                    bridge.onDeleteScheduledRule(id)
                    editingScheduledRule = nil
                },
                onCancel: { editingScheduledRule = nil }
            )
        }
        .sheet(item: $editingMode) { mode in
            ModeEditorSheet(
                initialMode: mode,
                allModes: bridge.alarmModes,
                isExisting: bridge.alarmModes.contains(where: { $0.id == mode.id }),
                canDelete: bridge.alarmModes.count > 1,
                theme: theme,
                lang: lang,
                onSelectDefault: { _ in },
                onSave: { updated in
                    bridge.onSaveMode(updated)
                    bridge.onSelectMode(updated.id)
                    editingMode = nil
                },
                onDuplicate: { id in
                    bridge.onDuplicateMode(id)
                    editingMode = nil
                },
                onDelete: { id in
                    bridge.onDeleteMode(id)
                    editingMode = nil
                },
                onTestRing: { id in
                    bridge.onTestModeRing(id)
                },
                onCancel: { editingMode = nil }
            )
        }
        .sheet(isPresented: $showSoundSheet) {
            SoundSettingsSheet(
                bridge: bridge,
                theme: theme,
                lang: lang,
                onClose: { showSoundSheet = false }
            )
        }
        .sheet(isPresented: $showQuietSheet) {
            QuietHoursSheet(
                currentHours: bridge.quietHours,
                theme: theme,
                lang: lang,
                onSave: { hours in
                    bridge.onUpdateQuietHours(hours)
                    showQuietSheet = false
                },
                onCancel: { showQuietSheet = false }
            )
        }
        .sheet(isPresented: $showHistorySheet) {
            HistorySheet(
                entries: bridge.recentHistory,
                theme: theme,
                lang: lang,
                onClose: { showHistorySheet = false }
            )
        }
    }

    private var ringingBanner: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.ringingTitle(lang))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.danger)
                Text(bridge.stage3LoopingLabel ?? activeMode.map { L10n.modeDisplayName($0, lang: lang) } ?? "")
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.primary.opacity(0.85))
                    .lineLimit(1)
            }
            Spacer()
            Button {
                bridge.onStopAllRinging()
            } label: {
                Text(L10n.stopRinging(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color(red: 20/255, green: 12/255, blue: 14/255))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.danger))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(theme.danger.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.danger.opacity(0.50), lineWidth: 0.9))
    }

    @ViewBuilder
    private var flipClockHeroSection: some View {
        if let alarm = heroAlarm {
            let targetDate = nextTargetDate(for: alarm)
            let remaining = alarm.status == .ringing ? 0 : max(0, targetDate.timeIntervalSince(clock.now))
            let parts = splitFlapParts(remaining)
            let isUrgent = alarm.status == .ringing || alarm.status == .verifyingStage3
            let statusText = L10n.alarmStatusLabel(
                alarm.status,
                stage3Min: alarm.stage3VerifyMin,
                lastSnoozeMin: alarm.lastSnoozeMinutes,
                lang: lang
            )
            let totalDuration = max(60, targetDate.timeIntervalSince(alarm.createdAt))
            let elapsed = max(0, clock.now.timeIntervalSince(alarm.createdAt))
            let progress = alarm.status == .ringing ? 1.0 : min(1.0, elapsed / totalDuration)
            let preMarker: Double? = {
                guard alarm.preReminderEnabled && alarm.preReminderMinutes > 0 && !alarm.preReminderFired else { return nil }
                let preOffset = Double(alarm.preReminderMinutes * 60)
                return max(0, min(1, (totalDuration - preOffset) / totalDuration))
            }()

            CalmCard(theme: theme, padding: 13) {
                VStack(spacing: 11) {
                    // Header: title + quiet due meta + minimal xmark cancel ONLY (no I'm Back / Extend!)
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(alarm.label)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(theme.primary)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                Text(L10n.alarmDueAt(formatHHMM(targetDate), lang))
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.tertiary)
                                Text("·")
                                    .foregroundStyle(theme.disabled)
                                Text(statusText ?? L10n.alarmStepProgress(max(1, min(alarm.escalationStep, max(1, alarm.maxFollowUps))), max(1, alarm.maxFollowUps), lang))
                                    .font(.system(size: 11))
                                    .foregroundStyle(isUrgent ? theme.danger : theme.secondary)
                            }
                        }

                        Spacer(minLength: 8)

                        Text(L10n.activeAlarmCountBadge(bridge.activeAlarms.count, lang))
                            .font(.system(size: 10.2, weight: .medium))
                            .foregroundStyle(isUrgent ? theme.danger : theme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill((isUrgent ? theme.danger : theme.accent).opacity(0.14))
                            )
                            .lineLimit(1)

                        Button {
                            bridge.onDeleteAlarm(alarm.id)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(theme.tertiary)
                                .frame(width: 24, height: 24)
                                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.04)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(L10n.cancel(lang))
                    }

                    // Braun / Split-Flap Mechanical Flip-Clock Digits
                    HStack(spacing: 4) {
                        Spacer()
                        if let hrs = parts.hours {
                            FlipDigitTile(text: hrs, theme: theme, isUrgent: isUrgent, compact: true)
                            FlipColon(color: isUrgent ? theme.danger.opacity(0.8) : theme.tertiary)
                            FlipDigitTile(text: parts.main, theme: theme, isUrgent: isUrgent, compact: true)
                            FlipColon(color: isUrgent ? theme.danger.opacity(0.8) : theme.tertiary)
                            FlipDigitTile(text: parts.sec, theme: theme, isUrgent: isUrgent, compact: true)
                        } else {
                            FlipDigitTile(text: parts.main, theme: theme, isUrgent: isUrgent)
                            FlipColon(color: isUrgent ? theme.danger.opacity(0.8) : theme.tertiary)
                            FlipDigitTile(text: parts.sec, theme: theme, isUrgent: isUrgent)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 2)

                    // Sleek ultra-thin progress light rail
                    AlarmProgressRail(
                        progress: progress,
                        preReminderMarker: preMarker,
                        theme: theme,
                        isUrgent: isUrgent
                    )
                }
            }
        } else {
            // Refined empty state with dimmed [00] : [00] split-flap tiles
            CalmCard(theme: theme, padding: 18) {
                VStack(spacing: 14) {
                    HStack(spacing: 4) {
                        Spacer()
                        FlipDigitTile(text: "00", theme: theme, isDimmed: true)
                        FlipColon(color: theme.disabled)
                        FlipDigitTile(text: "00", theme: theme, isDimmed: true)
                        Spacer()
                    }
                    if let next = bridge.nextScheduledPreview {
                        let stamp = next.isSpecificDate ? formatDateHHMM(next.fireDate, lang) : formatWeekdayHHMM(next.fireDate, lang)
                        Text(L10n.nextScheduledSummary(weekdayTime: stamp, label: next.label, lang))
                            .font(.system(size: 11.8))
                            .foregroundStyle(theme.secondary)
                            .lineLimit(1)
                    } else {
                        Text(L10n.emptyAlarmCompactHint(lang))
                            .font(.system(size: 11.8))
                            .foregroundStyle(theme.tertiary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var quickTimersSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Text(L10n.quickTimersSection(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                InfoHintView(
                    text: L10n.hintQuickTimers(lang),
                    theme: theme,
                    forceShow: clock.previewHintKey == "quick_timers"
                )
                Spacer()
                Button {
                    editingMode = makeDraftMode()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 9.8, weight: .semibold))
                        Text(L10n.newQuickTimer(lang))
                            .font(.system(size: 11.2, weight: .medium))
                    }
                    .foregroundStyle(theme.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.accent.opacity(0.12)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            CalmCard(theme: theme, padding: 0) {
                if bridge.alarmModes.isEmpty {
                    Text(L10n.emptyQuickTimers(lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(bridge.alarmModes.enumerated()), id: \.element.id) { idx, mode in
                            HStack(spacing: 12) {
                                Button {
                                    editingMode = mode
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                                            Text("\(mode.defaultDurationMin)m")
                                                .font(.system(size: 16.5, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(theme.primary)
                                            Text(L10n.modeDisplayName(mode, lang: lang))
                                                .font(.system(size: 12.2, weight: .medium))
                                                .foregroundStyle(theme.primary.opacity(0.92))
                                                .lineLimit(1)
                                        }
                                        Text(L10n.quickTimerRuleMeta(mode, lang))
                                            .font(.system(size: 10.6))
                                            .foregroundStyle(theme.tertiary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                let canDeletePreset = bridge.alarmModes.count > 1
                                HStack(spacing: 6) {
                                    Button {
                                        bridge.onDeleteMode(mode.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(theme.danger)
                                            .frame(width: 28, height: 25)
                                            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.danger.opacity(0.12)))
                                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(theme.danger.opacity(0.32), lineWidth: 0.7))
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!canDeletePreset)
                                    .opacity(canDeletePreset ? 1.0 : 0.32)
                                    .help(L10n.delete(lang))

                                    Button {
                                        bridge.onStartQuickTimerPreset(mode.id)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 8.6, weight: .semibold))
                                            Text(L10n.startTimerButton(lang))
                                                .font(.system(size: 11.2, weight: .semibold))
                                        }
                                        .foregroundStyle(theme.accent)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.accent.opacity(0.14)))
                                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(theme.accent.opacity(0.32), lineWidth: 0.7))
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)

                            if idx < bridge.alarmModes.count - 1 {
                                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)
                            }
                        }
                    }
                }
            }
        }
    }

    private var scheduledAlarmsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Text(L10n.scheduledAlarmsSection(lang))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                InfoHintView(
                    text: L10n.hintScheduledAlarms(lang),
                    theme: theme,
                    forceShow: clock.previewHintKey == "scheduled_alarms"
                )
                Spacer()
                Button {
                    editingScheduledRule = makeDraftScheduledRule()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 9.8, weight: .semibold))
                        Text(L10n.newScheduledAlarm(lang))
                            .font(.system(size: 11.2, weight: .medium))
                    }
                    .foregroundStyle(theme.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.accent.opacity(0.12)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            CalmCard(theme: theme, padding: 0) {
                if bridge.scheduledRules.isEmpty {
                    Text(L10n.emptyScheduledAlarms(lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(bridge.scheduledRules.enumerated()), id: \.element.id) { idx, rule in
                            HStack(spacing: 12) {
                                Button {
                                    editingScheduledRule = rule
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                                            Text(rule.timeHHMM)
                                                .font(.system(size: 17, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(rule.enabled ? theme.primary : theme.tertiary)
                                            Text(L10n.starterRuleLabel(id: rule.id, fallback: rule.label, lang))
                                                .font(.system(size: 12.2, weight: .medium))
                                                .foregroundStyle(rule.enabled ? theme.primary.opacity(0.92) : theme.tertiary)
                                                .lineLimit(1)
                                        }
                                        HStack(spacing: 6) {
                                            let dayBadge: String = {
                                                if let ymd = rule.specificDateYMD, !ymd.isEmpty {
                                                    return L10n.specificDateBadge(ymd, lang)
                                                }
                                                return L10n.weekdaySummary(rule.weekdays, lang)
                                            }()
                                            Text(dayBadge)
                                                .font(.system(size: 10.8, weight: rule.enabled ? .medium : .regular))
                                                .foregroundStyle(rule.enabled ? theme.accent : theme.disabled)
                                            Text("·")
                                                .foregroundStyle(theme.disabled)
                                            Text(L10n.scheduledRuleMeta(rule, lang))
                                                .font(.system(size: 10.6))
                                                .foregroundStyle(rule.enabled ? theme.tertiary : theme.disabled)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                HStack(spacing: 8) {
                                    Button {
                                        bridge.onDeleteScheduledRule(rule.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(theme.danger)
                                            .frame(width: 28, height: 25)
                                            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.danger.opacity(0.12)))
                                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(theme.danger.opacity(0.32), lineWidth: 0.7))
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .help(L10n.delete(lang))

                                    CalmSwitch(isOn: rule.enabled, theme: theme) {
                                        bridge.onToggleScheduledRule(rule.id, !rule.enabled)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8.5)

                            if idx < bridge.scheduledRules.count - 1 {
                                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)
                            }
                        }
                    }
                }
            }
        }
    }

    private var specDivider: some View {
        Rectangle()
            .fill(theme.hairline)
            .frame(width: 0.7, height: 28)
    }

    private func specCell(label: String, value: String, hint: String?, hintKey: String?, alignTrailing: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Text(label)
                    .font(.system(size: 10.2))
                    .foregroundStyle(theme.tertiary)
                    .lineLimit(1)
                if let h = hint {
                    InfoHintView(
                        text: h,
                        theme: theme,
                        forceShow: hintKey != nil && clock.previewHintKey == hintKey,
                        alignTrailing: alignTrailing
                    )
                }
            }
            Text(value)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(theme.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var upcomingListSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.alarmUpcoming(lang))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(theme.secondary)

            CalmCard(theme: theme, padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(secondaryAlarms.enumerated()), id: \.element.id) { idx, alarm in
                        let target = nextTargetDate(for: alarm)
                        let rem = target.timeIntervalSince(clock.now)
                        let status = L10n.alarmStatusLabel(
                            alarm.status,
                            stage3Min: alarm.stage3VerifyMin,
                            lastSnoozeMin: alarm.lastSnoozeMinutes,
                            lang: lang
                        )

                        // Status + countdown + minimal xmark cancel ONLY (no I'm Back / Extend!)
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(alarm.label)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(theme.primary)
                                    .lineLimit(1)
                                Text(status ?? L10n.alarmDueAt(formatHHMM(target), lang))
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(theme.tertiary)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 6)

                            Text(alarm.status == .ringing ? "00:00" : formatCountdown(rem))
                                .font(.system(size: 13.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(theme.secondary)

                            Button {
                                bridge.onDeleteAlarm(alarm.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9.5, weight: .medium))
                                    .foregroundStyle(theme.tertiary)
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help(L10n.cancel(lang))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)

                        if idx < secondaryAlarms.count - 1 {
                            Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)
                        }
                    }
                }
            }
        }
    }

    // Proper Clickable Settings Card
    private var settingsCardSection: some View {
        CalmCard(theme: theme, padding: 0) {
            VStack(spacing: 0) {
                // Row 0: Sound Volume (Dual Voice + SFX 0%-100%)
                Button {
                    showSoundSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Text(L10n.settingsSoundVolume(lang))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.primary)
                        Spacer()
                        Text(L10n.soundVolumeSummary(
                            enabled: bridge.soundEnabled,
                            voicePct: Int(round(bridge.voiceVolume * 100)),
                            sfxPct: Int(round(bridge.sfxVolume * 100)),
                            lang
                        ))
                        .font(.system(size: 12))
                        .monospacedDigit()
                        .foregroundStyle(theme.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.tertiary)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)

                // Row 1: Quiet Hours
                Button {
                    showQuietSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Text(L10n.settingsQuietHours(lang))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.primary)
                        InfoHintView(text: L10n.hintQuietHours(lang), theme: theme, popUpward: true)
                        Spacer()
                        Text(bridge.quietHours.isEmpty ? L10n.settingsQuietHoursOff(lang) : bridge.quietHours.replacingOccurrences(of: "-", with: " – "))
                            .font(.system(size: 12))
                            .monospacedDigit()
                            .foregroundStyle(theme.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.tertiary)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)

                // Row 2: Pause Auto Reminders (Meeting Mode)
                HStack(spacing: 6) {
                    Text(L10n.settingsPauseAuto(lang))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(theme.primary)
                        .lineLimit(1)
                    InfoHintView(text: L10n.hintPauseAuto(lang), theme: theme, popUpward: true)
                    Spacer()
                    CalmSwitch(isOn: bridge.backgroundSchedulesPaused, theme: theme) {
                        bridge.onTogglePauseBackground(!bridge.backgroundSchedulesPaused)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 40)

                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)

                // Row 3: Mute When Antigravity Quits (NO cryptic "AG" shorthand!)
                HStack(spacing: 6) {
                    Text(L10n.settingsMuteOnAgQuit(lang))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(theme.primary)
                        .lineLimit(1)
                    InfoHintView(
                        text: L10n.hintMuteOnAgQuit(lang),
                        theme: theme,
                        forceShow: clock.previewHintKey == "mute_ag_quit",
                        popUpward: true
                    )
                    Spacer()
                    CalmSwitch(isOn: bridge.quitPolicy == .silenceAndPause, theme: theme) {
                        bridge.onSetQuitPolicy(bridge.quitPolicy == .silenceAndPause ? .keepRinging : .silenceAndPause)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                .zIndex(clock.previewHintKey == "mute_ag_quit" ? 40 : 0)

                Rectangle().fill(theme.hairline).frame(height: 0.7).padding(.leading, 14)

                // Row 4: Alarm History
                Button {
                    showHistorySheet = true
                } label: {
                    HStack(spacing: 6) {
                        Text(L10n.settingsAlarmHistory(lang))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.primary)
                        Spacer()
                        Text(L10n.historyItemsCount(bridge.recentHistory.count, lang))
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.tertiary)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func nextTargetDate(for alarm: AlarmRecord) -> Date {
        switch alarm.status {
        case .verifyingStage3: return alarm.stage3VerifyAt ?? alarm.nextFollowUpAt ?? alarm.triggerAt
        case .provisionalWorking: return alarm.surpriseCheckAt ?? alarm.checkInAt ?? alarm.triggerAt
        case .awaitingFollowup: return alarm.nextFollowUpAt ?? alarm.triggerAt
        default: return alarm.triggerAt
        }
    }

    private func formatWeekdayHHMM(_ date: Date, _ lang: AppLanguage) -> String {
        let wd = Calendar.current.component(.weekday, from: date)
        return "\(L10n.weekdayLabel(wd, lang)) \(formatHHMM(date))"
    }

    private func formatDateHHMM(_ date: Date, _ lang: AppLanguage) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return "\(L10n.specificDateBadge(df.string(from: date), lang)) \(formatHHMM(date))"
    }

    private func makeDraftScheduledRule() -> ScheduledAlarmRule {
        let base = activeMode
        let nextHour = (Calendar.current.component(.hour, from: Date()) + 1) % 24
        let fup = base?.followUpIntervalMin ?? 8
        return ScheduledAlarmRule(
            id: "sched_\(UUID().uuidString.prefix(8).lowercased())",
            label: base.map { L10n.modeDefaultLabel($0, lang) } ?? L10n.t(lang, "提醒", "Reminder", "リマインダー"),
            timeHHMM: String(format: "%02d:00", nextHour),
            weekdays: [2, 3, 4, 5, 6], // Mon-Fri default
            enabled: true,
            kind: nil,
            preReminderEnabled: base?.preReminderEnabled ?? true,
            preReminderMinutes: base?.preReminderMinutes ?? 15,
            followUpEnabled: fup > 0,
            followUpIntervalMin: fup,
            maxFollowUps: base?.maxFollowUps ?? 2,
            maxSnoozeMinutes: base?.maxSnoozeMinutes ?? 15,
            enableRandomCheckIn: base?.enableRandomCheckIn ?? true,
            enableSurpriseCheck: base?.enableSurpriseCheck ?? true,
            quietHoursOverride: base?.quietHoursOverride ?? true,
            lastTriggeredDateKey: nil
        )
    }

    private func makeDraftMode() -> AlarmModePreset {
        AlarmModePreset(
            id: "custom_\(UUID().uuidString.prefix(6).lowercased())",
            name: L10n.newMode(lang),
            icon: "",
            defaultKind: nil,
            defaultDurationMin: 25,
            defaultLabel: L10n.t(lang, "提醒", "Reminder", "リマインダー"),
            preReminderEnabled: true,
            preReminderMinutes: 15,
            followUpEnabled: true,
            followUpIntervalMin: 5,
            maxFollowUps: 3,
            afterMaxMode: .loopStage3,
            maxSnoozeMinutes: 15,
            provisionalFocusSec: 180,
            enableRandomCheckIn: true,
            enableSurpriseCheck: true,
            surpriseCheckDelayMin: 15,
            surpriseIdleThresholdSec: 180,
            stage3VerifyMin: 5,
            stage3VerifyIdleThresholdSec: 120,
            pauseFollowUpIfMacIdleMin: 10,
            quietHoursOverride: false,
            distractionAwayMin: 40,
            scheduledTimes: [],
            toneStyle: .escalatingTsundere
        )
    }
}

// MARK: - Direct Numeric Time Input & Strict Validation

enum AlarmTimeValidator {
    static func parseInt(_ raw: String, in range: ClosedRange<Int>) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.allSatisfy({ $0.isASCII && $0.isNumber }), let val = Int(trimmed) else {
            return nil
        }
        return range.contains(val) ? val : nil
    }

    static func validateClockTime(hourText: String, minuteText: String) -> (hour: Int, minute: Int)? {
        guard let h = parseInt(hourText, in: 0...23),
              let m = parseInt(minuteText, in: 0...59) else {
            return nil
        }
        return (h, m)
    }

    static func isValidQuietHours(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return true }
        let parts = trimmed.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        let lhs = parts[0].trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        let rhs = parts[1].trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        guard lhs.count == 2, rhs.count == 2 else { return false }
        return validateClockTime(hourText: String(lhs[0]), minuteText: String(lhs[1])) != nil
            && validateClockTime(hourText: String(rhs[0]), minuteText: String(rhs[1])) != nil
    }
}

private let alarmErrorColor = Color(red: 0.95, green: 0.35, blue: 0.35)

struct CalmNumericField: View {
    let placeholder: String
    @Binding var text: String
    let isInvalid: Bool
    var width: CGFloat = 68
    let theme: CalmTheme

    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(.system(size: 12, weight: .medium, design: .monospaced))
            .foregroundStyle(theme.primary)
            .multilineTextAlignment(.center)
            .frame(width: width, height: 26)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.field))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isInvalid ? alarmErrorColor : theme.hairline, lineWidth: isInvalid ? 1.1 : 0.7)
            )
    }
}

// MARK: - Modal Sheets (Mode Editor / Quiet Hours / History / Add Voice Line)

struct ModeEditorSheet: View {
    @State var draft: AlarmModePreset
    @State private var lastFiniteCap: Int
    @State private var durationText: String
    @State private var followUpText: String
    @State private var maxSnoozeText: String
    @State private var stage3VerifyText: String
    @State private var awayTriggerText: String
    @State private var preReminderValid: Bool = true
    @State private var saveError: String? = nil
    let allModes: [AlarmModePreset]
    let isExisting: Bool
    let canDelete: Bool
    let theme: CalmTheme
    let lang: AppLanguage
    let onSelectDefault: (String) -> Void
    let onSave: (AlarmModePreset) -> Void
    let onDuplicate: (String) -> Void
    let onDelete: (String) -> Void
    let onTestRing: (String) -> Void
    let onCancel: () -> Void

    init(
        initialMode: AlarmModePreset,
        allModes: [AlarmModePreset] = [],
        isExisting: Bool,
        canDelete: Bool,
        theme: CalmTheme,
        lang: AppLanguage,
        onSelectDefault: @escaping (String) -> Void = { _ in },
        onSave: @escaping (AlarmModePreset) -> Void,
        onDuplicate: @escaping (String) -> Void,
        onDelete: @escaping (String) -> Void,
        onTestRing: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        let initCap = initialMode.maxSnoozeMinutes > 0 ? max(1, min(180, initialMode.maxSnoozeMinutes)) : 15
        _draft = State(initialValue: initialMode)
        _lastFiniteCap = State(initialValue: initCap)
        _durationText = State(initialValue: "\(max(1, min(1440, initialMode.defaultDurationMin)))")
        _followUpText = State(initialValue: "\(max(0, min(60, initialMode.followUpIntervalMin)))")
        _maxSnoozeText = State(initialValue: "\(initCap)")
        _stage3VerifyText = State(initialValue: "\(max(0, min(60, initialMode.stage3VerifyMin)))")
        _awayTriggerText = State(initialValue: "\(max(0, min(240, initialMode.distractionAwayMin)))")
        self.allModes = allModes
        self.isExisting = isExisting
        self.canDelete = canDelete
        self.theme = theme
        self.lang = lang
        self.onSelectDefault = onSelectDefault
        self.onSave = onSave
        self.onDuplicate = onDuplicate
        self.onDelete = onDelete
        self.onTestRing = onTestRing
        self.onCancel = onCancel
    }

    private var activeFollowUpMin: Int {
        AlarmTimeValidator.parseInt(followUpText, in: 0...60) ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(isExisting ? L10n.editQuickTimer(lang) : L10n.newQuickTimer(lang))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    formRow(L10n.fieldName(lang)) {
                        CalmTextField(placeholder: L10n.fieldName(lang), text: $draft.name, theme: theme)
                    }
                    formRow(L10n.fieldDefaultLabel(lang)) {
                        CalmTextField(placeholder: L10n.fieldDefaultLabel(lang), text: $draft.defaultLabel, theme: theme)
                    }
                    HStack(alignment: .top, spacing: 12) {
                        Text(L10n.fieldPreReminder(lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(theme.secondary)
                            .frame(width: 132, alignment: .leading)
                            .padding(.top, 3)

                        GoogleCalendarPreReminderRow(
                            enabled: $draft.preReminderEnabled,
                            minutes: $draft.preReminderMinutes,
                            isValid: $preReminderValid,
                            allowDays: true,
                            targetDate: nil,
                            theme: theme,
                            lang: lang
                        )
                    }
                    formRow(L10n.fieldDefaultDuration(lang)) {
                        numericInputRow(text: $durationText, range: 1...1440, placeholder: "60") { val in
                            draft.defaultDurationMin = val
                        }
                    }
                    formRow(L10n.fieldFollowUp(lang), hint: L10n.hintFollowUp(lang)) {
                        numericInputRow(text: $followUpText, range: 0...60, placeholder: "0", suffix: L10n.zeroMeansOffHint(lang)) { val in
                            draft.followUpIntervalMin = val
                            draft.followUpEnabled = (val > 0)
                        }
                    }

                    // Flexible Snooze Cap: 1-180 min OR Unlimited (0)
                    formRow(L10n.fieldMaxSnooze(lang), hint: L10n.hintSnoozeCap(lang)) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 10) {
                                if draft.maxSnoozeMinutes == 0 {
                                    Text(L10n.unlimited(lang))
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(theme.accent)
                                } else {
                                    let invalid = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) == nil
                                    CalmNumericField(placeholder: "15", text: $maxSnoozeText, isInvalid: invalid, width: 68, theme: theme)
                                        .onChange(of: maxSnoozeText) { _, newVal in
                                            saveError = nil
                                            if let n = AlarmTimeValidator.parseInt(newVal, in: 1...180) {
                                                draft.maxSnoozeMinutes = n
                                                lastFiniteCap = n
                                            }
                                        }
                                }

                                Spacer()

                                HStack(spacing: 6) {
                                    Text(L10n.unlimitedToggle(lang))
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.secondary)
                                    CalmSwitch(isOn: draft.maxSnoozeMinutes == 0, theme: theme) {
                                        saveError = nil
                                        if draft.maxSnoozeMinutes == 0 {
                                            let restored = max(1, min(180, lastFiniteCap))
                                            draft.maxSnoozeMinutes = restored
                                            maxSnoozeText = "\(restored)"
                                        } else {
                                            if let n = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) {
                                                lastFiniteCap = n
                                            }
                                            draft.maxSnoozeMinutes = 0
                                        }
                                    }
                                }
                            }
                            if draft.maxSnoozeMinutes != 0 && AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) == nil {
                                Text(L10n.errIntRange(1, 180, lang))
                                    .font(.system(size: 10.2))
                                    .foregroundStyle(alarmErrorColor)
                            }
                        }
                    }

                    if activeFollowUpMin > 0 {
                        formRow(L10n.fieldAfterMax(lang), hint: L10n.hintAfterMax(lang)) {
                            Picker("", selection: $draft.afterMaxMode) {
                                ForEach(AfterMaxMode.allCases, id: \.self) { m in
                                    Text(L10n.afterMaxMode(m, lang)).tag(m)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }
                    }
                    if activeFollowUpMin > 0 && draft.afterMaxMode == .loopStage3 {
                        formRow(L10n.fieldStage3Verify(lang), hint: L10n.hintStage3Verify(lang)) {
                            numericInputRow(text: $stage3VerifyText, range: 0...60, placeholder: "0", suffix: L10n.zeroMeansOffHint(lang)) { val in
                                draft.stage3VerifyMin = val
                            }
                        }
                    }
                    formRow(L10n.fieldAwayTrigger(lang), hint: L10n.hintAwayTrigger(lang)) {
                        numericInputRow(text: $awayTriggerText, range: 0...240, placeholder: "0", suffix: L10n.zeroMeansOffHint(lang)) { val in
                            draft.distractionAwayMin = val
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        toggleRow(L10n.toggleRandomCheck(lang), hint: L10n.hintRandomCheck(lang), isOn: $draft.enableRandomCheckIn)
                        toggleRow(L10n.toggleSurpriseCheck(lang), hint: L10n.hintSurpriseCheck(lang), isOn: $draft.enableSurpriseCheck)
                        toggleRow(L10n.toggleQuietOverride(lang), hint: L10n.hintQuietOverride(lang), isOn: $draft.quietHoursOverride)
                    }
                    .padding(.top, 4)
                }
            }

            Rectangle().fill(theme.hairline).frame(height: 0.8)

            if let err = saveError {
                Text(err)
                    .font(.system(size: 10.6))
                    .foregroundStyle(alarmErrorColor)
            }

            HStack(spacing: 8) {
                if isExisting {
                    CalmOutlineButton(title: L10n.duplicate(lang), theme: theme) {
                        onDuplicate(draft.id)
                    }
                    CalmOutlineButton(title: L10n.testRing(lang), theme: theme) {
                        onTestRing(draft.id)
                    }
                }
                Spacer()
                CalmOutlineButton(title: L10n.cancel(lang), theme: theme, action: onCancel)
                CalmPrimaryButton(title: L10n.save(lang), theme: theme) {
                    guard let dur = AlarmTimeValidator.parseInt(durationText, in: 1...1440),
                          let fup = AlarmTimeValidator.parseInt(followUpText, in: 0...60),
                          let away = AlarmTimeValidator.parseInt(awayTriggerText, in: 0...240),
                          preReminderValid else {
                        saveError = L10n.errFixInvalidFields(lang)
                        return
                    }
                    let ver: Int
                    if fup > 0 && draft.afterMaxMode == .loopStage3 {
                        guard let parsedVer = AlarmTimeValidator.parseInt(stage3VerifyText, in: 0...60) else {
                            saveError = L10n.errFixInvalidFields(lang)
                            return
                        }
                        ver = parsedVer
                    } else {
                        ver = AlarmTimeValidator.parseInt(stage3VerifyText, in: 0...60) ?? 0
                    }
                    var copy = draft
                    if copy.maxSnoozeMinutes != 0 {
                        guard let cap = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) else {
                            saveError = L10n.errFixInvalidFields(lang)
                            return
                        }
                        copy.maxSnoozeMinutes = cap
                    }
                    saveError = nil
                    copy.defaultKind = nil
                    copy.defaultDurationMin = dur
                    copy.followUpIntervalMin = fup
                    copy.followUpEnabled = (fup > 0)
                    copy.stage3VerifyMin = ver
                    copy.distractionAwayMin = away
                    copy.scheduledTimes = []
                    onSave(copy)
                }
            }
        }
        .padding(20)
        .frame(width: 450, height: 550)
        .background(theme.surface)
        .preferredColorScheme(.dark)
        .onChange(of: preReminderValid) { _, ok in
            if ok { saveError = nil }
        }
    }

    private func formRow<Content: View>(_ label: String, hint: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
                if let h = hint {
                    InfoHintView(text: h, theme: theme)
                }
            }
            .frame(width: 132, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func numericInputRow(
        text: Binding<String>,
        range: ClosedRange<Int>,
        placeholder: String,
        suffix: String? = nil,
        onValid: @escaping (Int) -> Void
    ) -> some View {
        let invalid = AlarmTimeValidator.parseInt(text.wrappedValue, in: range) == nil
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                CalmNumericField(placeholder: placeholder, text: text, isInvalid: invalid, width: 68, theme: theme)
                    .onChange(of: text.wrappedValue) { _, newVal in
                        saveError = nil
                        if let n = AlarmTimeValidator.parseInt(newVal, in: range) {
                            onValid(n)
                        }
                    }
                if let s = suffix {
                    Text(s)
                        .font(.system(size: 10.8))
                        .foregroundStyle(theme.tertiary)
                }
                Spacer(minLength: 0)
            }
            if invalid {
                Text(L10n.errIntRange(range.lowerBound, range.upperBound, lang))
                    .font(.system(size: 10.2))
                    .foregroundStyle(alarmErrorColor)
            }
        }
    }

    private func toggleRow(_ label: String, hint: String?, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(theme.primary)
            if let h = hint {
                InfoHintView(text: h, theme: theme, popUpward: true)
            }
            Spacer()
            CalmSwitch(isOn: isOn.wrappedValue, theme: theme) {
                isOn.wrappedValue.toggle()
            }
        }
    }
}

enum PreReminderUnit: String, CaseIterable {
    case minutes
    case hours
    case days
}

struct GoogleCalendarPreReminderRow: View {
    @Binding var enabled: Bool
    @Binding var minutes: Int
    @Binding var isValid: Bool
    let allowDays: Bool
    let targetDate: Date?
    let theme: CalmTheme
    let lang: AppLanguage

    @State private var unit: PreReminderUnit = .minutes
    @State private var valueText: String = "15"
    @State private var didInit: Bool = false

    private var availableUnits: [PreReminderUnit] {
        [.minutes, .hours, .days]
    }

    private var maxValueForUnit: Int {
        switch unit {
        case .minutes: return 43200
        case .hours: return 720
        case .days: return 30
        }
    }

    private var parsedValue: Int? {
        AlarmTimeValidator.parseInt(valueText, in: 1...maxValueForUnit)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                CalmSwitch(isOn: enabled, theme: theme) {
                    enabled.toggle()
                    if enabled {
                        if minutes <= 0 {
                            minutes = 15
                            syncFromMinutes(15)
                        }
                        isValid = (parsedValue != nil)
                    } else {
                        isValid = true
                    }
                }

                if enabled {
                    HStack(spacing: 6) {
                        CalmNumericField(
                            placeholder: "15",
                            text: $valueText,
                            isInvalid: parsedValue == nil,
                            width: 62,
                            theme: theme
                        )
                        .onChange(of: valueText) { _, newVal in
                            if let n = AlarmTimeValidator.parseInt(newVal, in: 1...maxValueForUnit) {
                                commitMinutes(value: n, unit: unit)
                                isValid = true
                            } else {
                                isValid = false
                            }
                        }

                        Picker("", selection: $unit) {
                            ForEach(availableUnits, id: \.self) { u in
                                Text(unitLabel(u)).tag(u)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: lang == .en ? 88 : 70)
                        .onChange(of: unit) { _, newUnit in
                            if let n = AlarmTimeValidator.parseInt(valueText, in: 1...maxFor(newUnit)) {
                                commitMinutes(value: n, unit: newUnit)
                                isValid = true
                            } else {
                                isValid = false
                            }
                        }

                        Text(L10n.preReminderBeforeSuffix(lang))
                            .font(.system(size: 11.2))
                            .foregroundStyle(theme.tertiary)
                    }
                } else {
                    Text(L10n.off(lang))
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.tertiary)
                }

                Spacer(minLength: 0)
            }

            if enabled && parsedValue == nil {
                Text(L10n.errIntRange(1, maxValueForUnit, lang))
                    .font(.system(size: 10.2))
                    .foregroundStyle(alarmErrorColor)
            } else if enabled, let target = targetDate, minutes > 0 {
                let alertDate = target.addingTimeInterval(-Double(minutes) * 60.0)
                if alertDate <= Date() {
                    Text(L10n.preReminderInPastWarn(lang))
                        .font(.system(size: 10.2))
                        .foregroundStyle(Color(red: 245/255, green: 185/255, blue: 90/255))
                        .lineLimit(2)
                } else {
                    Text(L10n.preReminderPreviewAt(formatAlertDate(alertDate, relativeTo: Date()), lang))
                        .font(.system(size: 10.4))
                        .foregroundStyle(theme.tertiary)
                        .lineLimit(1)
                }
            }
        }
        .onAppear {
            if !didInit {
                syncFromMinutes(minutes > 0 ? minutes : 15)
                isValid = !enabled || (AlarmTimeValidator.parseInt(valueText, in: 1...maxValueForUnit) != nil)
                didInit = true
            }
        }
    }

    private func unitLabel(_ u: PreReminderUnit) -> String {
        switch u {
        case .minutes: return L10n.unitMinutes(lang)
        case .hours: return L10n.unitHours(lang)
        case .days: return L10n.unitDays(lang)
        }
    }

    private func maxFor(_ u: PreReminderUnit) -> Int {
        switch u {
        case .minutes: return 43200
        case .hours: return 720
        case .days: return 30
        }
    }

    private func commitMinutes(value: Int, unit: PreReminderUnit) {
        let raw: Int
        switch unit {
        case .minutes: raw = value
        case .hours: raw = value * 60
        case .days: raw = value * 1440
        }
        minutes = max(1, min(43200, raw))
    }

    private func syncFromMinutes(_ total: Int) {
        let clamped = max(1, min(43200, total))
        if clamped >= 1440 && clamped % 1440 == 0 {
            unit = .days
            valueText = "\(min(30, clamped / 1440))"
        } else if clamped >= 60 && clamped % 60 == 0 {
            unit = .hours
            valueText = "\(min(720, clamped / 60))"
        } else {
            unit = .minutes
            valueText = "\(clamped)"
        }
    }

    private func formatAlertDate(_ date: Date, relativeTo now: Date) -> String {
        let cal = Calendar.current
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        let hhmm = df.string(from: date)
        if cal.isDate(date, inSameDayAs: now) {
            return hhmm
        }
        let ymd = DateFormatter()
        ymd.dateFormat = "yyyy-MM-dd"
        return "\(L10n.specificDateBadge(ymd.string(from: date), lang)) \(hhmm)"
    }
}

struct ScheduledAlarmEditorSheet: View {
    @State var draft: ScheduledAlarmRule
    @State private var isCalendarMode: Bool
    @State private var selectedDate: Date
    @State private var hourText: String
    @State private var minuteText: String
    @State private var followUpText: String
    @State private var maxSnoozeText: String
    @State private var lastFiniteCap: Int
    @State private var preReminderValid: Bool = true
    @State private var saveError: String? = nil
    let isExisting: Bool
    let theme: CalmTheme
    let lang: AppLanguage
    let onSave: (ScheduledAlarmRule) -> Void
    let onDelete: (String) -> Void
    let onCancel: () -> Void

    private let monToSunOrder = [2, 3, 4, 5, 6, 7, 1]

    init(
        initialRule: ScheduledAlarmRule,
        isExisting: Bool,
        theme: CalmTheme,
        lang: AppLanguage,
        onSave: @escaping (ScheduledAlarmRule) -> Void,
        onDelete: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        let parts = initialRule.timeHHMM.split(separator: ":")
        let h = parts.count == 2 ? max(0, min(23, Int(parts[0]) ?? 9)) : 9
        let m = parts.count == 2 ? max(0, min(59, Int(parts[1]) ?? 0)) : 0
        let initCap = initialRule.maxSnoozeMinutes > 0 ? max(1, min(180, initialRule.maxSnoozeMinutes)) : 15
        let hasDate = (initialRule.specificDateYMD?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
        let initDate: Date = {
            if let ymd = initialRule.specificDateYMD {
                let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
                if let d = df.date(from: ymd) { return d }
            }
            return Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        }()
        _draft = State(initialValue: initialRule)
        _isCalendarMode = State(initialValue: hasDate)
        _selectedDate = State(initialValue: initDate)
        _hourText = State(initialValue: String(format: "%02d", h))
        _minuteText = State(initialValue: String(format: "%02d", m))
        _followUpText = State(initialValue: "\(max(0, min(60, initialRule.followUpIntervalMin)))")
        _maxSnoozeText = State(initialValue: "\(initCap)")
        _lastFiniteCap = State(initialValue: initCap)
        self.isExisting = isExisting
        self.theme = theme
        self.lang = lang
        self.onSave = onSave
        self.onDelete = onDelete
        self.onCancel = onCancel
    }

    private var computedTargetDate: Date? {
        guard let clock = AlarmTimeValidator.validateClockTime(hourText: hourText, minuteText: minuteText) else {
            return nil
        }
        let cal = Calendar.current
        if isCalendarMode {
            var comps = cal.dateComponents([.year, .month, .day], from: selectedDate)
            comps.hour = clock.hour; comps.minute = clock.minute; comps.second = 0
            return cal.date(from: comps)
        }
        let now = Date()
        let allowed = Set(draft.weekdays.filter { (1...7).contains($0) })
        let startDay = cal.startOfDay(for: now)
        for offset in 0...7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: startDay) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = clock.hour; comps.minute = clock.minute; comps.second = 0
            guard let candidate = cal.date(from: comps) else { continue }
            let wd = cal.component(.weekday, from: candidate)
            if !allowed.isEmpty && !allowed.contains(wd) { continue }
            if candidate > now { return candidate }
        }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(isExisting ? L10n.editScheduledAlarm(lang) : L10n.newScheduledAlarm(lang))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    CalmSegmented(
                        items: [(false, L10n.scheduleModeWeekly(lang)), (true, L10n.scheduleModeCalendar(lang))],
                        selection: $isCalendarMode,
                        theme: theme
                    )

                    if isCalendarMode {
                        formRow(L10n.fieldDate(lang)) {
                            DatePicker(
                                "",
                                selection: $selectedDate,
                                in: Calendar.current.startOfDay(for: Date())...,
                                displayedComponents: .date
                            )
                            .labelsHidden()
                            .datePickerStyle(.compact)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text(L10n.fieldRepeatDays(lang))
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(theme.secondary)
                                Spacer()
                                HStack(spacing: 8) {
                                    quickDaysChip(L10n.repeatEveryday(lang), days: [])
                                    quickDaysChip(L10n.repeatWeekdays(lang), days: [2, 3, 4, 5, 6])
                                    quickDaysChip(L10n.repeatWeekends(lang), days: [1, 7])
                                }
                            }

                            HStack(spacing: 6) {
                                ForEach(monToSunOrder, id: \.self) { wd in
                                    let active = draft.weekdays.isEmpty || draft.weekdays.contains(wd)
                                    Button {
                                        toggleWeekday(wd)
                                    } label: {
                                        Text(L10n.weekdayShort(wd, lang))
                                            .font(.system(size: 11.2, weight: active ? .semibold : .regular))
                                            .foregroundStyle(active ? theme.primary : theme.tertiary)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 30)
                                            .background(
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .fill(active ? theme.accent.opacity(0.20) : Color.white.opacity(0.04))
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .strokeBorder(active ? theme.accent.opacity(0.60) : theme.hairline, lineWidth: 0.7)
                                            )
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    formRow(L10n.fieldTime(lang)) {
                        let hourInvalid = AlarmTimeValidator.parseInt(hourText, in: 0...23) == nil
                        let minInvalid = AlarmTimeValidator.parseInt(minuteText, in: 0...59) == nil
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                CalmNumericField(placeholder: "00", text: $hourText, isInvalid: hourInvalid, width: 52, theme: theme)
                                    .onChange(of: hourText) { _, _ in saveError = nil }

                                Text(":")
                                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.secondary)

                                CalmNumericField(placeholder: "00", text: $minuteText, isInvalid: minInvalid, width: 52, theme: theme)
                                    .onChange(of: minuteText) { _, _ in saveError = nil }

                                Text("0–23 : 0–59")
                                    .font(.system(size: 10.2, design: .monospaced))
                                    .foregroundStyle(theme.tertiary)
                                    .padding(.leading, 4)

                                Spacer()
                            }
                            if hourInvalid || minInvalid {
                                Text(L10n.errInvalidClockTime(lang))
                                    .font(.system(size: 10.2))
                                    .foregroundStyle(alarmErrorColor)
                            }
                        }
                    }

                    formRow(L10n.fieldName(lang)) {
                        CalmTextField(placeholder: L10n.quickAddLabelPlaceholder(lang), text: $draft.label, theme: theme)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        Text(L10n.fieldPreReminder(lang))
                            .font(.system(size: 11.5))
                            .foregroundStyle(theme.secondary)
                            .frame(width: 132, alignment: .leading)
                            .padding(.top, 3)

                        GoogleCalendarPreReminderRow(
                            enabled: $draft.preReminderEnabled,
                            minutes: $draft.preReminderMinutes,
                            isValid: $preReminderValid,
                            allowDays: true,
                            targetDate: computedTargetDate,
                            theme: theme,
                            lang: lang
                        )
                    }

                    formRow(L10n.fieldFollowUp(lang), hint: L10n.hintFollowUp(lang)) {
                        let invalid = AlarmTimeValidator.parseInt(followUpText, in: 0...60) == nil
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                CalmNumericField(placeholder: "0", text: $followUpText, isInvalid: invalid, width: 68, theme: theme)
                                    .onChange(of: followUpText) { _, newVal in
                                        saveError = nil
                                        if let n = AlarmTimeValidator.parseInt(newVal, in: 0...60) {
                                            draft.followUpIntervalMin = n
                                            draft.followUpEnabled = (n > 0)
                                        }
                                    }
                                Text(L10n.zeroMeansOffHint(lang))
                                    .font(.system(size: 10.8))
                                    .foregroundStyle(theme.tertiary)
                                Spacer()
                            }
                            if invalid {
                                Text(L10n.errIntRange(0, 60, lang))
                                    .font(.system(size: 10.2))
                                    .foregroundStyle(alarmErrorColor)
                            }
                        }
                    }

                    formRow(L10n.fieldMaxSnooze(lang), hint: L10n.hintSnoozeCap(lang)) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 10) {
                                if draft.maxSnoozeMinutes == 0 {
                                    Text(L10n.unlimited(lang))
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(theme.accent)
                                } else {
                                    let invalid = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) == nil
                                    CalmNumericField(placeholder: "15", text: $maxSnoozeText, isInvalid: invalid, width: 68, theme: theme)
                                        .onChange(of: maxSnoozeText) { _, newVal in
                                            saveError = nil
                                            if let n = AlarmTimeValidator.parseInt(newVal, in: 1...180) {
                                                draft.maxSnoozeMinutes = n
                                                lastFiniteCap = n
                                            }
                                        }
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    Text(L10n.unlimitedToggle(lang))
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.secondary)
                                    CalmSwitch(isOn: draft.maxSnoozeMinutes == 0, theme: theme) {
                                        saveError = nil
                                        if draft.maxSnoozeMinutes == 0 {
                                            let restored = max(1, min(180, lastFiniteCap))
                                            draft.maxSnoozeMinutes = restored
                                            maxSnoozeText = "\(restored)"
                                        } else {
                                            if let n = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) {
                                                lastFiniteCap = n
                                            }
                                            draft.maxSnoozeMinutes = 0
                                        }
                                    }
                                }
                            }
                            if draft.maxSnoozeMinutes != 0 && AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) == nil {
                                Text(L10n.errIntRange(1, 180, lang))
                                    .font(.system(size: 10.2))
                                    .foregroundStyle(alarmErrorColor)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        toggleRow(L10n.toggleRandomCheck(lang), hint: L10n.hintRandomCheck(lang), isOn: $draft.enableRandomCheckIn)
                        toggleRow(L10n.toggleSurpriseCheck(lang), hint: L10n.hintSurpriseCheck(lang), isOn: $draft.enableSurpriseCheck)
                        toggleRow(L10n.toggleQuietOverride(lang), hint: L10n.hintQuietOverride(lang), isOn: $draft.quietHoursOverride)
                    }
                    .padding(.top, 2)
                }
            }

            Rectangle().fill(theme.hairline).frame(height: 0.8)

            if let err = saveError {
                Text(err)
                    .font(.system(size: 10.6))
                    .foregroundStyle(alarmErrorColor)
            }

            HStack(spacing: 8) {
                Spacer()
                CalmOutlineButton(title: L10n.cancel(lang), theme: theme, action: onCancel)
                CalmPrimaryButton(title: L10n.save(lang), theme: theme) {
                    guard let clock = AlarmTimeValidator.validateClockTime(hourText: hourText, minuteText: minuteText),
                          let fup = AlarmTimeValidator.parseInt(followUpText, in: 0...60),
                          preReminderValid else {
                        saveError = L10n.errFixInvalidFields(lang)
                        return
                    }
                    var copy = draft
                    if copy.maxSnoozeMinutes != 0 {
                        guard let cap = AlarmTimeValidator.parseInt(maxSnoozeText, in: 1...180) else {
                            saveError = L10n.errFixInvalidFields(lang)
                            return
                        }
                        copy.maxSnoozeMinutes = cap
                    }
                    saveError = nil
                    copy.kind = nil
                    copy.timeHHMM = String(format: "%02d:%02d", clock.hour, clock.minute)
                    copy.followUpIntervalMin = fup
                    copy.followUpEnabled = (fup > 0)
                    if isCalendarMode {
                        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
                        copy.specificDateYMD = df.string(from: selectedDate)
                    } else {
                        copy.specificDateYMD = nil
                    }
                    onSave(copy)
                }
            }
        }
        .padding(20)
        .frame(width: 460, height: 550)
        .background(theme.surface)
        .preferredColorScheme(.dark)
        .onChange(of: preReminderValid) { _, ok in
            if ok { saveError = nil }
        }
    }

    private func toggleWeekday(_ wd: Int) {
        var set = draft.weekdays.isEmpty ? Set(monToSunOrder) : Set(draft.weekdays)
        if set.contains(wd) {
            if set.count > 1 { set.remove(wd) }
        } else {
            set.insert(wd)
        }
        draft.weekdays = set.count == 7 ? [] : set.sorted()
    }

    private func quickDaysChip(_ title: String, days: [Int]) -> some View {
        let active = Set(draft.weekdays) == Set(days)
        return Button {
            draft.weekdays = days
        } label: {
            Text(title)
                .font(.system(size: 10.2, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? theme.accent : theme.tertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formRow<Content: View>(_ label: String, hint: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
                if let h = hint {
                    InfoHintView(text: h, theme: theme)
                }
            }
            .frame(width: 132, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func toggleRow(_ label: String, hint: String?, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(theme.primary)
            if let h = hint {
                InfoHintView(text: h, theme: theme, popUpward: true)
            }
            Spacer()
            CalmSwitch(isOn: isOn.wrappedValue, theme: theme) {
                isOn.wrappedValue.toggle()
            }
        }
    }
}

struct SoundSettingsSheet: View {
    @ObservedObject var bridge: ConsoleBridge
    let theme: CalmTheme
    let lang: AppLanguage
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.soundSettingsTitle(lang))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            HStack {
                Text(L10n.soundMasterToggle(lang))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.primary)
                Spacer()
                CalmSwitch(isOn: bridge.soundEnabled, theme: theme) {
                    bridge.onToggleSound(!bridge.soundEnabled)
                }
            }
            .padding(.vertical, 2)

            Rectangle().fill(theme.hairline).frame(height: 0.7)

            volumeBlock(
                title: L10n.fieldVoiceVolume(lang),
                value: Binding(get: { bridge.voiceVolume }, set: { bridge.onSetVoiceVolume($0) }),
                onToggleMute: {
                    if bridge.voiceVolume > 0.005 {
                        bridge.onSetVoiceVolume(0.0)
                    } else {
                        bridge.onSetVoiceVolume(0.78)
                    }
                },
                onPreview: { bridge.onPreviewVoiceVolume() }
            )

            volumeBlock(
                title: L10n.fieldSfxVolume(lang),
                value: Binding(get: { bridge.sfxVolume }, set: { bridge.onSetSfxVolume($0) }),
                onToggleMute: {
                    if bridge.sfxVolume > 0.005 {
                        bridge.onSetSfxVolume(0.0)
                    } else {
                        bridge.onSetSfxVolume(0.78)
                    }
                },
                onPreview: { bridge.onPreviewSfxVolume() }
            )

            Text(L10n.soundZeroHint(lang))
                .font(.system(size: 11))
                .foregroundStyle(theme.tertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                CalmPrimaryButton(title: L10n.done(lang), theme: theme, action: onClose)
            }
        }
        .padding(20)
        .frame(width: 390)
        .background(theme.surface)
        .preferredColorScheme(.dark)
    }

    private func volumeBlock(
        title: String,
        value: Binding<Double>,
        onToggleMute: @escaping () -> Void,
        onPreview: @escaping () -> Void
    ) -> some View {
        let pct = Int(round(value.wrappedValue * 100))
        let isMuted = !bridge.soundEnabled || pct == 0
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(bridge.soundEnabled ? theme.primary : theme.tertiary)
                Spacer()
                CalmOutlineButton(title: L10n.soundPreviewButton(lang), theme: theme, action: onPreview)
                    .disabled(isMuted)
                    .opacity(isMuted ? 0.45 : 1.0)
            }
            HStack(spacing: 10) {
                Button(action: onToggleMute) {
                    Image(systemName: isMuted ? "speaker.slash" : "speaker.wave.2")
                        .font(.system(size: 12))
                        .foregroundStyle(isMuted ? theme.tertiary : theme.secondary)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                CalmSlider(value: value, range: 0.0...1.0, step: 0.02, theme: theme)
                    .disabled(!bridge.soundEnabled)
                    .opacity(bridge.soundEnabled ? 1.0 : 0.45)
                Text("\(pct)%")
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(isMuted ? theme.tertiary : theme.primary)
                    .frame(width: 38, alignment: .trailing)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.03)))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(theme.hairline, lineWidth: 0.7))
    }
}

private struct QuietHoursSheet: View {
    @State var hours: String
    @State private var errorText: String? = nil
    let theme: CalmTheme
    let lang: AppLanguage
    let onSave: (String) -> Void
    let onCancel: () -> Void

    init(currentHours: String, theme: CalmTheme, lang: AppLanguage, onSave: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        _hours = State(initialValue: currentHours)
        self.theme = theme
        self.lang = lang
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.quietHoursTitle(lang))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(theme.primary)
            CalmTextField(placeholder: "23:30-09:00", text: $hours, theme: theme, monospaced: true)
                .onChange(of: hours) { _, _ in errorText = nil }
            if let err = errorText {
                Text(err)
                    .font(.system(size: 10.6))
                    .foregroundStyle(alarmErrorColor)
            }
            Text(L10n.quietHoursHint(lang))
                .font(.system(size: 11))
                .foregroundStyle(theme.tertiary)
            HStack(spacing: 6) {
                ForEach(["", "23:30-09:00", "00:00-08:30", "22:30-08:00"], id: \.self) { p in
                    Button { hours = p; errorText = nil } label: {
                        Text(p.isEmpty ? L10n.off(lang) : p)
                            .font(.system(size: 10.5, design: p.isEmpty ? .default : .monospaced))
                            .foregroundStyle(theme.secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.05)))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Spacer()
                CalmOutlineButton(title: L10n.cancel(lang), theme: theme, action: onCancel)
                CalmPrimaryButton(title: L10n.save(lang), theme: theme) {
                    let trimmed = hours.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard AlarmTimeValidator.isValidQuietHours(trimmed) else {
                        errorText = L10n.errInvalidQuietHours(lang)
                        return
                    }
                    errorText = nil
                    onSave(trimmed)
                }
            }
        }
        .padding(20)
        .frame(width: 340)
        .background(theme.surface)
        .preferredColorScheme(.dark)
    }
}

private struct HistorySheet: View {
    let entries: [AlarmHistoryEntry]
    let theme: CalmTheme
    let lang: AppLanguage
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.historyTitle(lang))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onClose) {
                    Text(L10n.close(lang))
                        .font(.system(size: 12))
                        .foregroundStyle(theme.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if entries.isEmpty {
                Text(L10n.historyEmpty(lang))
                    .font(.system(size: 12))
                    .foregroundStyle(theme.tertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 32)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(Array(entries.prefix(20).enumerated()), id: \.element.id) { idx, item in
                            HStack(spacing: 12) {
                                Text(formatHHMM(item.time))
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(theme.tertiary)
                                Text(item.reason)
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.primary)
                                    .lineLimit(1)
                                Spacer()
                                Text(L10n.historyOutcome(item.outcome, lang))
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.secondary)
                            }
                            .padding(.vertical, 9)
                            if idx < min(20, entries.count) - 1 {
                                Rectangle().fill(theme.hairline).frame(height: 0.7)
                            }
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 400, height: 340)
        .background(theme.surface)
        .preferredColorScheme(.dark)
    }
}

private struct CustomPersonaSheet: View {
    enum Mode {
        case create(copySourcePrompt: String)
        case rename(PersonaPreset)
    }

    let mode: Mode
    let theme: CalmTheme
    let lang: AppLanguage
    let onCreate: (_ name: String, _ summary: String, _ prompt: String) -> Void
    let onRename: (_ id: String, _ name: String, _ summary: String) -> Void
    let onCancel: () -> Void

    @State private var nameText: String = ""
    @State private var summaryText: String = ""
    @State private var promptText: String = ""
    @State private var didInit: Bool = false

    private var isCreate: Bool {
        if case .create = mode { return true }
        return false
    }

    private var canSubmit: Bool {
        !nameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(isCreate ? L10n.newPersonaSheetTitle(lang) : L10n.editPersonaSheetTitle(lang))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(L10n.personaNameField(lang))
                    .font(.system(size: 11.2))
                    .foregroundStyle(theme.secondary)
                TextField(L10n.personaNamePlaceholder(lang), text: $nameText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6.5)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.field))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(L10n.personaSummaryField(lang))
                    .font(.system(size: 11.2))
                    .foregroundStyle(theme.secondary)
                TextField(L10n.personaSummaryPlaceholder(lang), text: $summaryText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6.5)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.field))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
            }

            if case .create(let copySource) = mode {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L10n.personaPromptField(lang))
                            .font(.system(size: 11.2))
                            .foregroundStyle(theme.secondary)
                        Spacer()
                        Button {
                            promptText = ""
                        } label: {
                            Text(L10n.personaStartBlank(lang))
                                .font(.system(size: 10.4, weight: .medium))
                                .foregroundStyle(theme.secondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.white.opacity(0.06)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            promptText = copySource
                        } label: {
                            Text(L10n.personaCopyCurrent(lang))
                                .font(.system(size: 10.4, weight: .medium))
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(theme.accent.opacity(0.12)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $promptText)
                            .font(.system(size: 11.6))
                            .foregroundStyle(theme.primary)
                            .scrollContentBackground(.hidden)
                            .padding(7)
                            .frame(height: 120)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.field))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
                        if promptText.isEmpty {
                            Text(L10n.personaPromptPlaceholder(lang))
                                .font(.system(size: 11.2))
                                .foregroundStyle(theme.tertiary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .allowsHitTesting(false)
                        }
                    }

                    Text(L10n.customPersonaBlankPromptHint(lang))
                        .font(.system(size: 10.4))
                        .foregroundStyle(theme.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack {
                Spacer()
                CalmOutlineButton(title: L10n.cancel(lang), theme: theme, action: onCancel)
                CalmPrimaryButton(
                    title: isCreate ? L10n.personaCreateAndUse(lang) : L10n.save(lang),
                    theme: theme,
                    disabled: !canSubmit
                ) {
                    let cleanName = nameText.trimmingCharacters(in: .whitespacesAndNewlines)
                    let cleanSummary = summaryText.trimmingCharacters(in: .whitespacesAndNewlines)
                    switch mode {
                    case .create:
                        onCreate(cleanName, cleanSummary, promptText.trimmingCharacters(in: .whitespacesAndNewlines))
                    case .rename(let preset):
                        onRename(preset.id, cleanName, cleanSummary)
                    }
                }
            }
        }
        .padding(18)
        .frame(width: 430)
        .background(theme.surface)
        .preferredColorScheme(.dark)
        .onAppear {
            guard !didInit else { return }
            didInit = true
            if case .rename(let preset) = mode {
                nameText = preset.name
                summaryText = preset.summary
            }
        }
    }
}

private struct AddDialogueSheet: View {
    let theme: CalmTheme
    let lang: AppLanguage
    let onAdd: (_ category: String, _ eventKey: String, _ text: String) -> Void
    let onCancel: () -> Void

    @State private var selectedEventKey: String = "greeting_sunny"
    @State private var lineText: String = ""

    private var selectedCategory: String {
        DialogueEventOption.all.first(where: { $0.eventKey == selectedEventKey })?.category ?? "greeting"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.addCustomLine(lang))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.primary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Text(L10n.addLineEventLabel(lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.secondary)
                    .frame(width: 72, alignment: .leading)
                Picker("", selection: $selectedEventKey) {
                    ForEach(DialogueEventOption.all, id: \.eventKey) { item in
                        Text("\(L10n.dialogueCategory(item.category, lang)) · \(L10n.eventDisplayName(item.eventKey, lang))")
                            .tag(item.eventKey)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.addLineTextLabel(lang))
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.secondary)
                TextEditor(text: $lineText)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.primary)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .frame(height: 82)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.field))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
            }

            HStack {
                Spacer()
                CalmOutlineButton(title: L10n.cancel(lang), theme: theme, action: onCancel)
                CalmPrimaryButton(
                    title: L10n.save(lang),
                    theme: theme,
                    disabled: lineText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ) {
                    let trimmed = lineText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    onAdd(selectedCategory, selectedEventKey, trimmed)
                }
            }
        }
        .padding(20)
        .frame(width: 390)
        .background(theme.surface)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Tab 2: API & Voice (Full-Box Hit Targets + InfoHintView)

private struct CalmAPITabView: View {
    @ObservedObject var bridge: ConsoleBridge
    @ObservedObject var clock: ConsoleClock
    let theme: CalmTheme
    let lang: AppLanguage
    @Binding var revealedSecrets: [String: String]
    var initialShowAdvanced: Bool = false

    @State private var brainDraft = BrainConfig(provider: .gemini, model: "gemini-3.5-flash-lite", baseUrl: "", temperature: 0.9, maxHistoryTurns: 12)
    @State private var ttsDraft = TTSConfig(provider: .fishAudio, voiceReplyMode: "voice_only_on_mic", fishModel: "s3-pro-free", fishReferenceId: "", fishSpeed: 1.08, openaiTtsBaseUrl: "", openaiTtsModel: "tts-1", openaiTtsVoice: "nova", edgeVoice: "zh-CN-XiaoyiNeural", macosPitch: 1.06)
    @State private var secretInputs: [String: String] = [:]
    @State private var previewText: String = ""
    @State private var showAdvanced = false
    @State private var loadedOnce = false
    @State private var brainSavedToast = false
    @State private var ttsSavedToast = false

    private var hasActiveBrainKey: Bool {
        switch brainDraft.provider {
        case .gemini: return bridge.secretsStatus.hasGeminiKey
        case .deepseek: return bridge.secretsStatus.hasDeepSeekKey
        case .qwen: return bridge.secretsStatus.hasQwenKey
        case .kimi: return bridge.secretsStatus.hasKimiKey
        case .minimax: return bridge.secretsStatus.hasMiniMaxKey
        case .zhipu: return bridge.secretsStatus.hasZhipuKey
        case .openai: return bridge.secretsStatus.hasOpenAIKey
        case .claude: return bridge.secretsStatus.hasClaudeKey
        }
    }

    private let labelWidth: CGFloat = 108

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                if !hasActiveBrainKey {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.accent)
                            .padding(.top, 1)
                        Text(L10n.zeroKeyOnboardingBanner(lang))
                            .font(.system(size: 11.2))
                            .foregroundStyle(theme.secondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(theme.accent.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(theme.accent.opacity(0.28), lineWidth: 0.7))
                }

                llmCard
                voiceCard

                Text(L10n.securityFootnote(lang))
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.tertiary)
                    .padding(.horizontal, 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .onAppear {
            if !loadedOnce {
                brainDraft = bridge.brainConfig
                ttsDraft = bridge.ttsConfig
                previewText = L10n.previewSampleDefault(lang)
                showAdvanced = initialShowAdvanced
                loadedOnce = true
            }
        }
        .onChange(of: bridge.brainConfig) { _, val in brainDraft = val }
        .onChange(of: bridge.ttsConfig) { _, val in ttsDraft = val }
        .onChange(of: bridge.language) { _, newLang in
            let defaults = [L10n.previewSampleDefault(.zh), L10n.previewSampleDefault(.en), L10n.previewSampleDefault(.ja)]
            if previewText.isEmpty || defaults.contains(previewText) {
                previewText = L10n.previewSampleDefault(newLang)
            }
            let edgeDefaults = [L10n.defaultEdgeVoice(.zh), L10n.defaultEdgeVoice(.en), L10n.defaultEdgeVoice(.ja)]
            if ttsDraft.edgeVoice.isEmpty || edgeDefaults.contains(ttsDraft.edgeVoice) {
                ttsDraft.edgeVoice = L10n.defaultEdgeVoice(newLang)
            }
        }
        .onChange(of: bridge.isConsoleVisible) { _, visible in
            if !visible {
                secretInputs.removeAll()
                revealedSecrets.removeAll()
            }
        }
        .onDisappear {
            secretInputs.removeAll()
            revealedSecrets.removeAll()
        }
    }

    private var llmCard: some View {
        CalmCard(theme: theme, padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.llmSection(lang))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.primary)

                settingsRow(L10n.fieldProvider(lang)) {
                    Picker("", selection: Binding(
                        get: { brainDraft.provider },
                        set: { selectBrainProvider($0) }
                    )) {
                        Text("Gemini").tag(BrainProvider.gemini)
                        Text("DeepSeek").tag(BrainProvider.deepseek)
                        Text(L10n.providerQwen(lang)).tag(BrainProvider.qwen)
                        Text(L10n.providerKimi(lang)).tag(BrainProvider.kimi)
                        Text(L10n.providerMiniMax(lang)).tag(BrainProvider.minimax)
                        Text(L10n.providerZhipu(lang)).tag(BrainProvider.zhipu)
                        Text(L10n.providerOpenAICompat(lang)).tag(BrainProvider.openai)
                        Text("Claude").tag(BrainProvider.claude)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                switch brainDraft.provider {
                case .gemini:
                    secretRow(fieldName: "geminiApiKey", hasKey: bridge.secretsStatus.hasGeminiKey, masked: bridge.secretsStatus.geminiMasked)
                    modelRow(presets: ["gemini-3.5-flash-lite", "gemini-3.1-flash-lite"])
                case .deepseek:
                    secretRow(fieldName: "deepseekApiKey", hasKey: bridge.secretsStatus.hasDeepSeekKey, masked: bridge.secretsStatus.deepseekMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://api.deepseek.com/v1", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["deepseek-chat", "deepseek-reasoner"])
                case .qwen:
                    secretRow(fieldName: "qwenApiKey", hasKey: bridge.secretsStatus.hasQwenKey, masked: bridge.secretsStatus.qwenMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://dashscope.aliyuncs.com/compatible-mode/v1", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["qwen-plus", "qwen-turbo", "qwen-max"])
                case .kimi:
                    secretRow(fieldName: "kimiApiKey", hasKey: bridge.secretsStatus.hasKimiKey, masked: bridge.secretsStatus.kimiMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://api.moonshot.cn/v1", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["kimi-k2", "moonshot-v1-8k"])
                case .minimax:
                    secretRow(fieldName: "minimaxApiKey", hasKey: bridge.secretsStatus.hasMiniMaxKey, masked: bridge.secretsStatus.minimaxMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://api.minimax.io/v1", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["MiniMax-M4", "MiniMax-M3.1-Flash", "MiniMax-M2.5"])
                case .zhipu:
                    secretRow(fieldName: "zhipuApiKey", hasKey: bridge.secretsStatus.hasZhipuKey, masked: bridge.secretsStatus.zhipuMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://open.bigmodel.cn/api/paas/v4", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["glm-4-flash", "glm-4-plus"])
                case .openai:
                    secretRow(fieldName: "openaiApiKey", hasKey: bridge.secretsStatus.hasOpenAIKey, masked: bridge.secretsStatus.openaiMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://api.openai.com/v1", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["gpt-4o-mini", "gpt-4.1-mini"])
                case .claude:
                    secretRow(fieldName: "claudeApiKey", hasKey: bridge.secretsStatus.hasClaudeKey, masked: bridge.secretsStatus.claudeMasked)
                    settingsRow("Base URL") {
                        CalmTextField(placeholder: "https://api.anthropic.com", text: $brainDraft.baseUrl, theme: theme, monospaced: true)
                    }
                    modelRow(presets: ["claude-sonnet-4-20250514", "claude-3-5-haiku-20241022"])
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.14)) { showAdvanced.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: showAdvanced ? "chevron.down" : "chevron.right")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(L10n.advancedOptions(lang))
                            .font(.system(size: 11.2, weight: .medium))
                        Spacer()
                    }
                    .foregroundStyle(theme.tertiary)
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if showAdvanced {
                    VStack(spacing: 10) {
                        settingsRowWithHint(L10n.fieldTemperature(lang), hint: L10n.hintTemperature(lang), popUpward: false) {
                            HStack(spacing: 10) {
                                CalmSlider(value: $brainDraft.temperature, range: 0.0...1.5, step: 0.05, theme: theme)
                                Text(String(format: "%.2f", brainDraft.temperature))
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(theme.secondary)
                                    .frame(width: 34, alignment: .trailing)
                            }
                        }
                        settingsRowWithHint(L10n.fieldHistoryTurns(lang), hint: L10n.hintHistoryTurns(lang), popUpward: false) {
                            HStack(spacing: 8) {
                                Text("\(brainDraft.maxHistoryTurns)")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(theme.primary)
                                Stepper("", value: $brainDraft.maxHistoryTurns, in: 2...30)
                                    .labelsHidden()
                                    .controlSize(.small)
                                Spacer()
                            }
                        }
                    }
                }

                Rectangle().fill(theme.hairline).frame(height: 0.7)

                HStack(spacing: 10) {
                    CalmOutlineButton(title: L10n.testConnection(lang), theme: theme) {
                        bridge.onTestBrainDraft(brainDraft)
                    }
                    brainTestStatusText
                    Spacer()
                    if brainSavedToast {
                        Text(L10n.savedToast(lang))
                            .font(.system(size: 10.8, weight: .medium))
                            .foregroundStyle(theme.accent)
                            .transition(.opacity)
                    }
                    CalmPrimaryButton(title: L10n.save(lang), theme: theme) {
                        bridge.onSaveBrainConfig(brainDraft)
                        withAnimation(.easeOut(duration: 0.16)) { brainSavedToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            withAnimation(.easeOut(duration: 0.25)) { brainSavedToast = false }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var brainTestStatusText: some View {
        switch bridge.brainTestState {
        case .idle:
            EmptyView()
        case .testing:
            HStack(spacing: 5) {
                ProgressView().controlSize(.mini)
                Text(L10n.testing(lang))
                    .font(.system(size: 11))
                    .foregroundStyle(theme.secondary)
            }
        case .ok(let ms, let msg):
            Text("\(ms)ms")
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundStyle(theme.secondary)
                .help(msg)
        case .failed(let err):
            Text(err)
                .font(.system(size: 11))
                .foregroundStyle(theme.danger)
                .lineLimit(1)
                .help(err)
        }
    }

    private var voiceCard: some View {
        CalmCard(theme: theme, padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L10n.voiceSection(lang))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(theme.primary)
                    Spacer()
                    if let msg = bridge.ttsPreviewMessage, !msg.isEmpty {
                        Text(msg)
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.tertiary)
                            .lineLimit(1)
                    }
                }

                CalmSegmented(
                    items: [
                        (.fishAudio, "Fish Audio"),
                        (.openaiTTS, "OpenAI TTS"),
                        (.edgeTTS, L10n.providerEdge(lang)),
                        (.macosSpeech, L10n.providerSystem(lang))
                    ],
                    selection: $ttsDraft.provider,
                    theme: theme
                )

                switch ttsDraft.provider {
                case .fishAudio:
                    secretRow(fieldName: "fishApiKey", hasKey: bridge.secretsStatus.hasFishKey, masked: bridge.secretsStatus.fishMasked)
                    settingsRow(L10n.fieldModel(lang)) {
                        CalmTextField(placeholder: "s3-pro-free", text: $ttsDraft.fishModel, theme: theme, monospaced: true)
                    }
                    settingsRow(L10n.fieldVoiceID(lang)) {
                        CalmTextField(placeholder: "reference_id", text: $ttsDraft.fishReferenceId, theme: theme, monospaced: true)
                    }
                    settingsRow(L10n.fieldSpeed(lang)) {
                        HStack(spacing: 10) {
                            CalmSlider(value: $ttsDraft.fishSpeed, range: 0.7...1.4, step: 0.02, theme: theme)
                            Text(String(format: "%.2f×", ttsDraft.fishSpeed))
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(theme.secondary)
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                case .openaiTTS:
                    secretRow(fieldName: "openaiTtsApiKey", hasKey: bridge.secretsStatus.hasOpenAITTSKey, masked: bridge.secretsStatus.openaiTtsMasked)
                    settingsRow(L10n.fieldBaseURL(lang)) {
                        CalmTextField(placeholder: "https://api.openai.com/v1", text: $ttsDraft.openaiTtsBaseUrl, theme: theme, monospaced: true)
                    }
                    settingsRow(L10n.fieldModel(lang)) {
                        CalmTextField(placeholder: "tts-1", text: $ttsDraft.openaiTtsModel, theme: theme, monospaced: true)
                    }
                    settingsRow(L10n.fieldVoice(lang)) {
                        CalmTextField(placeholder: "nova", text: $ttsDraft.openaiTtsVoice, theme: theme, monospaced: true)
                    }
                case .edgeTTS:
                    settingsRow(L10n.fieldVoice(lang)) {
                        CalmTextField(placeholder: L10n.defaultEdgeVoice(lang), text: $ttsDraft.edgeVoice, theme: theme, monospaced: true)
                    }
                    settingsRow("") {
                        Text(L10n.noKeyNeeded(lang))
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.tertiary)
                    }
                case .macosSpeech:
                    settingsRow(L10n.fieldPitch(lang)) {
                        HStack(spacing: 10) {
                            CalmSlider(value: $ttsDraft.macosPitch, range: 0.7...1.4, step: 0.02, theme: theme)
                            Text(String(format: "%.2f", ttsDraft.macosPitch))
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(theme.secondary)
                                .frame(width: 34, alignment: .trailing)
                        }
                    }
                    settingsRow("") {
                        Text(L10n.noKeyNeeded(lang))
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.tertiary)
                    }
                }

                settingsRowWithHint(L10n.replyMode(lang), hint: L10n.hintReplyMode(lang)) {
                    CalmSegmented(
                        items: [
                            ("voice_only_on_mic", L10n.replyModeMic(lang)),
                            ("always", L10n.replyModeAlways(lang)),
                            ("off", L10n.replyModeOff(lang))
                        ],
                        selection: $ttsDraft.voiceReplyMode,
                        theme: theme
                    )
                }

                Rectangle().fill(theme.hairline).frame(height: 0.7)

                HStack(spacing: 8) {
                    CalmTextField(placeholder: L10n.previewSampleDefault(lang), text: $previewText, theme: theme)
                    Button {
                        bridge.onPreviewTTSDraft(ttsDraft, previewText)
                    } label: {
                        HStack(spacing: 5) {
                            if bridge.ttsPreviewBusy { ProgressView().controlSize(.mini) }
                            Text(L10n.previewVoice(lang))
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(theme.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6.5)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.white.opacity(0.04)))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.hairline, lineWidth: 0.8))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if ttsSavedToast {
                        Text(L10n.savedToast(lang))
                            .font(.system(size: 10.8, weight: .medium))
                            .foregroundStyle(theme.accent)
                            .transition(.opacity)
                    }

                    CalmPrimaryButton(title: L10n.save(lang), theme: theme) {
                        bridge.onSaveTTSConfig(ttsDraft)
                        withAnimation(.easeOut(duration: 0.16)) { ttsSavedToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            withAnimation(.easeOut(duration: 0.25)) { ttsSavedToast = false }
                        }
                    }
                }
            }
        }
    }

    private func settingsRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 11.5))
                .foregroundStyle(theme.secondary)
                .frame(width: labelWidth, alignment: .leading)
                .lineLimit(1)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func settingsRowWithHint<Content: View>(_ label: String, hint: String, popUpward: Bool = true, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
                InfoHintView(text: hint, theme: theme, popUpward: popUpward)
            }
            .frame(width: labelWidth, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func modelRow(presets: [String]) -> some View {
        settingsRow(L10n.fieldModel(lang)) {
            VStack(alignment: .leading, spacing: 6) {
                CalmTextField(placeholder: presets.first ?? "", text: $brainDraft.model, theme: theme, monospaced: true)
                HStack(spacing: 6) {
                    ForEach(presets, id: \.self) { p in
                        let active = brainDraft.model == p
                        Button {
                            brainDraft.model = p
                        } label: {
                            Text(p)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(active ? theme.accent : theme.tertiary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(active ? 0.08 : 0.03)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func secretRow(fieldName: String, hasKey: Bool, masked: String) -> some View {
        let isRevealed = revealedSecrets[fieldName] != nil
        let binding = Binding<String>(
            get: { secretInputs[fieldName] ?? "" },
            set: { secretInputs[fieldName] = $0 }
        )
        let hasDraft = !binding.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return settingsRow(L10n.fieldAPIKey(lang)) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if isRevealed, let plain = revealedSecrets[fieldName], binding.wrappedValue.isEmpty {
                        Text(plain)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(theme.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.field))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.accent.opacity(0.45), lineWidth: 0.7))
                    } else {
                        SecureField(hasKey ? L10n.keyReplacePlaceholder(lang) : L10n.keyPastePlaceholder(lang), text: binding)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(theme.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.field))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
                    }

                    Button {
                        if isRevealed {
                            revealedSecrets.removeValue(forKey: fieldName)
                        } else if hasKey {
                            let raw = bridge.onRevealSecret(fieldName)
                            if !raw.isEmpty { revealedSecrets[fieldName] = raw }
                        }
                    } label: {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .font(.system(size: 11.5))
                            .foregroundStyle(hasKey || isRevealed ? theme.secondary : theme.disabled)
                            .frame(width: 26, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasKey && !isRevealed)
                    .help(L10n.keyRevealHelp(lang))

                    if hasDraft {
                        Button {
                            let val = binding.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !val.isEmpty else { return }
                            bridge.onSaveSecret(fieldName, val)
                            secretInputs[fieldName] = ""
                            revealedSecrets.removeValue(forKey: fieldName)
                        } label: {
                            Text(L10n.save(lang))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(theme.accentInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5.5)
                                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.accent))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(isRevealed ? L10n.keyVisibleNow(lang) : (hasKey ? L10n.keyConfigured(masked, lang) : L10n.keyNotSet(lang)))
                    .font(.system(size: 10))
                    .foregroundStyle(theme.tertiary)
            }
        }
    }

    private func selectBrainProvider(_ provider: BrainProvider) {
        revealedSecrets.removeAll()
        brainDraft.provider = provider
        let defaults = HakimiChatEngine.defaultEndpointAndModel(for: provider)
        let knownOfficialBases: Set<String> = [
            "",
            "https://api.deepseek.com/v1",
            "https://dashscope.aliyuncs.com/compatible-mode/v1",
            "https://api.moonshot.cn/v1",
            "https://api.moonshot.ai/v1",
            "https://api.minimax.io/v1",
            "https://api-us.minimax.io/v1",
            "https://open.bigmodel.cn/api/paas/v4",
            "https://api.openai.com/v1",
            "https://api.anthropic.com"
        ]
        let curBase = brainDraft.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        if provider == .gemini {
            brainDraft.baseUrl = ""
        } else if curBase.isEmpty || knownOfficialBases.contains(curBase) {
            brainDraft.baseUrl = defaults.baseUrl
        }
        let m = brainDraft.model.lowercased()
        switch provider {
        case .gemini:
            if !m.contains("gemini") { brainDraft.model = defaults.model }
        case .deepseek:
            if !m.contains("deepseek") { brainDraft.model = defaults.model }
        case .qwen:
            if !m.contains("qwen") { brainDraft.model = defaults.model }
        case .kimi:
            if !m.contains("kimi") && !m.contains("moonshot") { brainDraft.model = defaults.model }
        case .minimax:
            if !m.contains("minimax") { brainDraft.model = defaults.model }
        case .zhipu:
            if !m.contains("glm") { brainDraft.model = defaults.model }
        case .openai:
            if m.contains("gemini") || m.contains("claude") || m.contains("deepseek") || m.contains("qwen") || m.contains("kimi") || m.contains("moonshot") || m.contains("minimax") || m.contains("glm") {
                brainDraft.model = defaults.model
            }
        case .claude:
            if !m.contains("claude") { brainDraft.model = "claude-sonnet-4-20250514" }
        }
    }
}

// MARK: - Tab 3: Persona, Collapsible 3-Row Voice Lines, + Add Custom, Honest Theme

private struct CalmPersonaTabView: View {
    @ObservedObject var bridge: ConsoleBridge
    @ObservedObject var clock: ConsoleClock
    let theme: CalmTheme
    let lang: AppLanguage

    @State private var promptDraft: String = ""
    @State private var promptLoaded: Bool = false
    @State private var selectedCategory: String = "all"
    @State private var dialogueDrafts: [String: String] = [:]
    @State private var isExpandedAllLines: Bool = false
    @State private var showAddDialogueSheet: Bool = false
    @State private var showNewPersonaSheet: Bool = false
    @State private var editingCustomPersona: PersonaPreset? = nil
    @State private var pendingDeletePersona: PersonaPreset? = nil
    @State private var promptSavedToast: Bool = false

    private var isPromptDirty: Bool {
        promptLoaded && promptDraft != bridge.systemPromptText
    }

    private var categoryKeys: [String] {
        let preferred = ["greeting", "petting", "hiss", "daily", "alarm", "companion"]
        let existing = Set(bridge.dialogueEntries.map(\.category))
        let ordered = preferred.filter { existing.contains($0) }
        let extras = existing.subtracting(ordered).sorted()
        return ["all"] + ordered + extras
    }

    private var filteredEntries: [DialogueEntry] {
        if selectedCategory == "all" { return bridge.dialogueEntries }
        return bridge.dialogueEntries.filter { $0.category == selectedCategory }
    }

    private var visibleEntries: [DialogueEntry] {
        isExpandedAllLines ? filteredEntries : Array(filteredEntries.prefix(3))
    }

    private var dirtyCount: Int {
        bridge.dialogueEntries.filter(\.isDirty).count
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                personaCard
                voiceLinesCard
                appearanceCard
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .onAppear {
            if !promptLoaded {
                promptDraft = bridge.systemPromptText
                promptLoaded = true
            }
            syncDialogueDrafts()
        }
        .onChange(of: bridge.systemPromptText) { _, val in promptDraft = val }
        .onChange(of: bridge.dialogueEntries) { _, _ in syncDialogueDrafts() }
        .sheet(isPresented: $showAddDialogueSheet) {
            AddDialogueSheet(
                theme: theme,
                lang: lang,
                onAdd: { category, eventKey, text in
                    bridge.onAddCustomDialogue(category, eventKey, text)
                    showAddDialogueSheet = false
                },
                onCancel: { showAddDialogueSheet = false }
            )
        }
        .sheet(isPresented: $showNewPersonaSheet) {
            CustomPersonaSheet(
                mode: .create(copySourcePrompt: promptDraft.isEmpty ? bridge.systemPromptText : promptDraft),
                theme: theme,
                lang: lang,
                onCreate: { name, summary, prompt in
                    bridge.onAddCustomPersona(name, summary, prompt)
                    promptDraft = prompt
                    showNewPersonaSheet = false
                },
                onRename: { _, _, _ in },
                onCancel: { showNewPersonaSheet = false }
            )
        }
        .sheet(item: $editingCustomPersona) { target in
            CustomPersonaSheet(
                mode: .rename(target),
                theme: theme,
                lang: lang,
                onCreate: { _, _, _ in },
                onRename: { id, name, summary in
                    bridge.onUpdateCustomPersona(id, name, summary)
                    editingCustomPersona = nil
                },
                onCancel: { editingCustomPersona = nil }
            )
        }
        .onChange(of: bridge.activePersonaId) { _, _ in
            selectedCategory = "all"
            isExpandedAllLines = false
        }
        .alert(
            pendingDeletePersona.map { L10n.confirmDeletePersonaTitle($0.name, lang) } ?? "",
            isPresented: Binding(
                get: { pendingDeletePersona != nil },
                set: { if !$0 { pendingDeletePersona = nil } }
            ),
            presenting: pendingDeletePersona
        ) { target in
            Button(L10n.cancel(lang), role: .cancel) { pendingDeletePersona = nil }
            Button(L10n.delete(lang), role: .destructive) {
                bridge.onDeleteCustomPersona(target.id)
                pendingDeletePersona = nil
            }
        } message: { _ in
            Text(L10n.confirmDeletePersonaMessage(lang))
        }
    }

    private func syncDialogueDrafts() {
        for entry in bridge.dialogueEntries {
            if dialogueDrafts[entry.id] == nil || (!entry.isDirty && dialogueDrafts[entry.id] != entry.text) {
                dialogueDrafts[entry.id] = entry.text
            }
        }
    }

    private var personaCard: some View {
        let builtIns = bridge.personaPresets.filter(\.isBuiltIn)
        let customs = bridge.personaPresets.filter { !$0.isBuiltIn }
        let activePersona = bridge.personaPresets.first(where: { $0.id == bridge.activePersonaId })
        let isCustomActive = activePersona.map { !$0.isBuiltIn } ?? false

        return CalmCard(theme: theme, padding: 13) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text(L10n.personaSection(lang))
                        .font(.system(size: 12.2, weight: .semibold))
                        .foregroundStyle(theme.primary)
                    Spacer()
                    Button {
                        showNewPersonaSheet = true
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(L10n.addCustomPersona(lang))
                                .font(.system(size: 10.8, weight: .medium))
                        }
                        .foregroundStyle(theme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.accent.opacity(0.12)))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                if !bridge.personaPresets.isEmpty {
                    HStack(spacing: 8) {
                        Picker("", selection: Binding(
                            get: { bridge.activePersonaId },
                            set: { newId in
                                bridge.onSelectPersonaPreset(newId)
                                if let preset = bridge.personaPresets.first(where: { $0.id == newId }) {
                                    promptDraft = preset.systemPrompt
                                }
                            }
                        )) {
                            ForEach(builtIns) { preset in
                                Text(L10n.personaName(preset, lang)).tag(preset.id)
                            }
                            if !customs.isEmpty {
                                Divider()
                                ForEach(customs) { preset in
                                    Text(preset.name).tag(preset.id)
                                }
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .fixedSize(horizontal: true, vertical: false)

                        if let active = activePersona {
                            if isCustomActive {
                                if !active.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text(active.summary)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(theme.tertiary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button {
                                    editingCustomPersona = active
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(theme.secondary)
                                        .frame(width: 24, height: 22)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help(L10n.personaRenameHelp(lang))

                                Button {
                                    pendingDeletePersona = active
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(theme.danger)
                                        .frame(width: 24, height: 22)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help(L10n.personaDeleteHelp(lang))
                            } else {
                                Text(L10n.personaSummary(active, lang))
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(theme.tertiary)
                                    .lineLimit(1)
                                Spacer()
                                Button {} label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(theme.tertiary.opacity(0.45))
                                        .frame(width: 24, height: 22)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(true)
                                .help(L10n.personaBuiltInNoDeleteHelp(lang))
                            }
                        }
                    }
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $promptDraft)
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.primary)
                        .scrollContentBackground(.hidden)
                        .padding(7)
                        .frame(height: 144)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(theme.field))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(isPromptDirty ? theme.accent.opacity(0.45) : theme.hairline, lineWidth: isPromptDirty ? 0.9 : 0.7)
                        )
                    if isCustomActive && promptDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(L10n.personaPromptPlaceholder(lang))
                            .font(.system(size: 11.2))
                            .foregroundStyle(theme.tertiary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .allowsHitTesting(false)
                    }
                }

                HStack {
                    if isCustomActive {
                        Text(L10n.personaCustomBadge(lang))
                            .font(.system(size: 10.6))
                            .foregroundStyle(theme.tertiary)
                    } else {
                        Button {
                            bridge.onResetSystemPrompt()
                        } label: {
                            Text(L10n.reset(lang))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondary)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 3)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    if promptSavedToast {
                        Text(L10n.savedToast(lang))
                            .font(.system(size: 10.8, weight: .medium))
                            .foregroundStyle(theme.accent)
                            .transition(.opacity)
                    }

                    CalmPrimaryButton(
                        title: L10n.save(lang),
                        theme: theme,
                        disabled: !isPromptDirty && !promptSavedToast
                    ) {
                        bridge.onSaveSystemPrompt(promptDraft)
                        withAnimation(.easeOut(duration: 0.16)) { promptSavedToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            withAnimation(.easeOut(duration: 0.25)) { promptSavedToast = false }
                        }
                    }
                }
            }
        }
    }

    private var voiceLinesCard: some View {
        CalmCard(theme: theme, padding: 13) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(L10n.voiceLinesSection(lang))
                        .font(.system(size: 12.2, weight: .semibold))
                        .foregroundStyle(theme.primary)
                    InfoHintView(text: L10n.hintVoiceLinesUsage(lang), theme: theme)
                    Text("\(bridge.dialogueEntries.count)")
                        .font(.system(size: 10.8, design: .monospaced))
                        .foregroundStyle(theme.tertiary)
                    if dirtyCount > 0 {
                        Text(L10n.dirtyCount(dirtyCount, lang))
                            .font(.system(size: 10.2))
                            .foregroundStyle(theme.accent)
                    }
                    Spacer()

                    Button {
                        showAddDialogueSheet = true
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(L10n.addCustomLine(lang))
                                .font(.system(size: 10.8, weight: .medium))
                        }
                        .foregroundStyle(theme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.accent.opacity(0.12)))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                if !bridge.dialogueEntries.isEmpty {
                    // Underline category filter tabs
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(categoryKeys, id: \.self) { key in
                                let active = selectedCategory == key
                                let label = key == "all" ? L10n.categoryAll(lang) : L10n.dialogueCategory(key, lang)
                                Button {
                                    selectedCategory = key
                                } label: {
                                    VStack(spacing: 3) {
                                        Text(label)
                                            .font(.system(size: 11, weight: active ? .semibold : .regular))
                                            .foregroundStyle(active ? theme.primary : theme.tertiary)
                                        Rectangle()
                                            .fill(active ? theme.accent : Color.clear)
                                            .frame(height: 1.5)
                                    }
                                    .padding(.vertical, 1)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Rectangle().fill(theme.hairline).frame(height: 0.7)
                }

                if let deletedTitle = bridge.lastDeletedDialogueTitle {
                    HStack(spacing: 8) {
                        Text(L10n.deletedUndoBanner(deletedTitle, lang))
                            .font(.system(size: 10.8))
                            .foregroundStyle(theme.secondary)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            bridge.onUndoLastDialogueDelete()
                        } label: {
                            Text(L10n.undo(lang))
                                .font(.system(size: 10.8, weight: .semibold))
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(theme.accent.opacity(0.14)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.white.opacity(0.04)))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
                }

                if bridge.dialogueEntries.isEmpty {
                    Text(L10n.emptyCustomVoiceLines(lang))
                        .font(.system(size: 11.2))
                        .foregroundStyle(theme.tertiary)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.field))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(theme.hairline, lineWidth: 0.7))
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(visibleEntries.enumerated()), id: \.element.id) { idx, entry in
                            dialogueRow(entry)
                            if idx < visibleEntries.count - 1 {
                                Rectangle().fill(theme.hairline).frame(height: 0.7)
                            }
                        }
                    }
                }

                if filteredEntries.count > 3 || dirtyCount > 0 || bridge.deletedBuiltInCount > 0 || (bridge.batchRerecordProgress != nil && !(bridge.batchRerecordProgress?.isEmpty ?? true)) {
                    Rectangle().fill(theme.hairline).frame(height: 0.7)
                    HStack(spacing: 8) {
                        if dirtyCount > 0 {
                            Button {
                                bridge.onBatchRerecordDirty()
                            } label: {
                                Text(L10n.rerecordDirty(dirtyCount, lang))
                                    .font(.system(size: 10.8, weight: .semibold))
                                    .foregroundStyle(theme.accentInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4.5)
                                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.accent))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        if bridge.deletedBuiltInCount > 0 {
                            CalmOutlineButton(title: L10n.restoreDefaultLines(lang), theme: theme) {
                                bridge.onRestoreDefaultDialogues()
                            }
                        }
                        if let progress = bridge.batchRerecordProgress, !progress.isEmpty {
                            Text(progress)
                                .font(.system(size: 10.5))
                                .foregroundStyle(theme.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        if filteredEntries.count > 3 {
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    isExpandedAllLines.toggle()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(isExpandedAllLines ? L10n.collapseLines(lang) : L10n.expandAllLines(filteredEntries.count, lang))
                                        .font(.system(size: 10.8, weight: .medium))
                                    Image(systemName: isExpandedAllLines ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 8.8, weight: .semibold))
                                }
                                .foregroundStyle(theme.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func dialogueRow(_ entry: DialogueEntry) -> some View {
        let draftBinding = Binding<String>(
            get: { dialogueDrafts[entry.id] ?? entry.text },
            set: { newVal in
                dialogueDrafts[entry.id] = newVal
                bridge.onUpdateDialogueText(entry.id, newVal)
            }
        )
        let title = L10n.dialogueTitle(titleKey: entry.titleKey, filename: entry.id, lang)
        let needsSynth = entry.isDirty || !entry.hasAudioFile

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 11.6, weight: .medium))
                    .foregroundStyle(theme.primary)
                    .lineLimit(1)
                    .help(entry.id)

                if entry.isCustom {
                    Text(L10n.customBadge(lang))
                        .font(.system(size: 9.5))
                        .foregroundStyle(theme.tertiary)
                }

                if entry.isDirty {
                    Circle()
                        .fill(theme.accent)
                        .frame(width: 5, height: 5)
                }

                if !entry.hasAudioFile {
                    Text(L10n.missingAudio(lang))
                        .font(.system(size: 9.8))
                        .foregroundStyle(theme.danger)
                }

                Spacer()

                // Single smart Play button (auto-synthesizes & plays when modified/missing; right-click to force re-synth!)
                Button {
                    bridge.onPlayDialogueClip(entry.id)
                } label: {
                    if entry.isRecording {
                        ProgressView().controlSize(.mini).frame(width: 24, height: 20)
                    } else {
                        HStack(spacing: 3) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 9.8))
                            if needsSynth {
                                Circle()
                                    .fill(theme.accent)
                                    .frame(width: 4, height: 4)
                            }
                        }
                        .foregroundStyle(needsSynth ? theme.accent : theme.secondary)
                        .frame(width: 24, height: 20)
                        .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
                .disabled(entry.isRecording)
                .help(needsSynth ? L10n.generateAndPlayHelp(lang) : L10n.playHelp(lang))
                .contextMenu {
                    Button(L10n.forceRerecordMenu(lang)) {
                        let current = dialogueDrafts[entry.id] ?? entry.text
                        bridge.onRerecordDialogueClip(entry.id, current)
                    }
                }

                // Allow deleting ANY dialogue line (built-in or custom; built-ins stay recoverable via Restore Defaults!)
                Button {
                    bridge.onDeleteCustomDialogue(entry.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 9.5))
                        .foregroundStyle(theme.tertiary)
                        .frame(width: 22, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L10n.delete(lang))
            }

            TextField("", text: draftBinding, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...2)
                .font(.system(size: 11.2))
                .foregroundStyle(theme.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.field))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(needsSynth ? theme.accent.opacity(0.45) : theme.hairline, lineWidth: 0.7)
                )
        }
        .padding(.vertical, 6)
    }

    private var appearanceCard: some View {
        CalmCard(theme: theme, padding: 13) {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.appearanceSection(lang))
                    .font(.system(size: 12.2, weight: .semibold))
                    .foregroundStyle(theme.primary)

                // Scale + Dual Voice / SFX Volume
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Text(L10n.fieldScale(lang))
                            .font(.system(size: 11))
                            .foregroundStyle(theme.secondary)
                            .frame(width: 34, alignment: .leading)
                        CalmSlider(
                            value: Binding(get: { bridge.petScale }, set: { bridge.onSetScale($0) }),
                            range: 0.7...1.4,
                            step: 0.05,
                            theme: theme
                        )
                        Text(String(format: "%.1f×", bridge.petScale))
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(theme.secondary)
                            .frame(width: 34, alignment: .trailing)
                    }

                    HStack(spacing: 14) {
                        HStack(spacing: 6) {
                            Text(L10n.fieldVoiceVolumeShort(lang))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondary)
                            CalmSlider(
                                value: Binding(get: { bridge.voiceVolume }, set: { bridge.onSetVoiceVolume($0) }),
                                range: 0.0...1.0,
                                step: 0.02,
                                theme: theme
                            )
                            Text("\(Int(round(bridge.voiceVolume * 100)))%")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(theme.secondary)
                                .frame(width: 32, alignment: .trailing)
                        }

                        HStack(spacing: 6) {
                            Text(L10n.fieldSfxVolumeShort(lang))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondary)
                            CalmSlider(
                                value: Binding(get: { bridge.sfxVolume }, set: { bridge.onSetSfxVolume($0) }),
                                range: 0.0...1.0,
                                step: 0.02,
                                theme: theme
                            )
                            Text("\(Int(round(bridge.sfxVolume * 100)))%")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(theme.secondary)
                                .frame(width: 32, alignment: .trailing)
                        }
                    }
                }

                Rectangle().fill(theme.hairline).frame(height: 0.7)

                HStack {
                    Button { bridge.onOpenAssetsFolder() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "folder")
                                .font(.system(size: 10.5, weight: .medium))
                            Text(L10n.openAssets(lang))
                                .font(.system(size: 11.2, weight: .medium))
                        }
                        .foregroundStyle(theme.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Color.white.opacity(0.09), lineWidth: 0.7))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }
        }
    }
}

// MARK: - AppKit Window Controller (520 x 640)

@MainActor
private final class FocusableConsoleWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class ControlConsoleWindowController: NSObject, NSWindowDelegate {
    private let bridge: ConsoleBridge
    private let clock = ConsoleClock()
    private var panel: FocusableConsoleWindow?

    private let windowSize = NSSize(width: 520, height: 690)

    init(bridge: ConsoleBridge) {
        self.bridge = bridge
        super.init()
    }

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func show(initialTab: Int = 0) {
        clock.previewHintKey = nil
        clock.selectedTab = max(0, min(2, initialTab))
        let target = ensurePanel()
        bridge.isConsoleVisible = true
        clock.start()
        NSApp.activate(ignoringOtherApps: true)
        target.makeKeyAndOrderFront(nil)
    }

    func hide() {
        clock.stop()
        bridge.isConsoleVisible = false
        panel?.orderOut(nil)
    }

    /// Offline Retina preview renderer for QA inspection (supports optional `previewHintKey` and `scale`).
    func renderTabPreview(tab: Int, to path: String, previewHintKey: String? = nil, height: CGFloat? = nil, showAdvanced: Bool = false, scale: CGFloat = 2.0) {
        let clampedTab = max(0, min(2, tab))
        let renderSize = NSSize(width: windowSize.width, height: height ?? windowSize.height)
        let previewClock = ConsoleClock()
        previewClock.now = Date()
        previewClock.selectedTab = clampedTab
        previewClock.previewHintKey = previewHintKey
        let hosting = NSHostingView(rootView: ControlConsoleRootView(
            bridge: bridge,
            clock: previewClock,
            onClose: {},
            consoleHeight: renderSize.height,
            initialShowAdvanced: showAdvanced
        ))
        hosting.frame = NSRect(origin: .zero, size: renderSize)

        let offscreen = NSWindow(
            contentRect: NSRect(x: -5000, y: -5000, width: renderSize.width, height: renderSize.height),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        offscreen.isOpaque = false
        offscreen.backgroundColor = .clear
        offscreen.contentView = hosting
        offscreen.layoutIfNeeded()
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.12))

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(renderSize.width * scale),
            pixelsHigh: Int(renderSize.height * scale),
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
        rep.size = renderSize
        hosting.cacheDisplay(in: hosting.bounds, to: rep)

        if let png = rep.representation(using: .png, properties: [:]) {
            let url = URL(fileURLWithPath: path)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? png.write(to: url, options: .atomic)
        }
        offscreen.close()
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        clock.stop()
        bridge.isConsoleVisible = false
    }

    // MARK: - Private

    private func ensurePanel() -> FocusableConsoleWindow {
        if let existing = panel { return existing }

        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let origin = NSPoint(
            x: round(visible.midX - windowSize.width * 0.5),
            y: round(visible.midY - windowSize.height * 0.5)
        )

        let p = FocusableConsoleWindow(
            contentRect: NSRect(origin: origin, size: windowSize),
            styleMask: [.borderless, .closable],
            backing: .buffered,
            defer: false
        )
        p.level = .normal
        p.isMovableByWindowBackground = true
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        p.delegate = self

        let hosting = NSHostingView(rootView: ControlConsoleRootView(
            bridge: bridge,
            clock: clock,
            onClose: { [weak self] in
                self?.hide()
            }
        ))
        hosting.frame = NSRect(origin: .zero, size: windowSize)
        p.contentView = hosting
        panel = p
        return p
    }
}
