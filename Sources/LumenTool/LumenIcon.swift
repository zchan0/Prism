import AppKit
import CoreGraphics
import PrismKit
import SwiftUI

public enum LumenIcon: String, CaseIterable, Hashable, Sendable {
    case horizon
    case lamp

    var designSize: CGSize {
        switch self {
        case .horizon: CGSize(width: 21, height: 15.5)
        case .lamp: CGSize(width: 20, height: 16)
        }
    }

    var menuBarWidth: CGFloat { designSize.width }
}

func clamp01(_ x: CGFloat) -> CGFloat { max(0, min(1, x)) }

func smoothstep(_ t: CGFloat) -> CGFloat {
    let x = clamp01(t)
    return x * x * (3 - 2 * x)
}

/// Draws both icon styles in a bottom-left coordinate space.
public enum LumenGlyph {
    static func draw(
        _ icon: LumenIcon,
        isLit: Bool,
        in cg: CGContext,
        rect: CGRect,
        color: CGColor,
        strokeWidth: CGFloat
    ) {
        draw(icon, litProgress: isLit ? 1 : 0, in: cg, rect: rect, color: color, strokeWidth: strokeWidth)
    }

    static func draw(
        _ icon: LumenIcon,
        litProgress: CGFloat,
        in cg: CGContext,
        rect: CGRect,
        color: CGColor,
        strokeWidth: CGFloat
    ) {
        cg.setStrokeColor(color)
        cg.setFillColor(color)
        cg.setLineCap(.round)
        cg.setLineJoin(.round)

        let t = clamp01(litProgress)
        switch icon {
        case .horizon: drawHorizon(t, in: cg, rect: rect, color: color, strokeWidth: strokeWidth)
        case .lamp: drawLamp(t, in: cg, rect: rect, color: color, strokeWidth: strokeWidth)
        }
    }

    @MainActor
    public static func menuBarImage(
        icon: LumenIcon,
        isLit: Bool,
        text: String?,
        accessibilityDescription: String
    ) -> NSImage {
        menuBarImage(icon: icon, litProgress: isLit ? 1 : 0, text: text, accessibilityDescription: accessibilityDescription)
    }

    @MainActor
    public static func menuBarImage(
        icon: LumenIcon,
        litProgress: CGFloat,
        text: String?,
        accessibilityDescription: String
    ) -> NSImage {
        MenuBarGlyph.image(
            iconWidth: icon.menuBarWidth,
            text: text,
            accessibilityDescription: accessibilityDescription,
            draw: menuBarDrawing(icon: icon, litProgress: litProgress)
        )
    }

    @MainActor
    static func menuBarDrawing(icon: LumenIcon, isLit: Bool) -> (NSRect) -> Void {
        menuBarDrawing(icon: icon, litProgress: isLit ? 1 : 0)
    }

    @MainActor
    static func menuBarDrawing(icon: LumenIcon, litProgress: CGFloat) -> (NSRect) -> Void {
        { iconRect in
            guard let cg = NSGraphicsContext.current?.cgContext else { return }
            let rect = centeredRect(size: icon.designSize, in: iconRect)
            draw(icon, litProgress: litProgress, in: cg, rect: rect, color: NSColor.black.cgColor, strokeWidth: 1.45)
        }
    }

    @MainActor
    static func menuBarCrossfadeDrawing(
        from: LumenIcon, to: LumenIcon, litProgress: CGFloat, styleProgress: CGFloat
    ) -> (NSRect) -> Void {
        let t = smoothstep(styleProgress)
        let drawFrom = menuBarDrawing(icon: from, litProgress: litProgress)
        let drawTo = menuBarDrawing(icon: to, litProgress: litProgress)
        return { iconRect in
            guard let cg = NSGraphicsContext.current?.cgContext else { return }
            for (alpha, draw) in [(1 - t, drawFrom), (t, drawTo)] where alpha > 0 {
                cg.saveGState()
                cg.setAlpha(alpha)
                // Fade each glyph as a whole, including where its strokes overlap.
                cg.beginTransparencyLayer(auxiliaryInfo: nil)
                draw(iconRect)
                cg.endTransparencyLayer()
                cg.restoreGState()
            }
        }
    }

