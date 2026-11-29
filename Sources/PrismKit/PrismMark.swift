import AppKit
import SwiftUI

/// Prism's own visual mark: one primary spine followed by four parallel 60° refracted bars, matching the App Icon.
///
/// Used in two places: a single-color template image in the menu bar when every tool has hidden its own icon, and a
/// full-color brand tile at the top of the General page in the Prism window.
public enum PrismMark {
    /// Geometry in normalized 0...1 coordinates (matches `Resources/AppIcon.icon` S2 proportions).
    private struct Bar {
        let bottom: CGPoint
        let top: CGPoint
        let relativeWidth: CGFloat
    }

    private static let bars: [Bar] = {
        let a = CGPoint(x: 0.50, y: 0.14)
        let b = CGPoint(x: 0.12, y: 0.86)
        let c = CGPoint(x: 0.88, y: 0.86)
        func lerp(_ p: CGPoint, _ q: CGPoint, _ t: CGFloat) -> CGPoint {
            CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t)
        }
        return [
            Bar(bottom: b, top: a, relativeWidth: 0.088),
            Bar(bottom: lerp(b, c, 0.22), top: lerp(a, c, 0.22), relativeWidth: 0.074),
            Bar(bottom: lerp(b, c, 0.43), top: lerp(a, c, 0.43), relativeWidth: 0.072),
            Bar(bottom: lerp(b, c, 0.635), top: lerp(a, c, 0.635), relativeWidth: 0.070),
            Bar(bottom: lerp(b, c, 0.82), top: lerp(a, c, 0.82), relativeWidth: 0.068),
        ]
    }()

    /// Template image for the menu bar fallback item, sized to sit cleanly beside macOS system icons.
    @MainActor
    public static func menuBarImage(accessibilityDescription: String) -> NSImage {
        let width: CGFloat = 18
        let height = MenuBarGlyph.height
        let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { _ in
            let side: CGFloat = 15
            let origin = CGPoint(x: (width - side) / 2, y: (height - side) / 2)
            for (index, bar) in bars.enumerated() {
                let path = NSBezierPath()
                path.move(to: CGPoint(x: origin.x + bar.bottom.x * side, y: origin.y + bar.bottom.y * side))
                path.line(to: CGPoint(x: origin.x + bar.top.x * side, y: origin.y + bar.top.y * side))
                path.lineCapStyle = .round
                path.lineWidth = index == 0 ? 1.85 : 1.45
                NSColor.black.setStroke()
                path.stroke()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = accessibilityDescription
        return image
    }

    /// Prism's brand tile for the General page header: matches `ToolTile`'s shape while displaying the colored mark.
    public struct Tile: View {
        private let size: ToolTile.Size
        @Environment(\.colorScheme) private var colorScheme

        public init(size: ToolTile.Size = .large) {
            self.size = size
        }

        public var body: some View {
            let side = size.side
            let inset: CGFloat = size == .large ? 6.5 : 5
            let strokeScale: CGFloat = size == .large ? 1.15 : 1.0
            let barColors: [Color] = [
                colorScheme == .dark ? Color(nsColor: NSColor(srgbRed: 0.96, green: 0.97, blue: 0.99, alpha: 1))
                    : Color(nsColor: NSColor(srgbRed: 0.17, green: 0.20, blue: 0.27, alpha: 1)),
                Color(nsColor: Palette.lumen.glyph),
                Color(nsColor: Palette.vitals.glyph),
                Color(nsColor: Palette.portal.glyph),
                Color(nsColor: Palette.recall.glyph),
            ]
            Canvas { context, canvasSize in
                let drawSide = min(canvasSize.width, canvasSize.height)
                let origin = CGPoint(
                    x: (canvasSize.width - drawSide) / 2,
                    y: (canvasSize.height - drawSide) / 2
                )
                for (index, bar) in bars.enumerated() {
                    var path = Path()
                    path.move(to: CGPoint(x: origin.x + bar.bottom.x * drawSide, y: origin.y + bar.bottom.y * drawSide))
                    path.addLine(to: CGPoint(x: origin.x + bar.top.x * drawSide, y: origin.y + bar.top.y * drawSide))
                    context.stroke(
                        path,
                        with: .color(barColors[index]),
                        style: StrokeStyle(lineWidth: bar.relativeWidth * drawSide * strokeScale, lineCap: .round)
                    )
                }
            }
            .padding(inset)
            .frame(width: side, height: side)
            .background {
                let shape = RoundedRectangle(cornerRadius: size.radius, style: .continuous)
                shape
                    .fill(
                        LinearGradient(
                            colors: colorScheme == .dark
                                ? [Color(red: 0.15, green: 0.16, blue: 0.21), Color(red: 0.09, green: 0.10, blue: 0.14)]
                                : [Color(red: 0.97, green: 0.98, blue: 0.99), Color(red: 0.89, green: 0.91, blue: 0.94)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(shape.strokeBorder(Color(nsColor: Palette.cardBorder), lineWidth: 1))
            }
            .accessibilityHidden(true)
        }
    }
}
