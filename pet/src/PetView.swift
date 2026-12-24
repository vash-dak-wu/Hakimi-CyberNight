import AppKit
import CoreGraphics
import Foundation

// MARK: - Custom 11-Pose 60fps Articulated Pixel Pet View (with Interactive Nudge Bubble Buttons!)

final class HakimiPetView: NSView {
    var currentPack: PoseSpritePack?
    var currentState: PetState = .rest
    var currentMode: String = "sunny"
    var currentWorld: String = "showa"
    var currentLanguage: AppLanguage = .zh
    var petScale: CGFloat = 1.0

    var animTime: Double = 0
    var tailPhase: Double = 0
    var tailFreqCurrent: Double = 6.4
    var tailAmpCurrent: Double = 0.24
    var tailSpeedBoostTimer: Double = 0
    var poseTransitionTimer: Double = 0
    var eyePhase: EyePhase = .open
    var happyEyesTimer: Double = 0
    var earTwitchTimer: Double = 0
    var hissTimer: Double = 0
    var clickPopTimer: Double = 0
    var particles: [Particle] = []

    var bubbleFullText: String?
    var bubbleVisibleChars: Int = 0
    var bubbleTypeTimer: Double = 0
    var bubbleFadeInTimer: Double = 0
    var bubbleAlpha: CGFloat = 0
    var bubbleRemaining: Double = 0

    enum BubbleActionMode: Equatable {
        case none
        case nudge
        case alarmRinging(hasPostAckChecks: Bool)
        case checkIn
    }

    // Interactive bubble action buttons (nudge / ringing alarm / random check-in)
    var bubbleActionMode: BubbleActionMode = .none
    var nudgeActionActive: Bool {
        get { bubbleActionMode != .none }
        set { bubbleActionMode = newValue ? .nudge : .none }
    }
    var nudgePrimaryRect: NSRect = .zero
    var nudgeSecondaryRect: NSRect = .zero
    var nudgeDismissRect: NSRect = .zero
    var bubbleHeaderConsoleRect: NSRect = .zero
    private(set) var lastSpriteHitRect: NSRect = .zero
    private(set) var lastBubbleHitRect: NSRect = .zero

    let perchLineYInView: CGFloat = 24.0
    let bubbleAreaHeight: CGFloat = 148.0

    var onClick: (() -> Void)?
    var onNudgeReturnClick: (() -> Void)?
    var onNudgeSnoozeClick: ((NSRect) -> Void)?
    var onNudgeDismissClick: (() -> Void)?
    var onOpenConsoleFromBubble: (() -> Void)?
    var onDragBegan: ((NSPoint) -> Void)?
    var onDragged: ((NSPoint) -> Void)?
    var onDragEnded: (() -> Void)?
    var onRightClick: ((NSEvent) -> Void)?

    private var mouseDownScreenPoint: NSPoint = .zero
    private var mouseDownLocalPoint: NSPoint = .zero
    private var pointerDownInteractive = false
    private var didDrag = false
    private var tightAlphaRectCache: [ObjectIdentifier: NSRect] = [:]

    override var isFlipped: Bool { false }

    /// Computes normalized (0...1, bottom-left origin) tight alpha bounding box of a sprite image, cached per NSImage.
    private func normalizedAlphaBounds(for image: NSImage) -> NSRect? {
        let key = ObjectIdentifier(image)
        if let cached = tightAlphaRectCache[key] { return cached }
        var proposed = NSRect(origin: .zero, size: image.size)
        guard let cg = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil) else { return nil }
        let w = cg.width, h = cg.height
        guard w > 0 && h > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        var minX = w, maxX = -1, minY = h, maxY = -1
        for y in 0..<h {
            let rowOff = y * w * 4
            for x in 0..<w {
                if pixels[rowOff + x * 4 + 3] > 20 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX >= minX && maxY >= minY else { return nil }
        // CGContext bitmap row 0 is top; convert to AppKit bottom-left normalized coordinates
        let normMinX = CGFloat(minX) / CGFloat(w)
        let normMaxX = CGFloat(maxX + 1) / CGFloat(w)
        let normMinY = CGFloat(h - 1 - maxY) / CGFloat(h)
        let normMaxY = CGFloat(h - minY) / CGFloat(h)
        let rect = NSRect(x: normMinX, y: normMinY, width: normMaxX - normMinX, height: normMaxY - normMinY)
        tightAlphaRectCache[key] = rect
        return rect
    }

    private func computeTightSpriteHitRect(for pack: PoseSpritePack, drawRect: NSRect) -> NSRect {
        let baseRect: NSRect
        if let norm = normalizedAlphaBounds(for: pack.body) {
            baseRect = NSRect(
                x: drawRect.minX + norm.minX * drawRect.width,
                y: drawRect.minY + norm.minY * drawRect.height,
                width: norm.width * drawRect.width,
                height: norm.height * drawRect.height
            )
        } else {
            let padX = drawRect.width * 0.14
            let bottomY = drawRect.minY + pack.perchBaselineArtPx * petScale
            let topY = drawRect.minY + pack.headTopArtPx * petScale
            baseRect = NSRect(
                x: drawRect.minX + padX,
                y: bottomY,
                width: max(36, drawRect.width - padX * 2),
                height: max(36, topY - bottomY)
            )
        }
        let expanded = baseRect.insetBy(dx: -5, dy: -4)
        return expanded.intersection(drawRect)
    }

    var showHeaderConsoleButton: Bool = false

    private var shouldShowHeaderConsolePill: Bool {
        if showHeaderConsoleButton { return true }
        guard let text = bubbleFullText else { return false }
        return text.contains("「控制台」→") || text.contains("Click Console →") || text.contains("「コンソール」→")
    }

    private func computeBubbleOuterRect(fullText: String, ahogeTopY: CGFloat, headCenterX: CGFloat) -> NSRect {
        let maxTextW = bounds.width - 36
        let font = NSFont.systemFont(ofSize: 12.0, weight: .medium)
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 3.0
        para.alignment = .left
        let textAttrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: para]
        let measureRect = NSString(string: fullText).boundingRect(
            with: NSSize(width: maxTextW, height: 92),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: textAttrs
        )
        let hasActionButtons = (bubbleActionMode != .none)
        let padX: CGFloat = 12
        let padBottom: CGFloat = 9
        let headerH: CGFloat = 19
        let buttonRowH: CGFloat = hasActionButtons ? 30 : 0
        let minBubbleW: CGFloat = hasActionButtons ? 286 : (shouldShowHeaderConsolePill ? 240 : 146)
        let bW = floor(max(minBubbleW, min(bounds.width - 12, ceil(measureRect.width) + padX * 2)))
        let bH = floor(min(bubbleAreaHeight - 8, ceil(measureRect.height) + padBottom + headerH + buttonRowH + 9))
        let bX = floor(max(6, min(bounds.width - bW - 6, headCenterX - bW * 0.5)))
        let bY = floor(min(bounds.height - bH - 4, ahogeTopY + 11))
        return NSRect(x: bX, y: bY, width: bW, height: bH)
    }

    /// Synchronously refreshes `lastSpriteHitRect` & `lastBubbleHitRect` (also called inside `draw(_:)` and self-tests!).
    func updateInteractiveHitRects() {
        guard let pack = currentPack else {
            lastSpriteHitRect = .zero
            lastBubbleHitRect = .zero
            return
        }
        let artUnit = petScale
        let drawW = round(pack.artWidth * artUnit * 2.0) / 2.0
        let drawH = round(pack.artHeight * artUnit * 2.0) / 2.0
        let drawX = round(((bounds.width - drawW) * 0.5) * 2.0) / 2.0
        let baseDrawY = perchLineYInView - pack.perchBaselineArtPx * artUnit
        let drawY = round(baseDrawY * 2.0) / 2.0
        let drawRect = NSRect(x: drawX, y: drawY, width: drawW, height: drawH)
        lastSpriteHitRect = computeTightSpriteHitRect(for: pack, drawRect: drawRect)

        if let full = bubbleFullText, bubbleAlpha > 0.05 {
            let headCenterX = drawX + drawW * pack.headCenterFracX
            let ahogeTopY = baseDrawY + pack.headTopArtPx * artUnit
            lastBubbleHitRect = computeBubbleOuterRect(fullText: full, ahogeTopY: ahogeTopY, headCenterX: headCenterX)
        } else {
            lastBubbleHitRect = .zero
        }
    }

