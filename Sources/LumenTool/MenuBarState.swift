import Foundation

/// What the menu bar shows: the icon style, awake state and optional countdown.
struct MenuBarState: Equatable, Sendable {
    enum Mode: Equatable, Sendable {
        /// The Mac may sleep.
        case asleep
        /// Awake, with no timer set.
        case forever
        /// Awake, counting down.
        case counting(remaining: Int)
    }

    var mode: Mode
    var showsTime: Bool
    var iconStyle: LumenIcon = .horizon

    var symbolName: String {
        switch iconStyle {
        case .horizon: isLit ? "sun.horizon.fill" : "sun.horizon"
        case .lamp: isLit ? "lamp.desk.fill" : "lamp.desk"
        }
    }

    /// The glyph shows rays while the Mac is kept awake.
    var isLit: Bool {
        mode != .asleep
    }

    var timeText: String? {
        guard showsTime, case .counting(let remaining) = mode else { return nil }
        return TimeText.compact(TimeInterval(remaining))
    }

    var accessibilityText: String {
        switch mode {
        case .asleep: LumenStrings.sleeping
        case .forever: LumenStrings.awake
        case .counting(let remaining): LumenStrings.inTime(TimeText.remaining(TimeInterval(remaining)))
        }
    }
}
