import AppKit
import PrismKit
import Testing
@testable import LumenTool
@testable import VitalsTool

@MainActor
struct MenuBarGlyphTests {
    @Test func theImageIsATemplateSoTheMenuBarTintsIt() {
        #expect(MenuBarGlyph.image(symbol: "cpu", text: nil, accessibilityDescription: "x").isTemplate)
        #expect(PrismMark.menuBarImage(accessibilityDescription: "Prism").isTemplate)
    }

    @Test(arguments: LumenIcon.allCases)
    func lumenIconsUseWholePointTemplateSlots(_ icon: LumenIcon) {
        let slot: CGFloat = icon == .horizon ? 21 : 20
        for text in [nil, "25m"] {
            let asleep = LumenTool.statusIconImage(icon: icon, isLit: false, text: text, accessibilityDescription: "Lumen")
            let awake = LumenTool.statusIconImage(icon: icon, isLit: true, text: text, accessibilityDescription: "Lumen")
            #expect(asleep.size == awake.size)
            for image in [asleep, awake] {
                #expect(image.isTemplate)
                #expect(image.accessibilityDescription == "Lumen")
                #expect(image.size.height == MenuBarGlyph.height)
                #expect(image.size.width == image.size.width.rounded())
                if text == nil {
                    #expect(image.size.width == slot)
                } else {
                    #expect(image.size.width > slot)
                }
            }
        }
    }