    func isPointInteractive(_ localPt: NSPoint) -> Bool {
        if lastSpriteHitRect != .zero && lastSpriteHitRect.contains(localPt) { return true }
        if hitsAnyBubbleControl(localPt) { return true }
        if lastBubbleHitRect != .zero && lastBubbleHitRect.contains(localPt) { return true }
        return false
    }

    func isPointOnSprite(_ localPt: NSPoint, padding: CGFloat = 0) -> Bool {
        guard lastSpriteHitRect != .zero else { return false }
        return padding > 0 ? lastSpriteHitRect.insetBy(dx: -padding, dy: -padding).contains(localPt) : lastSpriteHitRect.contains(localPt)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let localPt = convert(point, from: superview)
        return isPointInteractive(localPt) ? self : nil
    }

    /// Smooth 60fps elastic stretch-hold-release envelope (0..1) for `stretch_yawn`!
    func elasticStretchCurve(_ t: Double) -> Double {
        let cycle = t.truncatingRemainder(dividingBy: 3.4)
        if cycle < 0.85 {
            let u = cycle / 0.85
            return 1.0 - pow(1.0 - u, 3.0)
        } else if cycle < 1.85 {
            let hold = cycle - 0.85
            return 1.0 + 0.05 * sin(hold * 14.0)
        } else if cycle < 2.65 {
            let u = (cycle - 1.85) / 0.80
            return 0.5 * (1.0 + cos(u * .pi))
        } else {
            return 0.0
        }
    }

