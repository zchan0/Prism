import PrismKit
import SwiftUI

/// The awake tool's settings, shown under its controls on its page in the Prism window.
struct LumenSettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        PanelSection(LumenStrings.sessions) {
            PanelRow(LumenStrings.lengthPicker) {
                PanelPopUp(selection: $preferences.lastLength, options: SessionLength.displayOrder) { length in
                    LumenStrings.lengthName(length)
                }
            }
            PanelDivider.inCard
            PanelRow(LumenStrings.lowBatteryStops) {
                PanelPopUp(selection: $preferences.lowBatteryThreshold, options: LowBatteryThreshold.allCases) { threshold in
                    threshold == .off ? LumenStrings.lowBatteryOff : LumenStrings.percent(threshold.rawValue)
                }
            }
            PanelDivider.inCard
            PanelRow(LumenStrings.notifiesWhenTimerEnds) {
                PanelSwitch(isOn: $preferences.notifiesWhenTimerEnds)
            }
            PanelDivider.inCard
            PanelRow(LumenStrings.notifiesWhenBatteryLow) {
                PanelSwitch(isOn: $preferences.notifiesWhenBatteryLow)
            }
        }
    }
}

/// The row the Prism window's Menu Bar card adds for Lumen.
struct LumenMenuBarSettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        PanelRow(LumenStrings.menuBarTime) {
            PanelSwitch(isOn: $preferences.showsTimeInMenuBar)
        }
    }
}