    @Test(arguments: LumenIcon.allCases, [false, true])
    func lumenProgressEndpointsMatchTheBooleanRendering(_ icon: LumenIcon, isLit: Bool) throws {
        let endpoint = LumenGlyph.menuBarImage(icon: icon, litProgress: isLit ? 1 : 0, text: nil, accessibilityDescription: "")
        let steady = LumenTool.statusIconImage(icon: icon, isLit: isLit, text: nil)
        #expect(endpoint.size == steady.size)
        let endpointBitmap = try Self.rasterize(endpoint, scale: 4)
        let steadyBitmap = try Self.rasterize(steady, scale: 4)
        let endpointPixels = try #require(endpointBitmap.bitmapData)
        let steadyPixels = try #require(steadyBitmap.bitmapData)
        #expect(Data(bytes: endpointPixels, count: endpointBitmap.bytesPerPlane) ==
                Data(bytes: steadyPixels, count: steadyBitmap.bytesPerPlane))
    }

    @Test(arguments: LumenIcon.allCases, [CGFloat(0.25), 0.5, 0.75])
    func lumenIntermediateFramesKeepTheTemplateSlot(_ icon: LumenIcon, progress: CGFloat) throws {
        let image = LumenGlyph.menuBarImage(icon: icon, litProgress: progress, text: nil, accessibilityDescription: "Lumen")
        let steady = LumenTool.statusIconImage(icon: icon, isLit: false, text: nil)
        #expect(image.isTemplate)
        #expect(image.size == steady.size)
        #expect(image.size.width == image.size.width.rounded())
        #expect(Self.coverage(try Self.rasterize(image, scale: 4)) > 0)
    }

    @Test func lumenCrossfadeDrawsATemplateFrame() throws {
        let image = MenuBarGlyph.image(
            iconWidth: LumenIcon.lamp.menuBarWidth,
            text: nil,
            accessibilityDescription: "Lumen",
            draw: LumenGlyph.menuBarCrossfadeDrawing(from: .horizon, to: .lamp, litProgress: 0.5, styleProgress: 0.5)
        )
        #expect(image.isTemplate)
        #expect(Self.coverage(try Self.rasterize(image, scale: 4)) > 0)
    }

    @Test(arguments: LumenIcon.allCases)
    func lumenMenuPreviewsDrawAtTheirTemplateSize(_ icon: LumenIcon) throws {
        let image = LumenGlyph.menuPreviewImage(icon: icon)
        #expect(image.isTemplate)
        #expect(image.size == NSSize(width: 16, height: 13))
        #expect(Self.coverage(try Self.rasterize(image, scale: 4)) > 0)
    }

    @Test(arguments: LumenIcon.allCases)
    func lumenIconsAreCenteredAndGainInkWhileAwake(_ icon: LumenIcon) throws {
        let scale: CGFloat = 4
        let asleep = try Self.rasterize(LumenTool.statusIconImage(icon: icon, isLit: false, text: nil), scale: scale)
        let awake = try Self.rasterize(LumenTool.statusIconImage(icon: icon, isLit: true, text: nil), scale: scale)
        #expect(Self.coverage(asleep) < Self.coverage(awake))
        for bitmap in [asleep, awake] {
            let rows = Self.inkRows(bitmap)
            let minY = try #require(rows.first)
            let maxY = try #require(rows.last)
            let midpoint = (CGFloat(minY + maxY) + 1) / (2 * scale)
            #expect(abs(midpoint - MenuBarGlyph.height / 2) <= 1.2)
        }
    }

    @Test func theHorizonCrescentOpensTowardTheUpperRight() throws {
        let scale: CGFloat = 4
        let moon = LumenTool.statusIconImage(icon: .horizon, isLit: false, text: nil)
        let bitmap = try Self.rasterize(moon, scale: scale)
        func alpha(x: CGFloat, y: CGFloat) -> CGFloat {
            bitmap.colorAt(x: Int(x * scale), y: bitmap.pixelsHigh - 1 - Int(y * scale))?.alphaComponent ?? 0
        }
        #expect(alpha(x: 5.5, y: 11.5) > 0.5)
        #expect(alpha(x: 11.25, y: 5.75) > 0.5)
        #expect(alpha(x: 15.25, y: 15.5) == 0)
    }

    @Test func lumenKeepsItsSavedStatusItemIdentifier() {
        #expect(LumenTool().statusIcons().first?.id == "lamp")
    }

    @Test func textMakesTheItemWider() {
        let bare = MenuBarGlyph.image(symbol: "internaldrive", text: nil, accessibilityDescription: "x")
        let withText = MenuBarGlyph.image(symbol: "internaldrive", text: "119 GB", accessibilityDescription: "x")
        #expect(withText.size.width > bare.size.width)
    }

    @Test func emptyTextIsTheSameAsNone() {
        let bare = MenuBarGlyph.image(symbol: "internaldrive", text: nil, accessibilityDescription: "x")
        let empty = MenuBarGlyph.image(symbol: "internaldrive", text: "", accessibilityDescription: "x")
        #expect(empty.size == bare.size)
    }

    @Test func theWidthIsWholePointsSoNeighboursDoNotShift() {
        for text in [nil, "119 GB", "9.8 GB", "62%"] {
            let width = MenuBarGlyph.image(symbol: "internaldrive", text: text, accessibilityDescription: "x").size.width
            #expect(width == width.rounded())
        }
    }

    @Test func paddedCPULoadKeepsTheIconWidth() {
        let width = { (usage: Double) in
            MenuBarGlyph.image(
                symbol: "cpu",
                text: CPUReading(user: usage, system: 0).reading.menuBarText,
                accessibilityDescription: "x"
            ).size.width
        }
        #expect(width(0.05) == width(1))
        #expect(width(0.42) == width(1))
    }

    @Test(arguments: LumenIcon.allCases)
    func theCustomCacheHandsBackTheSameImageUntilSomethingChanges(_ icon: LumenIcon) {
        let cache = MenuBarGlyph.Cache()
        func image(_ style: LumenIcon, isLit: Bool = false, text: String? = nil) -> NSImage {
            cache.image(
                key: "\(style.rawValue)|\(isLit)",
                iconWidth: style.menuBarWidth,
                text: text,
                accessibilityDescription: "Lumen",
                draw: LumenGlyph.menuBarDrawing(icon: style, isLit: isLit)
            )
        }
        let asleep = image(icon)
        #expect(image(icon) === asleep)
        let awake = image(icon, isLit: true)
        #expect(awake !== asleep)
        let countdown = image(icon, isLit: true, text: "25m")
        #expect(countdown !== awake)
        let otherStyle: LumenIcon = icon == .horizon ? .lamp : .horizon
        #expect(image(otherStyle, isLit: true, text: "25m") !== countdown)
    }

    @Test func aSmallerPointSizeDrawsASmallerDoor() {
        let regular = MenuBarGlyph.image(symbol: "door.left.hand.open", text: nil, accessibilityDescription: "x")
        let small = MenuBarGlyph.image(symbol: "door.left.hand.open", symbolPointSize: 13.5, text: nil, accessibilityDescription: "x")
        #expect(small.size.width <= regular.size.width)
        #expect(small.size.height == MenuBarGlyph.height)
        #expect(Self.coverage(small) < Self.coverage(regular))
        #expect(Self.inkHeight(small) < Self.inkHeight(regular))
    }

    @Test func withoutAPointSizeTheIconIsDrawnAtTheDefault() {
        let implicit = MenuBarGlyph.image(symbol: "door.left.hand.open", text: nil, accessibilityDescription: "x")
        let explicit = MenuBarGlyph.image(symbol: "door.left.hand.open", symbolPointSize: 15.5, text: nil, accessibilityDescription: "x")
        #expect(MenuBarGlyph.defaultSymbolPointSize == 15.5)
        #expect(implicit.size == explicit.size)
        #expect(Self.coverage(implicit) == Self.coverage(explicit))
    }

    @Test func theCacheTellsPointSizesApart() {
        let cache = MenuBarGlyph.Cache()
        let regular = cache.image(symbol: "door.left.hand.open", text: nil, accessibilityDescription: "x")
        let small = cache.image(symbol: "door.left.hand.open", symbolPointSize: 13.5, text: nil, accessibilityDescription: "x")
        #expect(small !== regular)
        #expect(cache.image(symbol: "door.left.hand.open", symbolPointSize: 13.5, text: nil, accessibilityDescription: "x") === small)
    }

    /// The sum of every pixel's alpha: how much ink the menu bar would draw.
    private static func coverage(_ image: NSImage) -> Double {
        guard let data = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: data) else { return 0 }
        return coverage(bitmap)
    }

    private static func coverage(_ bitmap: NSBitmapImageRep) -> Double {
        var total = 0.0
        for x in 0..<bitmap.pixelsWide {
            for y in 0..<bitmap.pixelsHigh {
                total += Double(bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0)
            }
        }
        return total
    }

    /// How many pixel rows have any ink.
    private static func inkHeight(_ image: NSImage) -> Int {
        guard let data = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: data) else { return 0 }
        return inkRows(bitmap).count
    }

    private static func inkRows(_ bitmap: NSBitmapImageRep) -> [Int] {
        (0..<bitmap.pixelsHigh).filter { y in
            (0..<bitmap.pixelsWide).contains { x in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0 }
        }
    }

    private static func rasterize(_ image: NSImage, scale: CGFloat) throws -> NSBitmapImageRep {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(image.size.width * scale),
            pixelsHigh: Int(image.size.height * scale),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ))
        bitmap.size = image.size
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(origin: .zero, size: image.size))
        return bitmap
    }
}

