import Foundation

/// Advances the menu bar glyph from monotonic timestamps supplied by the caller.
@MainActor
final class LumenIconTransition {
    private struct LitAnimation {
        let from: CGFloat
        let start: TimeInterval
        let duration: TimeInterval
    }

    private static let styleDuration: TimeInterval = 0.24
    private static let litTolerance: CGFloat = 0.0001

    private(set) var currentIcon: LumenIcon
    private(set) var previousIcon: LumenIcon?
    private(set) var litProgress: CGFloat
    private(set) var targetLitProgress: CGFloat
    private(set) var styleProgress: CGFloat = 1
    private var litAnimation: LitAnimation?
    private var styleStart: TimeInterval = 0

    init(icon: LumenIcon, isLit: Bool) {
        currentIcon = icon
        litProgress = isLit ? 1 : 0
        targetLitProgress = litProgress
    }

    var isAnimating: Bool {
        abs(litProgress - targetLitProgress) > Self.litTolerance || previousIcon != nil
    }

    @discardableResult
    func update(icon: LumenIcon, isLit: Bool, at now: TimeInterval, reduceMotion: Bool) -> Bool {
        let oldFrame = (currentIcon, previousIcon, litProgress, targetLitProgress, styleProgress)
        let target: CGFloat = isLit ? 1 : 0
        if reduceMotion {
            currentIcon = icon
            previousIcon = nil
            litProgress = target
            targetLitProgress = target
            styleProgress = 1
            litAnimation = nil
        } else {
            advance(to: now)
            if icon != currentIcon {
                // Swapping the two layers preserves their opacity when a style change reverses.
                styleProgress = icon == previousIcon ? 1 - styleProgress : 0
                previousIcon = currentIcon
                currentIcon = icon
                styleStart = now - Self.styleDuration * Double(styleProgress)
            }
            if target != targetLitProgress {
                targetLitProgress = target
                let distance = abs(target - litProgress)
                if distance > Self.litTolerance {
                    litAnimation = LitAnimation(from: litProgress, start: now, duration: max(0.06, 0.38 * Double(distance)))
                } else {
                    litProgress = target
                    litAnimation = nil
                }
            }
        }
        return oldFrame != (currentIcon, previousIcon, litProgress, targetLitProgress, styleProgress)
    }

    func advance(to now: TimeInterval) {
        if let litAnimation {
            let t = smoothstep((now - litAnimation.start) / litAnimation.duration)
            litProgress = litAnimation.from + (targetLitProgress - litAnimation.from) * t
            if now >= litAnimation.start + litAnimation.duration || abs(litProgress - targetLitProgress) <= Self.litTolerance {
                litProgress = targetLitProgress
                self.litAnimation = nil
            }
        }
        if previousIcon != nil {
            if now >= styleStart + Self.styleDuration {
                styleProgress = 1
                previousIcon = nil
            } else {
                styleProgress = clamp01((now - styleStart) / Self.styleDuration)
            }
        }
    }
}
