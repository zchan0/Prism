import Foundation
import Testing
@testable import LumenTool
import PrismKit

@MainActor
struct PreferencesTests {
    @Test func newInstallDefaultsToUntilStopped() {
        let defaults = MemoryDefaults()
        let preferences = Preferences(defaults: defaults)
        #expect(preferences.lastLength == .forever)
    }

    @Test func aPickedLengthSurvivesARelaunch() {
        let defaults = MemoryDefaults()
        Preferences(defaults: defaults).lastLength = .oneHour
        #expect(Preferences(defaults: defaults).lastLength == .oneHour)
    }

    @Test func newInstallUsesHorizon() {
        #expect(Preferences(defaults: MemoryDefaults()).iconStyle == .horizon)
    }

    @Test func aPickedIconSurvivesARelaunch() {
        let defaults = MemoryDefaults()
        Preferences(defaults: defaults).iconStyle = .lamp
        #expect(defaults.string(forKey: "tools.lumen.iconStyle") == "lamp")
        #expect(Preferences(defaults: defaults).iconStyle == .lamp)
    }

    @Test func anUnknownIconFallsBackToHorizon() {
        let defaults = MemoryDefaults()
        defaults.set("unknown", forKey: "tools.lumen.iconStyle")
        #expect(Preferences(defaults: defaults).iconStyle == .horizon)
    }
}