@MainActor
struct LumenIconTransitionTests {
    @Test func lightingInterpolatesUntilItReachesTheExactEndpoint() {
        let transition = LumenIconTransition(icon: .horizon, isLit: false)
        #expect(transition.update(icon: .horizon, isLit: true, at: 0, reduceMotion: false))
        #expect(transition.litProgress == 0)
        #expect(transition.targetLitProgress == 1)
        #expect(transition.isAnimating)

        transition.advance(to: 0.095)
        #expect(abs(transition.litProgress - 0.15625) < 0.0001)
        transition.advance(to: 0.19)
        #expect(abs(transition.litProgress - 0.5) < 0.0001)
        transition.advance(to: 0.38)
        #expect(transition.litProgress == 1)
        #expect(!transition.isAnimating)
        #expect(!transition.update(icon: .horizon, isLit: true, at: 1, reduceMotion: false))
    }

    @Test func lightingReversesFromItsCurrentFrame() {
        let transition = LumenIconTransition(icon: .horizon, isLit: false)
        transition.update(icon: .horizon, isLit: true, at: 0, reduceMotion: false)
        transition.advance(to: 0.19)
        let midpoint = transition.litProgress
        #expect(transition.update(icon: .horizon, isLit: false, at: 0.19, reduceMotion: false))
        #expect(transition.litProgress == midpoint)
        #expect(transition.targetLitProgress == 0)
        #expect(transition.isAnimating)

        transition.advance(to: 0.285)
        #expect(abs(transition.litProgress - 0.25) < 0.0001)
        transition.advance(to: 0.38)
        #expect(transition.litProgress == 0)
        #expect(!transition.isAnimating)
    }