    func continuousTailSwing() -> (angleRad: CGFloat, shearX: CGFloat) {
        let wave: Double
        let harmonic: Double
        switch currentState {
        case .watchTvIgnore:
            let env = 0.50 + 0.50 * (0.5 + 0.5 * sin(animTime * 0.7))
            wave = sin(tailPhase) * env
            harmonic = sin(tailPhase * 2.0 - 0.7) * 0.22 * env
        case .stretchYawn:
            let stretch = elasticStretchCurve(animTime)
            wave = 0.55 * stretch + 0.45 * sin(tailPhase)
            harmonic = sin(tailPhase * 2.0) * 0.16
        case .sleepCurl:
            // Drowsy slow dream-twitch curl at tip!
            let dreamPulse = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(animTime * 0.8), 2.0)
            wave = sin(tailPhase) * dreamPulse
            harmonic = sin(tailPhase * 2.0) * 0.12
        case .begAttention:
            // Shy pleading slow wave with nervous tip flutter
            wave = sin(tailPhase) * 0.85 + 0.15 * sin(animTime * 9.5)
            harmonic = sin(tailPhase * 2.0 - 0.5) * 0.18
        case .snackSip:
            // Contented cozy metronome wag
            wave = sin(tailPhase)
            harmonic = sin(tailPhase * 2.0 - 0.6) * 0.20
        case .musicVibe:
            // Crisp rhythmic beat-synced City Pop wag!
            wave = sin(tailPhase) * 0.82 + 0.28 * sin(tailPhase * 2.0)
            harmonic = sin(tailPhase * 2.0 - 0.4) * 0.26
        case .doze:
            wave = sin(tailPhase)
            harmonic = sin(tailPhase * 2.0 - 0.6) * 0.12
        case .hiss:
            wave = sin(tailPhase)
            harmonic = 0
        default:
            wave = sin(tailPhase)
            harmonic = sin(tailPhase * 2.0 - 0.85) * 0.24
        }
        return (CGFloat(wave * tailAmpCurrent), CGFloat((wave * 0.55 + harmonic) * tailAmpCurrent * 0.34))
    }

    private func drawArticulatedPart(
        context: CGContext,
        part: ArticulatedPart,
        drawRect: NSRect,
        pack: PoseSpritePack,
        angleRad: CGFloat,
        shearX: CGFloat = 0,
        offsetY: CGFloat = 0
    ) {
        let px = drawRect.minX + (part.pivotX / pack.artWidth) * drawRect.width
        let py = drawRect.minY + ((pack.artHeight - part.pivotTopY) / pack.artHeight) * drawRect.height
        context.saveGState()
        context.interpolationQuality = .high
        context.translateBy(x: px, y: py + offsetY)
        context.rotate(by: angleRad)
        if abs(shearX) > 0.0001 {
            context.concatenate(CGAffineTransform(a: 1, b: 0, c: shearX, d: 1, tx: 0, ty: 0))
        }
        context.translateBy(x: -px, y: -py)
        part.image.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        context.restoreGState()
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        bounds.fill()
        nudgePrimaryRect = .zero
        nudgeSecondaryRect = .zero
        nudgeDismissRect = .zero
        bubbleHeaderConsoleRect = .zero
        lastBubbleHitRect = .zero

        guard let context = NSGraphicsContext.current?.cgContext,
              let pack = currentPack else {
            lastSpriteHitRect = .zero
            return
        }

        let artUnit = petScale
        let baseW = pack.artWidth * artUnit
        let baseH = pack.artHeight * artUnit

        // Pure integer/0.5pt Retina pixel-locked translation (zero scaling/rotation warp -> zero heat-shimmer!)
        var dx: CGFloat = 0
        var dy: CGFloat = 0

        switch currentState {
        case .rest, .sideLoungeListen, .watchTvIgnore, .stretchYawn, .sleepCurl, .snackSip, .peek, .doze:
            dx = 0
            dy = 0
        case .standWave:
            dy = CGFloat(0.5 + 0.5 * sin(animTime * 5.2)) * 2.0 * artUnit
        case .begAttention:
            dx = CGFloat(sin(animTime * 3.0)) * 1.0 * artUnit
        case .musicVibe:
            dy = CGFloat(pow(abs(sin(animTime * .pi * 2.0)), 1.6)) * 2.5 * artUnit
        case .hiss:
            dx = CGFloat(sin(animTime * 52.0)) * 2.2 * artUnit
        }

        // Crisp pure vertical hop on pose transitions and clicks (zero bitmap warping!)
        if poseTransitionTimer > 0 {
            let elapsed = 0.24 - poseTransitionTimer
            dy += CGFloat(max(0.0, exp(-14.0 * elapsed) * sin(18.0 * elapsed) * 3.5)) * artUnit
        }
        if clickPopTimer > 0 && currentState != .hiss {
            dy += sin(CGFloat(clickPopTimer / 0.28) * .pi) * 4.5 * artUnit
        }

        let drawW = round(baseW * 2.0) / 2.0
        let drawH = round(baseH * 2.0) / 2.0
        let drawX = round(((bounds.width - drawW) * 0.5 + dx) * 2.0) / 2.0
        let baseDrawY = perchLineYInView - pack.perchBaselineArtPx * artUnit
        let drawY = round((baseDrawY + dy) * 2.0) / 2.0
        let drawRect = NSRect(x: drawX, y: drawY, width: drawW, height: drawH)
        lastSpriteHitRect = computeTightSpriteHitRect(for: pack, drawRect: drawRect)

        let tvGlowColor: NSColor? = (pack.crtBezel != nil) ? currentTVBounceColor(t: animTime) : nil

        // Subtle ambient CRT backlight behind TV
        if let bezel = pack.crtBezel, let bounceCol = tvGlowColor {
            context.saveGState()
            let tvCx = drawX + ((bezel.x + bezel.w * 0.5) / pack.artWidth) * drawW
            let tvCy = drawY + ((pack.artHeight - (bezel.topY + bezel.h * 0.5)) / pack.artHeight) * drawH
            let colors = [
                bounceCol.withAlphaComponent(0.28).cgColor,
                bounceCol.withAlphaComponent(0.08).cgColor,
                NSColor.clear.cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
                context.drawRadialGradient(grad, startCenter: CGPoint(x: tvCx, y: tvCy), startRadius: 4, endCenter: CGPoint(x: tvCx, y: tvCy), endRadius: 56 * artUnit, options: [])
            }
            context.restoreGState()
        }

        // Crisp 2x Retina pixel-locked sprite layers (no body rotation wrapper!)
        context.saveGState()

        // LAYER 1: Continuous 60fps Affine Tail Wag (high-quality interpolation -> silky smooth, zero shimmer!)
        if let tailImg = pack.tail {
            let (tailAngle, tailShear) = continuousTailSwing()
            let pivotPtX = drawX + (pack.tailPivotX / pack.artWidth) * drawW
            let pivotPtY = drawY + ((pack.artHeight - pack.tailPivotTopY) / pack.artHeight) * drawH
            context.saveGState()
            context.interpolationQuality = .high
            context.translateBy(x: pivotPtX, y: pivotPtY)
            context.rotate(by: tailAngle)
            context.concatenate(CGAffineTransform(a: 1, b: 0, c: tailShear, d: 1, tx: 0, ty: 0))
            context.translateBy(x: -pivotPtX, y: -pivotPtY)
            tailImg.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            context.restoreGState()
        }

        // LAYER 1B: Articulated 60fps Limbs Behind Body!
        if currentState == .standWave, let arm = pack.armLeft {
            let waveAngle = CGFloat(sin(animTime * 8.2) * (14.5 * .pi / 180.0))
            let waveShear = CGFloat(cos(animTime * 8.2) * 0.05)
            drawArticulatedPart(context: context, part: arm, drawRect: drawRect, pack: pack, angleRad: waveAngle, shearX: waveShear)
        }
        if currentState == .stretchYawn {
            let stretch = CGFloat(elasticStretchCurve(animTime))
            if let armL = pack.armLeft {
                drawArticulatedPart(context: context, part: armL, drawRect: drawRect, pack: pack, angleRad: -stretch * (13.0 * .pi / 180.0), offsetY: stretch * 2.4 * artUnit)
            }
            if let armR = pack.armRight {
                drawArticulatedPart(context: context, part: armR, drawRect: drawRect, pack: pack, angleRad: stretch * (13.0 * .pi / 180.0), offsetY: stretch * 2.4 * artUnit)
            }
        }
        if currentState == .sideLoungeListen {
            if let fL = pack.footKickLeft, fL.behindBody {
                let kickL = CGFloat(sin(animTime * 5.8) * (13.0 * .pi / 180.0))
                drawArticulatedPart(context: context, part: fL, drawRect: drawRect, pack: pack, angleRad: kickL)
            }
            if let fR = pack.footKickRight, fR.behindBody {
                let kickR = CGFloat(sin(animTime * 5.8 + .pi * 0.85) * (12.5 * .pi / 180.0))
                drawArticulatedPart(context: context, part: fR, drawRect: drawRect, pack: pack, angleRad: kickR)
            }
        }

        // LAYER 2: Body (razor-sharp native 2x pixels at 1.0x scale, smooth at non-integer scales!)
        context.interpolationQuality = (abs(petScale - 1.0) < 0.001) ? .none : .high
        let bodyImg = (earTwitchTimer > 0 && pack.earTwitch != nil) ? pack.earTwitch! : pack.body
        bodyImg.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)

        // LAYER 3: Curved-Lash Eye Expressions (blink / doze / happy `^ ^`)
        if currentState != .hiss && currentState != .stretchYawn && currentState != .sleepCurl {
            var overlayImg: NSImage?
            if happyEyesTimer > 0 { overlayImg = pack.eyesHappy }
            else {
                switch eyePhase {
                case .open: overlayImg = nil
                case .halfBlink: overlayImg = pack.blinkHalf
                case .closed: overlayImg = pack.blinkClosed
                case .happy: overlayImg = pack.eyesHappy
                }
            }
            overlayImg?.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        }

        // LAYER 4: Pose-Specific 60fps Live Procedural Effects!
        // 4A. Live 3-Show CRT TV + Synced Bounce Glow (`watch_tv_ignore`)
        if let bezel = pack.crtBezel {
            drawLiveCRTScreenV5(context: context, spriteRect: drawRect, pack: pack, bezel: bezel)
            if let bounceCol = tvGlowColor {
                context.saveGState()
                context.setBlendMode(.screen)
                let gx = drawX + drawW * bezel.faceGlowX
                let gy = drawY + drawH * bezel.faceGlowY
                let pulse = CGFloat(0.10 + 0.04 * sin(animTime * 9.5))
                let cols = [bounceCol.withAlphaComponent(pulse).cgColor, NSColor.clear.cgColor] as CFArray
                if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 1]) {
                    context.drawRadialGradient(g, startCenter: CGPoint(x: gx, y: gy), startRadius: 2, endCenter: CGPoint(x: gx, y: gy), endRadius: 36 * artUnit, options: [])
                }
                context.restoreGState()
            }
        }

        // 4B. 60fps Rising Pixel Steam Curls above Steaming Mug (`snack_sip`)
        if currentState == .snackSip, let sxArt = pack.accent.steamOriginX, let syTopArt = pack.accent.steamOriginTopY {
            drawLiveMugSteam(context: context, drawRect: drawRect, pack: pack, originX: sxArt, originTopY: syTopArt)
        }

        // 4C. 60fps Glistening Animated Tear Shimmer Pixels (`beg_attention`)
        if currentState == .begAttention,
           let lx = pack.accent.tearLeftX, let ly = pack.accent.tearLeftTopY,
           let rx = pack.accent.tearRightX, let ry = pack.accent.tearRightTopY {
            drawGlisteningTears(context: context, drawRect: drawRect, pack: pack, lx: lx, ly: ly, rx: rx, ry: ry)
        }

        // 4D. 60fps Beat-Synced Neon Headphone Aura Rings (`music_vibe`)
        if currentState == .musicVibe,
           let lx = pack.accent.headphoneLeftX, let ly = pack.accent.headphoneLeftTopY,
           let rx = pack.accent.headphoneRightX, let ry = pack.accent.headphoneRightTopY {
            drawHeadphoneBeatPulse(context: context, drawRect: drawRect, pack: pack, lx: lx, ly: ly, rx: rx, ry: ry)
        }

        context.restoreGState()

        // LAYER 5: Crisp 60fps Pixel-Matrix Particles
        drawPixelParticles(context: context)

        // LAYER 6: World-Aware 32-Bit Cyber-Pixel Speech Bubble (+ Interactive Nudge Action Buttons!)
        if let full = bubbleFullText, bubbleAlpha > 0.01 {
            let shownCount = min(full.count, max(1, bubbleVisibleChars))
            let shownText = String(full.prefix(shownCount))
            let headCenterX = drawX + drawW * pack.headCenterFracX
            let ahogeTopY = baseDrawY + pack.headTopArtPx * artUnit
            drawCyberPixelBubble(
                context: context,
                fullText: full,
                visibleText: shownText,
                alpha: bubbleAlpha,
                ahogeTopY: ahogeTopY,
                headCenterX: headCenterX
            )
        }
    }

    // MARK: - 60fps Procedural Accents for New v6 Poses

    private func drawLiveMugSteam(context: CGContext, drawRect: NSRect, pack: PoseSpritePack, originX: CGFloat, originTopY: CGFloat) {
        let sx = drawRect.width / pack.artWidth
        let sy = drawRect.height / pack.artHeight
        let ox = drawRect.minX + originX * sx
        let oy = drawRect.minY + (pack.artHeight - originTopY) * sy
        let px = max(1.5, floor(sx * 1.4))

        context.saveGState()
        for wisp in 0..<3 {
            let phase = (animTime * 0.62 + Double(wisp) * 0.33).truncatingRemainder(dividingBy: 1.0)
            let alpha = CGFloat(sin(phase * .pi) * 0.85)
            let rise = CGFloat(phase) * 24.0 * sy
            let baseOffsetX = CGFloat(wisp - 1) * 5.5 * sx
            let swayX = CGFloat(sin(animTime * 3.8 + Double(wisp) * 2.1 + phase * 5.0)) * 3.2 * sx
            let x = floor(ox + baseOffsetX + swayX)
            let y = floor(oy + rise)
            context.setFillColor(red: 1.0, green: 0.96, blue: 0.92, alpha: alpha)
            context.fill(CGRect(x: x, y: y, width: px * 1.5, height: px * 2.2))
            context.setFillColor(red: 255/255, green: 215/255, blue: 150/255, alpha: alpha * 0.55)
            context.fill(CGRect(x: x + px, y: y + px * 1.5, width: px, height: px * 1.4))
        }
        context.restoreGState()
    }

    private func drawGlisteningTears(context: CGContext, drawRect: NSRect, pack: PoseSpritePack, lx: CGFloat, ly: CGFloat, rx: CGFloat, ry: CGFloat) {
        let sx = drawRect.width / pack.artWidth
        let sy = drawRect.height / pack.artHeight
        let px = max(1.5, floor(sx * 1.3))
        let shimmer = CGFloat(0.55 + 0.45 * sin(animTime * 8.5))
        let dropShift = CGFloat(abs(sin(animTime * 3.4))) * 2.2 * sy

        context.saveGState()
        for (idx, pt) in [(lx, ly), (rx, ry)].enumerated() {
            let cx = floor(drawRect.minX + pt.0 * sx)
            let cy = floor(drawRect.minY + (pack.artHeight - pt.1) * sy - (idx == 0 ? dropShift : dropShift * 0.7))
            context.setFillColor(red: 120/255, green: 235/255, blue: 1.0, alpha: 0.88 * shimmer)
            context.fill(CGRect(x: cx, y: cy, width: px * 2.2, height: px * 1.4))
            context.setFillColor(red: 1, green: 1, blue: 1, alpha: 0.95 * shimmer)
            context.fill(CGRect(x: cx + px * 0.4, y: cy + px * 0.3, width: px, height: px))
        }
        context.restoreGState()
    }

    private func drawHeadphoneBeatPulse(context: CGContext, drawRect: NSRect, pack: PoseSpritePack, lx: CGFloat, ly: CGFloat, rx: CGFloat, ry: CGFloat) {
        let sx = drawRect.width / pack.artWidth
        let sy = drawRect.height / pack.artHeight
        let beat = CGFloat(pow(abs(sin(animTime * .pi * 2.0)), 2.0))

        context.saveGState()
        context.setBlendMode(.screen)
        for (idx, pt) in [(lx, ly), (rx, ry)].enumerated() {
            let cx = drawRect.minX + pt.0 * sx
            let cy = drawRect.minY + (pack.artHeight - pt.1) * sy
            let col = idx == 0
                ? NSColor(calibratedRed: 56/255, green: 232/255, blue: 255/255, alpha: 0.24 + 0.24 * beat)
                : NSColor(calibratedRed: 255/255, green: 102/255, blue: 196/255, alpha: 0.24 + 0.24 * beat)
            let cols = [col.cgColor, NSColor.clear.cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 1]) {
                let rad = (10.0 + 7.5 * beat) * sx
                context.drawRadialGradient(g, startCenter: CGPoint(x: cx, y: cy), startRadius: 1, endCenter: CGPoint(x: cx, y: cy), endRadius: rad, options: [])
            }
        }
        context.restoreGState()
    }

    // MARK: - Live 60fps 3-Show Retro CRT TV Renderer

    private func currentTVBounceColor(t: Double) -> NSColor {
        let dur = 8.0
        let localT = t.truncatingRemainder(dividingBy: dur)
        if localT < 0.35 { return NSColor(calibratedRed: 190/255, green: 245/255, blue: 255/255, alpha: 1) }
        switch Int(t / dur) % 3 {
        case 0: return NSColor(calibratedRed: 255/255, green: 112/255, blue: 196/255, alpha: 1)
        case 1: return NSColor(calibratedRed: 56/255, green: 224/255, blue: 255/255, alpha: 1)
        default: return NSColor(calibratedRed: 255/255, green: 204/255, blue: 92/255, alpha: 1)
        }
    }

    private func drawLiveCRTScreenV5(context: CGContext, spriteRect: NSRect, pack: PoseSpritePack, bezel: CRTBezelSpec) {
        let sx = spriteRect.width / pack.artWidth
        let sy = spriteRect.height / pack.artHeight
        let gx = floor(spriteRect.minX + bezel.x * sx)
        let gy = floor(spriteRect.minY + (pack.artHeight - (bezel.topY + bezel.h)) * sy)
        let gw = floor(bezel.w * sx)
        let gh = floor(bezel.h * sy)
        let glassRect = CGRect(x: gx, y: gy, width: gw, height: gh)

        let cut = max(2.0, floor(2.0 * sx))
        let clipPath = CGMutablePath()
        clipPath.move(to: CGPoint(x: gx + cut, y: gy))
        clipPath.addLine(to: CGPoint(x: gx + gw - cut, y: gy))
        clipPath.addLine(to: CGPoint(x: gx + gw - cut, y: gy + cut))
        clipPath.addLine(to: CGPoint(x: gx + gw, y: gy + cut))
        clipPath.addLine(to: CGPoint(x: gx + gw, y: gy + gh - cut))
        clipPath.addLine(to: CGPoint(x: gx + gw - cut, y: gy + gh - cut))
        clipPath.addLine(to: CGPoint(x: gx + gw - cut, y: gy + gh))
        clipPath.addLine(to: CGPoint(x: gx + cut, y: gy + gh))
        clipPath.addLine(to: CGPoint(x: gx + cut, y: gy + gh - cut))
        clipPath.addLine(to: CGPoint(x: gx, y: gy + gh - cut))
        clipPath.addLine(to: CGPoint(x: gx, y: gy + cut))
        clipPath.addLine(to: CGPoint(x: gx + cut, y: gy + cut))
        clipPath.closeSubpath()

        context.saveGState()
        context.addPath(clipPath)
        context.clip()

        let px = max(1.0, floor(sx))
        let py = max(1.0, floor(sy))
        let dur = 8.0
        let ch = Int(animTime / dur) % 3
        let localT = animTime.truncatingRemainder(dividingBy: dur)

        if localT < 0.35 {
            context.setFillColor(red: 28/255, green: 42/255, blue: 58/255, alpha: 1)
            context.fill(glassRect)
            let seed = Int(animTime * 30.0)
            let rows = max(1, Int(gh / py))
            let cols = max(1, Int(gw / (px * 2)))
            for r in 0..<rows {
                for c in 0..<cols {
                    let h = ((r * 73856093) ^ (c * 19349663) ^ (seed * 83492791)) & 0xFF
                    if h > 118 {
                        let bright = CGFloat(h) / 255.0
                        context.setFillColor(red: bright * 0.85, green: bright * 0.96, blue: 1.0, alpha: 0.72)
                        context.fill(CGRect(x: gx + CGFloat(c) * px * 2, y: gy + CGFloat(r) * py, width: px * 2, height: py))
                    }
                }
            }
            let barY = gy + CGFloat(1.0 - localT / 0.35) * gh
            context.setFillColor(red: 1, green: 1, blue: 1, alpha: 0.55)
            context.fill(CGRect(x: gx, y: barY, width: gw, height: py * 3))
        } else {
            switch ch {
            case 0:
                context.setFillColor(red: 16/255, green: 14/255, blue: 44/255, alpha: 1)
                context.fill(glassRect)
                let horizonY = gy + floor(gh * 0.44)
                context.setFillColor(red: 72/255, green: 24/255, blue: 88/255, alpha: 1)
                context.fill(CGRect(x: gx, y: horizonY, width: gw, height: floor(gh * 0.24)))
                let sunR = floor(gh * 0.19)
                let sunX = gx + floor(gw * 0.50)
                let sunY = horizonY + floor(sunR * 0.45)
                let pulse = CGFloat(0.88 + 0.12 * sin(animTime * 4.0))
                context.setFillColor(red: 1.0, green: 0.76 * pulse, blue: 0.36, alpha: 1)
                context.fill(CGRect(x: sunX - sunR, y: sunY, width: sunR * 2, height: sunR))
                context.setFillColor(red: 255/255, green: 102/255, blue: 178/255, alpha: 1)
                context.fill(CGRect(x: sunX - sunR, y: horizonY, width: sunR * 2, height: floor(sunR * 0.55)))
                for i in 0..<5 {
                    let stx = gx + CGFloat((i * 19 + 5) % Int(max(8, gw - 4)))
                    let sty = horizonY + floor(gh * 0.28) + CGFloat((i * 7) % Int(max(4, gh * 0.22)))
                    let a = CGFloat(0.45 + 0.55 * abs(sin(animTime * 3.5 + Double(i))))
                    context.setFillColor(red: 190/255, green: 242/255, blue: 1, alpha: a)
                    context.fill(CGRect(x: stx, y: sty, width: px, height: py))
                }
                context.setFillColor(red: 14/255, green: 18/255, blue: 40/255, alpha: 1)
                context.fill(CGRect(x: gx, y: gy, width: gw, height: horizonY - gy))
                context.setFillColor(red: 255/255, green: 96/255, blue: 192/255, alpha: 0.95)
                context.fill(CGRect(x: gx, y: horizonY, width: gw, height: py * 1.5))
                context.setFillColor(red: 34/255, green: 211/255, blue: 238/255, alpha: 0.80)
                let scroll = CGFloat((animTime * 1.65).truncatingRemainder(dividingBy: 1.0))
                for i in 0..<5 {
                    let frac = (CGFloat(i) + scroll) / 5.0
                    let ly = horizonY - floor((horizonY - gy) * frac * frac)
                    context.fill(CGRect(x: gx, y: ly, width: gw, height: py))
                }
                context.setStrokeColor(red: 56/255, green: 232/255, blue: 255/255, alpha: 0.75)
                context.setLineWidth(px)
                for sgn: CGFloat in [-1, 1] {
                    context.move(to: CGPoint(x: sunX + sgn * px * 3, y: horizonY))
                    context.addLine(to: CGPoint(x: sunX + sgn * gw * 0.48, y: gy))
                    context.strokePath()
                }
                let carX = sunX + CGFloat(sin(animTime * 1.4)) * gw * 0.14 - px * 4
                let carY = gy + py * 3
                context.setFillColor(red: 36/255, green: 28/255, blue: 64/255, alpha: 1)
                context.fill(CGRect(x: carX, y: carY, width: px * 8, height: py * 3))
                context.setFillColor(red: 138/255, green: 234/255, blue: 255/255, alpha: 0.9)
                context.fill(CGRect(x: carX + px * 1.5, y: carY + py * 2.5, width: px * 5, height: py * 1.5))
                context.setFillColor(red: 255/255, green: 72/255, blue: 112/255, alpha: 1)
                context.fill(CGRect(x: carX + px * 0.5, y: carY + py, width: px * 2, height: py))
                context.fill(CGRect(x: carX + px * 5.5, y: carY + py, width: px * 2, height: py))

            case 1:
                context.setFillColor(red: 10/255, green: 16/255, blue: 46/255, alpha: 1)
                context.fill(glassRect)
                context.setFillColor(red: 74/255, green: 36/255, blue: 128/255, alpha: 0.42)
                context.fill(CGRect(x: gx, y: gy + gh * 0.28, width: gw, height: gh * 0.34))
                context.setFillColor(red: 34/255, green: 148/255, blue: 218/255, alpha: 0.22)
                context.fill(CGRect(x: gx + gw * 0.12, y: gy + gh * 0.42, width: gw * 0.78, height: gh * 0.22))
                for i in 0..<14 {
                    let speed = (i % 2 == 0) ? 24.0 : 12.0
                    let sxPos = gx + gw - CGFloat((animTime * speed + Double(i * 17)).truncatingRemainder(dividingBy: Double(gw + 6)))
                    let syPos = gy + CGFloat((i * 11 + 4) % Int(max(6, gh - 4)))
                    context.setFillColor(red: i % 3 == 0 ? 1 : 0.65, green: 0.94, blue: 1, alpha: i % 2 == 0 ? 0.95 : 0.6)
                    context.fill(CGRect(x: sxPos, y: syPos, width: px * (i % 2 == 0 ? 1.8 : 1.2), height: py * 1.2))
                }
                let metPhase = (animTime * 0.42).truncatingRemainder(dividingBy: 1.0)
                if metPhase < 0.35 {
                    let u = CGFloat(metPhase / 0.35)
                    let mx = gx + gw * (1.0 - u)
                    let my = gy + gh * (0.85 - u * 0.55)
                    context.setFillColor(red: 255/255, green: 230/255, blue: 130/255, alpha: 0.95)
                    context.fill(CGRect(x: mx, y: my, width: px * 2.5, height: py * 2.5))
                    context.setFillColor(red: 103/255, green: 232/255, blue: 249/255, alpha: 0.65)
                    context.fill(CGRect(x: mx + px * 2.5, y: my + py * 1.8, width: px * 5, height: py * 1.2))
                }
                let ufoX = gx + floor(gw * 0.36) + CGFloat(sin(animTime * 1.7)) * px * 3.5
                let ufoY = gy + floor(gh * 0.38) + CGFloat(sin(animTime * 4.2)) * py * 3.5
                for tIdx in 1...4 {
                    let a = CGFloat(0.85 - Double(tIdx) * 0.16)
                    context.setFillColor(red: tIdx % 2 == 0 ? 1.0 : 0.35, green: tIdx % 2 == 0 ? 0.45 : 0.90, blue: 1.0, alpha: a)
                    context.fill(CGRect(x: ufoX - CGFloat(tIdx) * px * 3, y: ufoY + py + CGFloat(sin(animTime * 12 + Double(tIdx))) * py * 1.5, width: px * 2.6, height: py * 2))
                }
                context.setFillColor(red: 103/255, green: 232/255, blue: 249/255, alpha: 0.32)
                context.fill(CGRect(x: ufoX + px * 2, y: ufoY + py * 3, width: px * 10, height: py * 7))
                context.setFillColor(red: 183/255, green: 148/255, blue: 255/255, alpha: 1)
                context.fill(CGRect(x: ufoX, y: ufoY, width: px * 14, height: py * 3.5))
                context.setFillColor(red: 255/255, green: 212/255, blue: 102/255, alpha: 1)
                context.fill(CGRect(x: ufoX + px * 2.5, y: ufoY + py, width: px * 2, height: py * 1.5))
                context.fill(CGRect(x: ufoX + px * 6, y: ufoY + py, width: px * 2, height: py * 1.5))
                context.fill(CGRect(x: ufoX + px * 9.5, y: ufoY + py, width: px * 2, height: py * 1.5))
                context.setFillColor(red: 252/255, green: 250/255, blue: 255/255, alpha: 1)
                context.fill(CGRect(x: ufoX + px * 3.5, y: ufoY + py * 3.5, width: px * 7, height: py * 4.5))
                context.fill(CGRect(x: ufoX + px * 3.5, y: ufoY + py * 8, width: px * 2, height: py * 2))
                context.fill(CGRect(x: ufoX + px * 8.5, y: ufoY + py * 8, width: px * 2, height: py * 2))
                context.setFillColor(red: 255/255, green: 102/255, blue: 196/255, alpha: 1)
                context.fill(CGRect(x: ufoX + px * 4.8, y: ufoY + py * 5.2, width: px * 1.4, height: py * 1.4))
                context.setFillColor(red: 255/255, green: 212/255, blue: 80/255, alpha: 1)
                context.fill(CGRect(x: ufoX + px * 7.8, y: ufoY + py * 5.2, width: px * 1.4, height: py * 1.4))

            default:
                context.setFillColor(red: 38/255, green: 16/255, blue: 34/255, alpha: 1)
                context.fill(glassRect)
                context.setFillColor(red: 255/255, green: 180/255, blue: 64/255, alpha: 0.22)
                context.fill(CGRect(x: gx + gw * 0.15, y: gy + gh * 0.25, width: gw * 0.70, height: gh * 0.55))
                let bowlX = gx + floor(gw * 0.26)
                let bowlY = gy + floor(gh * 0.28) + CGFloat(sin(animTime * 4.6)) * py * 2
                for s in 0..<3 {
                    let sPhase = CGFloat((animTime * 0.9 + Double(s) * 0.33).truncatingRemainder(dividingBy: 1.0))
                    let stX = bowlX + px * (2 + CGFloat(s) * 3.5) + CGFloat(sin(animTime * 5 + Double(s))) * px
                    let stY = bowlY + py * 6 + sPhase * gh * 0.26
                    context.setFillColor(red: 1, green: 0.96, blue: 0.90, alpha: (1.0 - sPhase) * 0.85)
                    context.fill(CGRect(x: stX, y: stY, width: px * 1.5, height: py * 2))
                }
                context.setFillColor(red: 255/255, green: 218/255, blue: 108/255, alpha: 1)
                context.fill(CGRect(x: bowlX + px, y: bowlY + py * 4, width: px * 10, height: py * 2.5))
                context.setFillColor(red: 255/255, green: 128/255, blue: 170/255, alpha: 1)
                context.fill(CGRect(x: bowlX + px * 7, y: bowlY + py * 4.5, width: px * 2.5, height: py * 2))
                context.setFillColor(red: 245/255, green: 245/255, blue: 252/255, alpha: 1)
                context.fill(CGRect(x: bowlX, y: bowlY + py, width: px * 12, height: py * 3.5))
                context.fill(CGRect(x: bowlX + px * 2, y: bowlY, width: px * 8, height: py * 1.5))
                context.setFillColor(red: 235/255, green: 68/255, blue: 92/255, alpha: 1)
                context.fill(CGRect(x: bowlX, y: bowlY + py * 3, width: px * 12, height: py))
                let fishX = gx + floor(gw * 0.68)
                let fishY = gy + floor(gh * 0.44) + CGFloat(abs(sin(animTime * 5.2))) * py * 4
                context.setFillColor(red: 103/255, green: 232/255, blue: 249/255, alpha: 1)
                context.fill(CGRect(x: fishX, y: fishY, width: px * 5, height: py * 3))
                context.fill(CGRect(x: fishX + px * 5, y: fishY + py * 0.5, width: px * 2, height: py * 2))
                context.setFillColor(red: 14/255, green: 10/255, blue: 24/255, alpha: 0.92)
                context.fill(CGRect(x: gx, y: gy, width: gw, height: py * 4))
                let tickShift = CGFloat((animTime * 28.0).truncatingRemainder(dividingBy: Double(gw + 16)))
                context.setFillColor(red: 255/255, green: 209/255, blue: 102/255, alpha: 0.95)
                for b in 0..<4 {
                    let bx = gx + gw - tickShift + CGFloat(b) * px * 7
                    context.fill(CGRect(x: bx, y: gy + py, width: px * 4.5, height: py * 1.8))
                }
            }
        }

        if localT >= 0.35 && localT < 2.2 {
            context.setFillColor(red: 74/255, green: 246/255, blue: 158/255, alpha: 0.95)
            let ox = gx + gw - px * 10
            let oy = gy + gh - py * 5
            context.fill(CGRect(x: ox, y: oy, width: px * 2, height: py * 2.5))
            context.fill(CGRect(x: ox + px * 3, y: oy + py, width: px * 1.5, height: py))
            for pip in 0...(ch) {
                context.fill(CGRect(x: ox + px * (5 + CGFloat(pip) * 1.6), y: oy, width: px, height: py * 2.5))
            }
        }

        let scanShift = CGFloat((animTime * 16.0).truncatingRemainder(dividingBy: 3.0)) * py
        context.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.22)
        var syPos = gy - scanShift
        while syPos < gy + gh {
            context.fill(CGRect(x: gx, y: syPos, width: gw, height: py))
            syPos += py * 3
        }
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 0.18)
        context.fill(CGRect(x: gx + px * 2, y: gy + gh - py * 3.5, width: floor(gw * 0.44), height: py * 1.8))
        context.setStrokeColor(red: 0, green: 0, blue: 0, alpha: 0.32)
        context.setLineWidth(px * 1.5)
        context.stroke(glassRect)
        context.restoreGState()
    }

    // MARK: - Crisp Pixel-Matrix Particles

    private func drawPixelParticles(context: CGContext) {
        for p in particles {
            let lifeFrac = max(0, 1.0 - p.age / p.lifetime)
            let alpha = CGFloat(min(1.0, lifeFrac * 1.5))
            drawPixelBitmap(
                context: context,
                kind: p.kind,
                origin: CGPoint(x: floor(p.x), y: floor(p.y)),
                px: p.pixelSize,
                color: p.color.withAlphaComponent(alpha)
            )
        }
    }

    private func drawPixelBitmap(context: CGContext, kind: PixelParticleKind, origin: CGPoint, px: CGFloat, color: NSColor) {
        let rows: [String]
        switch kind {
        case .star4:    rows = ["..#..", "..#..", "#####", "..#..", "..#.."]
        case .heart:    rows = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
        case .music:    rows = ["..####", "..#..#", "..#..#", "..#..#", "###.##", "###.##"]
        case .zzz:      rows = ["#####", "...#.", "..#..", ".#...", "#####"]
        case .alert429: rows = ["#.#.###.###", "#.#...#.#.#", "###.###.###", "..#.#.....#", "..#.###.###"]
        case .raindrop: rows = ["..#..", ".###.", "#####", "#####", ".###."]
        case .alertBang:rows = ["..#..", ".###.", ".###.", "..#..", ".....", "..#.."]
        }

        let outlineColor = NSColor(calibratedRed: 14/255, green: 12/255, blue: 28/255, alpha: color.alphaComponent * 0.85)
        let h = rows.count
        context.setFillColor(outlineColor.cgColor)
        for (ry, row) in rows.enumerated() {
            for (rx, ch) in row.enumerated() where ch == "#" {
                let x = origin.x + CGFloat(rx) * px
                let y = origin.y + CGFloat(h - 1 - ry) * px
                context.fill(CGRect(x: x - 1, y: y - 1, width: px + 2, height: px + 2))
            }
        }
        context.setFillColor(color.cgColor)
        for (ry, row) in rows.enumerated() {
            for (rx, ch) in row.enumerated() where ch == "#" {
                let x = origin.x + CGFloat(rx) * px
                let y = origin.y + CGFloat(h - 1 - ry) * px
                context.fill(CGRect(x: x, y: y, width: px, height: px))
            }
        }
    }

    // MARK: - World-Aware 32-Bit Cyber-Pixel Speech Bubble (+ Proactive Nudge Interactive Buttons!)

    private func drawCyberPixelBubble(
        context: CGContext,
        fullText: String,
        visibleText: String,
        alpha: CGFloat,
        ahogeTopY: CGFloat,
        headCenterX: CGFloat
    ) {
        let isHissMode = (currentState == .hiss || hissTimer > 0)
        let pal = CyberBubblePalette.resolve(mode: currentMode, world: currentWorld, isHiss: isHissMode, isNudge: nudgeActionActive)

        let maxTextW = bounds.width - 36
        let font = NSFont.systemFont(ofSize: 12.0, weight: .medium)
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 3.0
        para.alignment = .left
        let textAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: pal.text.withAlphaComponent(alpha),
            .paragraphStyle: para
        ]

        let measureRect = NSString(string: fullText).boundingRect(
            with: NSSize(width: maxTextW, height: 92),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: textAttrs
        )

        let hasActionButtons = (bubbleActionMode != .none)
        let padX: CGFloat = 12
        let headerH: CGFloat = 19
        let buttonRowH: CGFloat = hasActionButtons ? 30 : 0
        let outerRect = computeBubbleOuterRect(fullText: fullText, ahogeTopY: ahogeTopY, headCenterX: headCenterX)
        let bX = outerRect.minX, bY = outerRect.minY, bW = outerRect.width
        if alpha > 0.05 {
            lastBubbleHitRect = outerRect
        }

        let p: CGFloat = 2.0
        func fillSteppedRect(_ r: CGRect, cut: CGFloat, color: NSColor) {
            context.setFillColor(color.cgColor)
            context.fill(CGRect(x: r.minX + cut, y: r.minY, width: r.width - cut * 2, height: r.height))
            context.fill(CGRect(x: r.minX, y: r.minY + cut, width: r.width, height: r.height - cut * 2))
        }

        fillSteppedRect(outerRect.offsetBy(dx: 2, dy: -2), cut: p * 2, color: NSColor(calibratedRed: 0, green: 0, blue: 0, alpha: 0.48 * alpha))
        fillSteppedRect(outerRect, cut: p * 2, color: pal.border.withAlphaComponent(0.95 * alpha))

        let innerRect = outerRect.insetBy(dx: p, dy: p)
        fillSteppedRect(innerRect, cut: p, color: pal.bg.withAlphaComponent(alpha))

        let headerMinY = innerRect.maxY - headerH
        context.setFillColor(pal.innerBg.withAlphaComponent(0.94 * alpha).cgColor)
        context.fill(CGRect(x: innerRect.minX + p, y: headerMinY, width: innerRect.width - p * 2, height: headerH - p))
        context.setFillColor(pal.border.withAlphaComponent(0.38 * alpha).cgColor)
        context.fill(CGRect(x: innerRect.minX + 4, y: headerMinY, width: innerRect.width - 8, height: 1))

        // Crisp monochrome clock quick-jump button on ringing alarm bubbles, or Console pill on guidance bubbles (zero emoji!)
        if case .alarmRinging = bubbleActionMode {
            let iconR = NSRect(x: outerRect.maxX - 24, y: headerMinY + 1, width: 18, height: headerH - 3)
            bubbleHeaderConsoleRect = iconR
            let cfg = NSImage.SymbolConfiguration(pointSize: 10.5, weight: .semibold)
            if let sym = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
                let tinted = NSImage(size: sym.size, flipped: false) { r in
                    sym.draw(in: r)
                    pal.accent.withAlphaComponent(0.92 * alpha).setFill()
                    r.fill(using: .sourceAtop)
                    return true
                }
                let ix = iconR.midX - tinted.size.width * 0.5
                let iy = iconR.midY - tinted.size.height * 0.5
                tinted.draw(at: NSPoint(x: ix, y: iy), from: .zero, operation: .sourceOver, fraction: 1.0)
            } else {
                context.setStrokeColor(pal.accent.withAlphaComponent(0.92 * alpha).cgColor)
                context.setLineWidth(1.2)
                context.strokeEllipse(in: iconR.insetBy(dx: 4, dy: 3))
            }
        } else if shouldShowHeaderConsolePill {
            let pillText = L10n.t(currentLanguage, "控制台", "Console", "コンソール")
            let pillAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 9.0, weight: .semibold),
                .foregroundColor: pal.accent.withAlphaComponent(alpha)
            ]
            let pillSz = NSString(string: pillText).size(withAttributes: pillAttrs)
            let pillW = ceil(pillSz.width) + 12
            let pillH: CGFloat = headerH - 6
            let pillX = floor(outerRect.maxX - pillW - 6)
            let pillY = floor(headerMinY + (headerH - 2 - pillH) * 0.5)
            let pillRect = NSRect(x: pillX, y: pillY, width: pillW, height: pillH)
            bubbleHeaderConsoleRect = pillRect.insetBy(dx: -2, dy: -2)
            fillSteppedRect(pillRect, cut: 1.5, color: pal.accent.withAlphaComponent(0.75 * alpha))
            fillSteppedRect(pillRect.insetBy(dx: 1.0, dy: 1.0), cut: 1.0, color: pal.bg.withAlphaComponent(0.96 * alpha))
            NSString(string: pillText).draw(
                at: NSPoint(x: pillRect.midX - pillSz.width * 0.5, y: pillRect.midY - pillSz.height * 0.5),
                withAttributes: pillAttrs
            )
        } else {
            context.setFillColor(pal.accent.withAlphaComponent(alpha).cgColor)
            context.fill(CGRect(x: outerRect.maxX - 9, y: headerMinY + floor((headerH - 5) * 0.5), width: 3, height: 3))
        }
        context.setFillColor(pal.accent2.withAlphaComponent(alpha).cgColor)
        context.fill(CGRect(x: outerRect.minX + 5, y: outerRect.minY + 5, width: 3, height: 3))

        let tx = floor(max(bX + 18, min(bX + bW - 18, headCenterX)))
        context.setFillColor(pal.border.withAlphaComponent(0.95 * alpha).cgColor)
        context.fill(CGRect(x: tx - 6, y: bY - 2, width: 12, height: 4))
        context.fill(CGRect(x: tx - 4, y: bY - 5, width: 8, height: 3))
        context.fill(CGRect(x: tx - 2, y: bY - 8, width: 4, height: 3))
        context.setFillColor(pal.bg.withAlphaComponent(alpha).cgColor)
        context.fill(CGRect(x: tx - 4, y: bY - 1, width: 8, height: 4))
        context.fill(CGRect(x: tx - 2, y: bY - 4, width: 4, height: 3))

        let iconKind: PixelParticleKind = isHissMode ? .alertBang : (nudgeActionActive ? .heart : .star4)
        let iconPx: CGFloat = 1.6
        let iconOriginY = headerMinY + floor((headerH - 2 - (isHissMode ? 6 : 5) * iconPx) * 0.5)
        drawPixelBitmap(context: context, kind: iconKind, origin: CGPoint(x: bX + padX - 1, y: iconOriginY), px: iconPx, color: pal.accent.withAlphaComponent(alpha))

        let tagLabel = L10n.bubbleTagLabel(mode: currentMode, world: currentWorld, isHiss: isHissMode, isNudge: nudgeActionActive, currentLanguage)
        let tagAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 9.5, weight: .bold),
            .foregroundColor: pal.accent.withAlphaComponent(alpha)
        ]
        let tagSize = NSString(string: tagLabel).size(withAttributes: tagAttrs)
        let tagY = headerMinY + floor((headerH - 2 - tagSize.height) * 0.5)
        NSString(string: tagLabel).draw(at: NSPoint(x: bX + padX + 11, y: tagY), withAttributes: tagAttrs)

        let textH = ceil(measureRect.height)
        let textAreaBottom = bY + p + buttonRowH
        let bodySpaceH = headerMinY - textAreaBottom
        let textY = textAreaBottom + floor(max(2, (bodySpaceH - textH) * 0.5))
        NSString(string: visibleText).draw(
            with: NSRect(x: bX + padX, y: textY, width: bW - padX * 2, height: textH + 2),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: textAttrs
        )

        // Interactive Bubble Action Buttons (Localized across zh / en / ja!)
        func drawPillButton(_ rect: NSRect, label: String, borderCol: NSColor, fillCol: NSColor, textCol: NSColor, bold: Bool) {
            fillSteppedRect(rect, cut: 2, color: borderCol.withAlphaComponent(alpha))
            fillSteppedRect(rect.insetBy(dx: 1.5, dy: 1.5), cut: 1.5, color: fillCol.withAlphaComponent(alpha))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 10.4, weight: bold ? .bold : .medium),
                .foregroundColor: textCol.withAlphaComponent(alpha)
            ]
            let sz = NSString(string: label).size(withAttributes: attrs)
            NSString(string: label).draw(at: NSPoint(x: rect.midX - sz.width * 0.5, y: rect.midY - sz.height * 0.5), withAttributes: attrs)
        }

        let btnY = bY + 7
        let btnH: CGFloat = 22
        let availW = bW - padX * 2
        let lang = currentLanguage
        switch bubbleActionMode {
        case .none:
            break
        case .nudge:
            let primLabel = L10n.bubbleBtnReturnAG(lang)
            let disLabel = L10n.bubbleBtnLater(lang)
            let primW = floor(availW * 0.64)
            let primRect = NSRect(x: bX + padX, y: btnY, width: primW, height: btnH)
            let disRect = NSRect(x: primRect.maxX + 8, y: btnY, width: max(48, availW - primW - 8), height: btnH)
            nudgePrimaryRect = primRect
            nudgeDismissRect = disRect
            drawPillButton(primRect, label: primLabel, borderCol: pal.border.withAlphaComponent(0.95), fillCol: pal.innerBg, textCol: pal.accent, bold: true)
            drawPillButton(disRect, label: disLabel, borderCol: pal.border.withAlphaComponent(0.45), fillCol: pal.bg, textCol: pal.text.withAlphaComponent(0.75), bold: false)

        case .alarmRinging(let hasPostAckChecks):
            if hasPostAckChecks {
                let l1 = L10n.bubbleBtnImBack(lang)
                let l2 = L10n.bubbleBtnExtend(lang)
                let l3 = L10n.bubbleBtnEnd(lang)
                let gap: CGFloat = 6
                let w1: CGFloat = floor((availW - gap * 2) * 0.40)
                let w2: CGFloat = floor((availW - gap * 2) * 0.32)
                let w3: CGFloat = max(48, availW - w1 - w2 - gap * 2)
                let r1 = NSRect(x: bX + padX, y: btnY, width: w1, height: btnH)
                let r2 = NSRect(x: r1.maxX + gap, y: btnY, width: w2, height: btnH)
                let r3 = NSRect(x: r2.maxX + gap, y: btnY, width: w3, height: btnH)
                nudgePrimaryRect = r1
                nudgeSecondaryRect = r2
                nudgeDismissRect = r3
                drawPillButton(r1, label: l1, borderCol: pal.border.withAlphaComponent(0.95), fillCol: pal.innerBg, textCol: pal.accent, bold: true)
                drawPillButton(r2, label: l2, borderCol: pal.accent2.withAlphaComponent(0.85), fillCol: pal.innerBg, textCol: pal.accent2, bold: true)
                drawPillButton(r3, label: l3, borderCol: pal.border.withAlphaComponent(0.45), fillCol: pal.bg, textCol: pal.text.withAlphaComponent(0.80), bold: false)
            } else {
                let l1 = L10n.bubbleBtnGotIt(lang)
                let l2 = L10n.bubbleBtnExtend(lang)
                let gap: CGFloat = 8
                let w1: CGFloat = floor((availW - gap) * 0.50)
                let w2: CGFloat = availW - gap - w1
                let r1 = NSRect(x: bX + padX, y: btnY, width: w1, height: btnH)
                let r2 = NSRect(x: r1.maxX + gap, y: btnY, width: w2, height: btnH)
                nudgePrimaryRect = r1
                nudgeSecondaryRect = r2
                nudgeDismissRect = .zero
                drawPillButton(r1, label: l1, borderCol: pal.border.withAlphaComponent(0.95), fillCol: pal.innerBg, textCol: pal.accent, bold: true)
                drawPillButton(r2, label: l2, borderCol: pal.accent2.withAlphaComponent(0.85), fillCol: pal.innerBg, textCol: pal.accent2, bold: true)
            }

        case .checkIn:
            let l1 = L10n.bubbleBtnYesWorking(lang)
            let l2 = L10n.bubbleBtnCaught(lang)
            let gap: CGFloat = 8
            let w1: CGFloat = floor((availW - gap) * 0.50)
            let w2: CGFloat = availW - gap - w1
            let r1 = NSRect(x: bX + padX, y: btnY, width: w1, height: btnH)
            let r2 = NSRect(x: r1.maxX + gap, y: btnY, width: w2, height: btnH)
            nudgePrimaryRect = r1
            nudgeDismissRect = r2
            drawPillButton(r1, label: l1, borderCol: pal.border.withAlphaComponent(0.95), fillCol: pal.innerBg, textCol: pal.accent, bold: true)
            drawPillButton(r2, label: l2, borderCol: pal.accent2.withAlphaComponent(0.65), fillCol: pal.bg, textCol: pal.text.withAlphaComponent(0.85), bold: false)
        }
    }

    func spawnParticle(kind: PixelParticleKind, color: NSColor, pixelSize: CGFloat = 2.0) {
        let side: CGFloat = Bool.random() ? 1.0 : -1.0
        let cx = bounds.width * 0.5 + side * CGFloat.random(in: 48 ... 74) * petScale
        let baseH = (currentPack?.headTopArtPx ?? 165) * 0.72
        let cy = perchLineYInView + CGFloat.random(in: (baseH - 18) ... (baseH + 14)) * petScale
        particles.append(Particle(
            x: cx, y: cy,
            vx: side * CGFloat.random(in: 4 ... 12),
            vy: CGFloat.random(in: 16 ... 28),
            age: 0, lifetime: Double.random(in: 1.15 ... 1.75),
            kind: kind, color: color, pixelSize: pixelSize
        ))
    }

    private func hitsAnyBubbleControl(_ pt: NSPoint) -> Bool {
        nudgePrimaryRect.contains(pt) || nudgeSecondaryRect.contains(pt) || nudgeDismissRect.contains(pt) || bubbleHeaderConsoleRect.contains(pt)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownScreenPoint = NSEvent.mouseLocation
        mouseDownLocalPoint = convert(event.locationInWindow, from: nil)
        didDrag = false
        pointerDownInteractive = isPointInteractive(mouseDownLocalPoint)
        guard pointerDownInteractive else { return }
        if hitsAnyBubbleControl(mouseDownLocalPoint) { return }
        onDragBegan?(mouseDownScreenPoint)
    }

    override func mouseDragged(with event: NSEvent) {
        guard pointerDownInteractive else { return }
        if hitsAnyBubbleControl(mouseDownLocalPoint) { return }
        let cur = NSEvent.mouseLocation
        if hypot(cur.x - mouseDownScreenPoint.x, cur.y - mouseDownScreenPoint.y) > 4 {
            didDrag = true
            onDragged?(cur)
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard pointerDownInteractive else { return }
        pointerDownInteractive = false
        let localPt = convert(event.locationInWindow, from: nil)
        if bubbleHeaderConsoleRect.contains(localPt) {
            onOpenConsoleFromBubble?()
            return
        }
        if nudgeActionActive {
            if nudgePrimaryRect.contains(localPt) { onNudgeReturnClick?(); return }
            if nudgeSecondaryRect.contains(localPt) {
                let winRect = convert(nudgeSecondaryRect, to: nil)
                let screenRect = window?.convertToScreen(winRect) ?? winRect
                onNudgeSnoozeClick?(screenRect)
                return
            }
            if nudgeDismissRect.contains(localPt) { onNudgeDismissClick?(); return }
        }
        if didDrag { onDragEnded?() }
        else { onClick?() }
    }

    override func rightMouseDown(with event: NSEvent) {
        let localPt = convert(event.locationInWindow, from: nil)
        guard isPointInteractive(localPt) else { return }
        onRightClick?(event)
    }
}
