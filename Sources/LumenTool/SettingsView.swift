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

/// The rows the Prism window's Menu Bar card adds for Lumen.
struct LumenMenuBarSettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        PanelRow(LumenStrings.menuBarTime) {
            PanelSwitch(isOn: $preferences.showsTimeInMenuBar)
        }
        PanelDivider.inCard
        PanelRow(LumenStrings.menuBarIcon) {
            LumenIconPopUp(selection: $preferences.iconStyle)
        }
    }
}

private struct LumenIconPopUp: View {
    @Binding var selection: LumenIcon
    @State private var hovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Menu {
            Picker("", selection: $selection) {
                ForEach(LumenIcon.allCases, id: \.self) { icon in
                    Label {
                        Text(LumenStrings.iconName(icon))
                    } icon: {
                        Image(nsImage: LumenGlyph.menuPreviewImage(icon: icon))
                    }
                    .labelStyle(.titleAndIcon)
                    .tag(icon)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 5) {
                LumenGlyphView(
                    icon: selection, isLit: true, color: Color(nsColor: Palette.ink), maximumWidth: 14, strokeWidth: 1.05
                )
                .frame(width: 14, height: 11)
                HStack(spacing: 3) {
                    Text(LumenStrings.iconName(selection))
                        .font(PanelFont.title)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color(nsColor: Palette.ink2))
                }
            }
            .foregroundStyle(Color(nsColor: Palette.ink))
            .padding(.leading, 9)
            .padding(.trailing, 7)
            .frame(height: 24)
            .background(Capsule().fill(Color(nsColor: hovered && isEnabled ? Palette.hover : Palette.chip)))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .opacity(isEnabled ? 1 : 0.4)
        .onHover { hovered = $0 }
        .accessibilityLabel(LumenStrings.menuBarIcon)
        .accessibilityValue(LumenStrings.iconName(selection))
    }
}