    @Test func styleCrossfadeClearsThePreviousIconAtTheEnd() {
        let transition = LumenIconTransition(icon: .horizon, isLit: true)
        #expect(transition.update(icon: .lamp, isLit: true, at: 0, reduceMotion: false))
        #expect(transition.previousIcon == .horizon)
        #expect(transition.currentIcon == .lamp)
        #expect(transition.styleProgress == 0)
        #expect(transition.isAnimating)

        transition.advance(to: 0.12)
        #expect(abs(transition.styleProgress - 0.5) < 0.0001)
        #expect(transition.litProgress == 1)
        transition.advance(to: 0.24)
        #expect(transition.styleProgress == 1)
        #expect(transition.previousIcon == nil)
        #expect(!transition.isAnimating)
    }

    @Test func styleReversalKeepsBothLayersAtTheirCurrentOpacity() {
        let transition = LumenIconTransition(icon: .horizon, isLit: false)
        transition.update(icon: .lamp, isLit: true, at: 0, reduceMotion: false)
        transition.update(icon: .horizon, isLit: true, at: 0.06, reduceMotion: false)
        #expect(transition.previousIcon == .lamp)
        #expect(transition.currentIcon == .horizon)
        #expect(abs(transition.styleProgress - 0.75) < 0.0001)
        #expect(transition.litProgress > 0)

        transition.advance(to: 0.12)
        #expect(transition.previousIcon == nil)
        #expect(transition.isAnimating)
        transition.advance(to: 0.38)
        #expect(!transition.isAnimating)
    }

    @Test func reduceMotionSnapsImmediatelyAndCancelsBothAnimations() {
        let transition = LumenIconTransition(icon: .horizon, isLit: false)
        transition.update(icon: .lamp, isLit: true, at: 0, reduceMotion: false)
        transition.advance(to: 0.12)
        #expect(transition.update(icon: .lamp, isLit: true, at: 0.12, reduceMotion: true))
        #expect(transition.currentIcon == .lamp)
        #expect(transition.previousIcon == nil)
        #expect(transition.styleProgress == 1)
        #expect(transition.litProgress == 1)
        #expect(transition.targetLitProgress == 1)
        #expect(!transition.isAnimating)

        #expect(transition.update(icon: .horizon, isLit: false, at: 0.13, reduceMotion: true))
        #expect(transition.currentIcon == .horizon)
        #expect(transition.litProgress == 0)
        #expect(!transition.isAnimating)
        transition.advance(to: 1)
        #expect(transition.litProgress == 0)
    }
}

@MainActor
struct MenuBarStateTests {
    @Test func countingShowsTimeOnlyWhenAsked() {
        #expect(MenuBarState(mode: .counting(remaining: 1500), showsTime: true).timeText == "25m")
        #expect(MenuBarState(mode: .counting(remaining: 1500), showsTime: false).timeText == nil)
    }

    @Test func foreverHasNoCountdown() {
        #expect(MenuBarState(mode: .forever, showsTime: true).timeText == nil)
        #expect(!MenuBarState(mode: .forever, showsTime: true).accessibilityText.isEmpty)
    }

    @Test func theGlyphIsLitOnlyWhileAwake() {
        #expect(!MenuBarState(mode: .asleep, showsTime: true).isLit)
        #expect(MenuBarState(mode: .forever, showsTime: true).isLit)
        #expect(MenuBarState(mode: .counting(remaining: 60), showsTime: true).isLit)
    }
}

struct BatterySymbolTests {
    @Test func theGlyphDrainsWithTheLevel() {
        #expect(Reading.batterySymbol(percent: 100) == "battery.100percent")
        #expect(Reading.batterySymbol(percent: 88) == "battery.100percent")
        #expect(Reading.batterySymbol(percent: 87) == "battery.75percent")
        #expect(Reading.batterySymbol(percent: 62) == "battery.50percent")
        #expect(Reading.batterySymbol(percent: 37) == "battery.25percent")
        #expect(Reading.batterySymbol(percent: 12) == "battery.0percent")
        #expect(Reading.batterySymbol(percent: 0) == "battery.0percent")
    }

    @Test func everySymbolExists() {
        let lumenSymbols = LumenIcon.allCases.flatMap { icon in
            [MenuBarState.Mode.asleep, .forever].map { mode in
                MenuBarState(mode: mode, showsTime: true, iconStyle: icon).symbolName
            }
        }
        for name in ["door.left.hand.open", "list.clipboard"]
            + lumenSymbols
            + Reading.Kind.allCases.map(\.symbolName)
            + [100, 75, 50, 25, 0].map({ Reading.batterySymbol(percent: $0) }) {
            #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "\(name)")
        }
    }
}