    @MainActor
    public static func menuPreviewImage(icon: LumenIcon) -> NSImage {
        let design = icon.designSize
        let scale = min(15 / design.width, 12 / design.height)
        let size = CGSize(width: design.width * scale, height: design.height * scale)
        let image = NSImage(size: NSSize(width: 16, height: 13), flipped: false) { bounds in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            cg.saveGState()
            draw(icon, litProgress: 1, in: cg, rect: centeredRect(size: size, in: bounds),
                 color: NSColor.black.cgColor, strokeWidth: 1.15)
            cg.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func centeredRect(size: CGSize, in rect: CGRect) -> CGRect {
        rect.insetBy(dx: (rect.width - size.width) / 2, dy: (rect.height - size.height) / 2)
    }

    private static func faded(_ color: CGColor, by fraction: CGFloat) -> CGColor {
        fraction == 1 ? color : color.copy(alpha: color.alpha * fraction) ?? color
    }

    private static func drawHorizon(_ t: CGFloat, in cg: CGContext, rect: CGRect, color: CGColor, strokeWidth: CGFloat) {
        let w = rect.width
        let h = rect.height
        let cx = rect.midX
        let baseY = rect.minY + h * 0.10
        let cutY = baseY + strokeWidth * 1.15
        cg.setLineWidth(strokeWidth)
        cg.strokeLineSegments(between: [
            CGPoint(x: rect.minX + w * 0.04, y: baseY),
            CGPoint(x: rect.maxX - w * 0.04, y: baseY),
        ])

        let moonPhase = 1 - smoothstep(t / 0.45)
        if moonPhase > 0.001 {
            cg.saveGState()
            if t > 0 {
                cg.clip(to: CGRect(x: rect.minX - strokeWidth * 2, y: baseY + strokeWidth * 0.5,
                                   width: w + strokeWidth * 4, height: h * 2))
            }
            let drop = (1 - moonPhase) * h * 0.32
            let center = CGPoint(x: cx + w * 0.03, y: baseY + h * 0.43 - drop)
            cg.addPath(crescent(center: center, radius: h * 0.37))
            cg.setLineWidth(strokeWidth * 0.96)
            cg.setStrokeColor(faded(color, by: moonPhase))
            cg.strokePath()
            cg.restoreGState()
        }

        let radius = w * 0.225
        let sunY = cutY + radius * 0.22
        let sunRise = smoothstep((t - 0.25) / 0.60)
        if t == 1 {
            let start = asin(max(-1, min(1, (cutY - sunY) / radius)))
            let sun = CGMutablePath()
            sun.addArc(center: CGPoint(x: cx, y: sunY), radius: radius,
                       startAngle: start, endAngle: .pi - start, clockwise: false)
            sun.closeSubpath()
            cg.addPath(sun)
            cg.fillPath()
        } else if sunRise > 0.001 {
            let startY = cutY - radius * 0.95
            let centerY = startY + (sunY - startY) * sunRise
            cg.saveGState()
            cg.clip(to: CGRect(x: rect.minX - strokeWidth * 2, y: cutY,
                               width: w + strokeWidth * 4, height: h * 2))
            cg.setFillColor(faded(color, by: min(1, sunRise * 1.4)))
            cg.fillEllipse(in: CGRect(x: cx - radius, y: centerY - radius, width: radius * 2, height: radius * 2))
            cg.restoreGState()
        }

        let rayGrow = smoothstep((t - 0.55) / 0.45)
        guard rayGrow > 0.001 else { return }
        let inner = radius + w * 0.10
        let outerFull = radius + w * 0.225
        let outer = inner + (outerFull - inner) * rayGrow
        let rayAngles: [CGFloat] = [14, 52, 90, 128, 166]
        cg.setLineWidth(strokeWidth * 1.02)
        cg.setStrokeColor(faded(color, by: rayGrow))
        for degrees in rayAngles {
            let angle = degrees * .pi / 180
            cg.move(to: CGPoint(x: cx + inner * cos(angle), y: sunY + inner * sin(angle)))
            cg.addLine(to: CGPoint(x: cx + outer * cos(angle), y: sunY + outer * sin(angle)))
        }
        cg.strokePath()
    }

    private static func crescent(center c1: CGPoint, radius r1: CGFloat) -> CGPath {
        let r2 = r1 * 0.84
        let tilt: CGFloat = 38 * .pi / 180
        let d = r1 * 0.52
        let c2 = CGPoint(x: c1.x + cos(tilt) * d, y: c1.y + sin(tilt) * d)

        // The two circle intersections join the outer arc to the upper-right bite.
        let a = (r1 * r1 - r2 * r2 + d * d) / (2 * d)
        let hh = sqrt(max(0, r1 * r1 - a * a))
        let ux = (c2.x - c1.x) / d
        let uy = (c2.y - c1.y) / d
        let mx = c1.x + a * ux
        let my = c1.y + a * uy
        let top = CGPoint(x: mx - hh * uy, y: my + hh * ux)
        let bottom = CGPoint(x: mx + hh * uy, y: my - hh * ux)

        let path = CGMutablePath()
        path.addArc(
            center: c1, radius: r1,
            startAngle: atan2(top.y - c1.y, top.x - c1.x),
            endAngle: atan2(bottom.y - c1.y, bottom.x - c1.x),
            clockwise: false
        )
        path.addArc(
            center: c2, radius: r2,
            startAngle: atan2(bottom.y - c2.y, bottom.x - c2.x),
            endAngle: atan2(top.y - c2.y, top.x - c2.x),
            clockwise: true
        )
        path.closeSubpath()
        return path
    }

    private static func drawLamp(_ t: CGFloat, in cg: CGContext, rect: CGRect, color: CGColor, strokeWidth: CGFloat) {
        let w = rect.width
        let h = rect.height
        let xL = rect.minX
        let yB = rect.minY
        let baseY = yB + h * 0.12
        cg.setLineWidth(strokeWidth * 1.15)
        cg.strokeLineSegments(between: [
            CGPoint(x: xL + w * 0.50, y: baseY),
            CGPoint(x: xL + w * 0.92, y: baseY),
        ])

        let stemX = xL + w * 0.74
        cg.setLineWidth(strokeWidth)
        cg.move(to: CGPoint(x: stemX, y: baseY))
        cg.addLine(to: CGPoint(x: stemX, y: yB + h * 0.56))
        cg.addCurve(
            to: CGPoint(x: xL + w * 0.36, y: yB + h * 0.80),
            control1: CGPoint(x: stemX, y: yB + h * 0.88),
            control2: CGPoint(x: xL + w * 0.44, y: yB + h * 0.92)
        )
        cg.strokePath()

        let hood = CGPoint(x: xL + w * 0.35, y: yB + h * 0.52)
        let shade = CGMutablePath()
        shade.addArc(center: hood, radius: w * 0.25, startAngle: 0, endAngle: .pi, clockwise: false)
        shade.closeSubpath()
        let fillAlpha = smoothstep(t / 0.65)
        let outlineAlpha = 1 - smoothstep((t - 0.55) / 0.45)
        if fillAlpha > 0.001 {
            cg.setFillColor(faded(color, by: fillAlpha))
            cg.addPath(shade)
            cg.fillPath()
        }
        if outlineAlpha > 0.001 {
            cg.setStrokeColor(faded(color, by: outlineAlpha))
            cg.addPath(shade)
            cg.strokePath()
        }

        let rayGrow = smoothstep((t - 0.35) / 0.65)
        guard rayGrow > 0.001 else { return }
        cg.setLineWidth(strokeWidth * 0.92)
        cg.setStrokeColor(faded(color, by: rayGrow))
        let rayOffsets: [(CGFloat, CGFloat)] = [(-0.14, -0.20), (0, 0), (0.14, 0.20)]
        for (top, bottom) in rayOffsets {
            let p0 = CGPoint(x: hood.x + w * top, y: hood.y - h * 0.14)
            let p1Full = CGPoint(x: hood.x + w * bottom, y: baseY + h * 0.06)
            let p1 = rayGrow == 1 ? p1Full : CGPoint(
                x: p0.x + (p1Full.x - p0.x) * rayGrow,
                y: p0.y + (p1Full.y - p0.y) * rayGrow
            )
            cg.move(to: p0)
            cg.addLine(to: p1)
        }
        cg.strokePath()
    }
}

/// The same vector glyph for a tool tile or a picker label.
struct LumenGlyphView: View, Animatable {
    private let icon: LumenIcon
    private var litProgress: CGFloat
    private let color: Color
    private let maximumWidth: CGFloat
    private let strokeWidth: CGFloat
    @Environment(\.self) private var environment

    init(icon: LumenIcon, isLit: Bool, color: Color, maximumWidth: CGFloat, strokeWidth: CGFloat) {
        self.init(icon: icon, litProgress: isLit ? 1 : 0, color: color, maximumWidth: maximumWidth, strokeWidth: strokeWidth)
    }

    init(icon: LumenIcon, litProgress: CGFloat, color: Color, maximumWidth: CGFloat, strokeWidth: CGFloat) {
        self.icon = icon
        self.litProgress = litProgress
        self.color = color
        self.maximumWidth = maximumWidth
        self.strokeWidth = strokeWidth
    }

    init(icon: LumenIcon, isLit: Bool, tileSize: ToolTile.Size, color: Color) {
        self.init(icon: icon, litProgress: isLit ? 1 : 0, tileSize: tileSize, color: color)
    }

    init(icon: LumenIcon, litProgress: CGFloat, tileSize: ToolTile.Size, color: Color) {
        let strokeWidth: CGFloat = switch tileSize {
        case .small: 1.35
        case .regular: 1.5
        case .large: 1.75
        }
        self.init(icon: icon, litProgress: litProgress, color: color, maximumWidth: tileSize.side * 0.68, strokeWidth: strokeWidth)
    }

    nonisolated var animatableData: CGFloat {
        get { litProgress }
        set { litProgress = newValue }
    }

    var body: some View {
        let ink = color.resolve(in: environment).cgColor
        Canvas { context, canvasSize in
            guard canvasSize.width > 0, canvasSize.height > 0 else { return }
            let design = icon.designSize
            let scale = min(min(canvasSize.width, maximumWidth) / design.width, canvasSize.height / design.height)
            let width = design.width * scale
            let height = design.height * scale
            let rect = CGRect(
                x: (canvasSize.width - width) / 2,
                y: (canvasSize.height - height) / 2,
                width: width,
                height: height
            )
            context.withCGContext { cg in
                cg.saveGState()
                cg.translateBy(x: 0, y: canvasSize.height)
                cg.scaleBy(x: 1, y: -1)
                LumenGlyph.draw(icon, litProgress: litProgress, in: cg, rect: rect, color: ink, strokeWidth: strokeWidth)
                cg.restoreGState()
            }
        }
        .accessibilityHidden(true)
    }
}

struct LumenTileGlyphView: View {
    let model: AppModel
    let size: ToolTile.Size
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let state = model.menuBarState
        ZStack {
            ZStack {
                LumenGlyphView(icon: state.iconStyle, litProgress: state.isLit ? 1 : 0, tileSize: size, color: color)
                    // Replace the glyph to fade between still frames when Reduce Motion is on.
                    .id(reduceMotion ? state.isLit : nil)
                    .transition(.opacity)
            }
            .animation(reduceMotion ? PanelMotion.fade : .easeInOut(duration: 0.38), value: state.isLit)
            .id(state.iconStyle)
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.84)))
        }
        .animation(PanelMotion.spring(reduced: reduceMotion), value: state.iconStyle)
        .id(reduceMotion)
    }
}
