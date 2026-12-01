import AppKit

/// A menu bar glyph, optionally followed by a short number.
///
/// A template image, so the menu bar tints it like the system's own icons on a light, dark or tinted menu bar. The
/// width is rounded up to whole points: a fractional width makes every icon to its left shift as the number changes.
@MainActor
public enum MenuBarGlyph {
    public static let height: CGFloat = 22
    public static let defaultSymbolPointSize: CGFloat = 15.5
    private static let textGap: CGFloat = 4
    private static let font = NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .medium)

    public static func image(
        symbol name: String,
        symbolPointSize: CGFloat = defaultSymbolPointSize,
        text: String?,
        accessibilityDescription: String
    ) -> NSImage {
        let symbol = symbolImage(name, pointSize: symbolPointSize)
        return image(iconWidth: symbol.size.width, text: text, accessibilityDescription: accessibilityDescription) { rect in
            symbol.draw(in: NSRect(
                x: rect.midX - symbol.size.width / 2,
                y: rect.midY - symbol.size.height / 2,
                width: symbol.size.width,
                height: symbol.size.height
            ))
        }
    }

    /// Draws into a whole-point slot in AppKit's bottom-left coordinate space.
    public static func image(
        iconWidth: CGFloat,
        text: String?,
        accessibilityDescription: String,
        draw: @escaping (NSRect) -> Void
    ) -> NSImage {
        let symbolWidth = iconWidth.rounded(.up)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
        let text = text?.isEmpty == false ? text : nil
        let textSize = text.map { ($0 as NSString).size(withAttributes: attributes) } ?? .zero
        let width = text == nil ? symbolWidth : symbolWidth + textGap + textSize.width.rounded(.up)
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            NSGraphicsContext.saveGraphicsState()
            draw(NSRect(x: 0, y: 0, width: symbolWidth, height: height))
            NSGraphicsContext.restoreGraphicsState()
            if let text {
                (text as NSString).draw(
                    at: NSPoint(x: symbolWidth + textGap, y: (height - textSize.height) / 2 + 0.5),
                    withAttributes: attributes
                )
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = accessibilityDescription
        return image
    }

    private static func symbolImage(_ name: String, pointSize: CGFloat) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.black]))
        guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else {
            return NSImage(size: NSSize(width: pointSize, height: pointSize), flipped: false) { rect in
                NSColor.black.setFill()
                NSBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3)).fill()
                return true
            }
        }
        return symbol
    }

    /// Hands back the previous image while nothing it draws has changed, so the shell skips the repaint.
    @MainActor
    public final class Cache {
        private var key: String?
        private var image: NSImage?

        public init() {}

        public func image(
            symbol: String,
            symbolPointSize: CGFloat = MenuBarGlyph.defaultSymbolPointSize,
            text: String?,
            accessibilityDescription: String
        ) -> NSImage {
            let key = "symbol|\(symbol)|\(symbolPointSize)|\(text ?? "")|\(accessibilityDescription)"
            return cachedImage(key: key) {
                MenuBarGlyph.image(
                    symbol: symbol,
                    symbolPointSize: symbolPointSize,
                    text: text,
                    accessibilityDescription: accessibilityDescription
                )
            }
        }

        public func image(
            key: String,
            iconWidth: CGFloat,
            text: String?,
            accessibilityDescription: String,
            draw: @escaping (NSRect) -> Void
        ) -> NSImage {
            let key = "custom|\(key)|\(iconWidth)|\(text ?? "")|\(accessibilityDescription)"
            return cachedImage(key: key) {
                MenuBarGlyph.image(
                    iconWidth: iconWidth,
                    text: text,
                    accessibilityDescription: accessibilityDescription,
                    draw: draw
                )
            }
        }

        private func cachedImage(key: String, makeImage: () -> NSImage) -> NSImage {
            if key == self.key, let image { return image }
            let image = makeImage()
            self.key = key
            self.image = image
            return image
        }
    }
}
