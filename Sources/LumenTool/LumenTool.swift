import AppKit
import Observation
import PrismKit
import SwiftUI

/// The Lumen tool as the shell sees it. `AppModel`, `SessionEngine` and `LidControl` stay internal to this module.
@MainActor
public final class LumenTool: Tool {
    public static let id = ToolID("lumen")

    private let model: AppModel
    private let ticker = Ticker()
    private let glyph = MenuBarGlyph.Cache()
    private let transition: LumenIconTransition
    private var animationTimer: Timer?
    private var started = false

    public init() {
        let model = AppModel()
        let state = model.menuBarState
        self.model = model
        transition = LumenIconTransition(icon: state.iconStyle, isLit: state.isLit)
        model.onMenuBarStateChange = { [weak self] in self?.syncIconTransition() }
    }

    public var title: String { "Lumen" }
    public var tagline: String { LumenStrings.tagline }
    public var symbolName: String { model.menuBarState.symbolName }
    public var tint: ToolTint { Palette.lumen }
    public var blocksRelaunch: Bool { model.isAwake }

    public var summary: String {
        Self.summary(isAwake: model.isAwake, remaining: model.remaining)
    }

    /// "29 min left", "Awake" until stopped, or "Not keeping awake".
    static func summary(isAwake: Bool, remaining: TimeInterval?) -> String {
        guard isAwake else { return LumenStrings.notKeepingAwake }
        return remaining.map { LumenStrings.inTime(TimeText.remaining($0)) } ?? LumenStrings.awake
    }

    public func start() {
        guard !started else { return }
        started = true
        model.launch()
        ticker.start(every: 1) { [weak self] in self?.model.uiTick() }
    }

    public func stop() {
        guard started else { return }
        started = false
        stopAnimation()
        ticker.stop()
        model.tearDown()
    }

    public func prepareForRelaunch() -> RelaunchHold? {
        model.prepareForRelaunch()
    }

    public func relaunchCancelled() {
        model.relaunchCancelled()
    }

    public func tileGlyph(size: ToolTile.Size, color: Color) -> AnyView? {
        AnyView(LumenTileGlyphView(model: model, size: size, color: color))
    }

    public func statusIcons() -> [StatusIcon] {
        let state = model.menuBarState
        let description = "\(title): \(state.accessibilityText)"
        let image: NSImage
        if !transition.isAnimating {
            image = glyph.image(
                key: "\(state.iconStyle.rawValue)|\(state.isLit)",
                iconWidth: state.iconStyle.menuBarWidth,
                text: state.timeText,
                accessibilityDescription: description,
                draw: LumenGlyph.menuBarDrawing(icon: state.iconStyle, isLit: state.isLit)
            )
        } else if let from = transition.previousIcon {
            image = MenuBarGlyph.image(
                iconWidth: transition.currentIcon.menuBarWidth,
                text: state.timeText,
                accessibilityDescription: description,
                draw: LumenGlyph.menuBarCrossfadeDrawing(
                    from: from, to: transition.currentIcon,
                    litProgress: transition.litProgress, styleProgress: transition.styleProgress
                )
            )
        } else {
            image = LumenGlyph.menuBarImage(
                icon: transition.currentIcon, litProgress: transition.litProgress,
                text: state.timeText, accessibilityDescription: description
            )
        }
        return [StatusIcon(id: "lamp", image: image)]
    }

    private func syncIconTransition() {
        let state = model.menuBarState
        transition.update(
            icon: state.iconStyle, isLit: state.isLit,
            at: ProcessInfo.processInfo.systemUptime,
            reduceMotion: !started || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        )
        if transition.isAnimating {
            if animationTimer == nil {
                let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
                    guard let self else {
                        timer.invalidate()
                        return
                    }
                    MainActor.assumeIsolated { self.animationTick() }
                }
                RunLoop.main.add(timer, forMode: .common)
                animationTimer = timer
            }
        } else {
            stopAnimation()
        }
        ToolStatusRoute.needsSync()
    }

    private func animationTick() {
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            syncIconTransition()
            return
        }
        transition.advance(to: ProcessInfo.processInfo.systemUptime)
        if !transition.isAnimating { stopAnimation() }
        ToolStatusRoute.needsSync()
    }

    private func stopAnimation() {
        animationTimer?.invalidate()
        animationTimer = nil
    }

    public static func statusIconImage(
        icon: LumenIcon,
        isLit: Bool,
        text: String?,
        accessibilityDescription: String = ""
    ) -> NSImage {
        LumenGlyph.menuBarImage(icon: icon, isLit: isLit, text: text, accessibilityDescription: accessibilityDescription)
    }

    public func controlsView() -> AnyView {
        AnyView(LiveControlsView(model: model, actions: ControlsActions(
            toggle: { [model] in model.toggle() },
            setLength: { [model] in model.setLength($0) },
            setKeepsDisplayAwake: { [model] in model.setKeepsDisplayAwake($0) },
            setKeepsAwakeWithLidClosed: { [model] enabled in
                Task { await model.setKeepsAwakeWithLidClosed(enabled) }
            },
            confirmLidChange: { [model] in LidPrompter.presentLidPrompt(model: model) }
        )))
    }

    public func settingsView() -> AnyView? {
        AnyView(LumenSettingsView(preferences: model.preferences))
    }

    public func menuBarSettings() -> MenuBarSettings? {
        MenuBarSettings(rows: AnyView(LumenMenuBarSettingsView(preferences: model.preferences)))
    }

    #if DEBUG
    /// Starts a 30 minute session without remembering the length, so a capture shows a countdown and a script can
    /// check the power assertion.
    public func startForDebug() {
        model.engine.start(length: .thirtyMinutes, keepsDisplayAwake: model.preferences.keepsDisplayAwake)
    }

    /// Keeps the Mac awake with the lid closed too, but only with the helper this build carries already installed,
    /// so it never asks for an administrator password.
    public func keepAwakeWithLidClosedForDebug() {
        Task { [model] in
            // After the clean-up at launch, which would otherwise delete the new flag as a leftover.
            try? await Task.sleep(for: .seconds(2))
            await model.lid.refresh()
            guard model.lid.isHelperInstalled else {
                print("lid closed: the helper is missing or from another build, so it is left off")
                return
            }
            await model.setKeepsAwakeWithLidClosed(true)
            print("lid closed: \(model.preferences.keepsAwakeWithLidClosed ? "on" : "off")")
        }
    }

    /// Shows the note under the Screen and Lid closed buttons, on battery, together with an error.
    public func showNotesForDebug(_ shows: Bool) {
        model.showsNotesForDebug = shows
    }

    /// Call before the tool starts.
    public func leaveLidAloneForDebug() {
        model.leavesLidAloneForDebug = true
    }
    #endif
}
