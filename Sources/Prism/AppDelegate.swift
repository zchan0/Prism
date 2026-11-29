import AppKit
import LumenTool
import RecallTool
import PortalTool
import VitalsTool
import PrismKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var toolbox: ToolboxApp?

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let appearance = ProcessInfo.processInfo.environment["PRISM_APPEARANCE"] {
            NSApp.appearance = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua)
        }
        #endif

        let registrations = Self.registrations()
        let toolbox = ToolboxApp(
            registrations: registrations,
            shell: ShellSettings(registrations: registrations)
        )
        self.toolbox = toolbox
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        // A run with a debug hook never opens the window on its own: it would cover what a capture is about to take.
        let welcomes = !environment.keys.contains { $0.hasPrefix("PRISM_") }
        let lumen = registrations.first(where: { $0.id == LumenTool.id })?.tool as? LumenTool
        let recall = registrations.first(where: { $0.id == RecallTool.id })?.tool as? RecallTool
        let portal = registrations.first(where: { $0.id == PortalTool.id })?.tool as? PortalTool
        // Before launch, which starts the tools: Recall would otherwise watch the clipboard and read its history,
        // and Portal would set up the person's shortcuts. A packaged debug build reads the installed Prism's settings.
        let captures = ["PRISM_CAPTURE", "PRISM_CAPTURE_GENERAL", "PRISM_STATUS_CAPTURE"]
        if captures.contains(where: { environment[$0] != nil }) {
            lumen?.leaveLidAloneForDebug()
            if let recall {
                RecallDebug.showSamples(recall)
            }
            if let portal {
                PortalDebug.showSamples(portal)
            }
        }
        #else
        let welcomes = true
        #endif
        toolbox.launch(welcomes: welcomes)

        #if DEBUG
        if let start = environment["PRISM_START_LUMEN"], start == "1" || start == "lid", let lumen {
            lumen.startForDebug()
            if start == "lid" {
                lumen.keepAwakeWithLidClosedForDebug()
            }
        }
        if let directory = environment["PRISM_CAPTURE"] {
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                var ok = await toolbox.capture(to: directory)
                if let lumen {
                    lumen.showNotesForDebug(true)
                    ok = await toolbox.capturePanel(of: LumenTool.id, to: "\(directory)/popover-lumen-note.png") && ok
                    toolbox.hideQuickPanel()
                    ok = await toolbox.capturePage(of: LumenTool.id, to: "\(directory)/window-lumen-note.png") && ok
                    lumen.showNotesForDebug(false)
                }
                if let recall {
                    let window = RecallDebug.historyWindow(recall)
                    window.center()
                    ok = await DebugCapture.window(window, to: "\(directory)/recall-window.png") && ok
                    let picked = RecallDebug.filterImagesThroughMenu(recall) {
                        _ = DebugCapture.screen(around: window.frame, to: "\(directory)/recall-filter-menu.png")
                    }
                    print("filter menu: \(picked ? "opened, Images picked" : "did not open or pick")")
                    ok = await DebugCapture.window(window, to: "\(directory)/recall-window-images.png") && picked && ok
                    if let preview = RecallDebug.previewWindow(recall) {
                        ok = await DebugCapture.window(preview, to: "\(directory)/recall-preview.png") && ok
                    } else {
                        print("preview: not shown")
                        ok = false
                    }
                }
                exit(ok ? 0 : 1)
            }
        }
        if let path = environment["PRISM_CAPTURE_GENERAL"] {
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                exit(await toolbox.captureGeneralPage(to: path) ? 0 : 1)
            }
        }
        if let path = environment["PRISM_STATUS_CAPTURE"] {
            exit(DebugCapture.statusIcons(to: path) ? 0 : 1)
        }
        if environment["PRISM_DUMP"] == "1" {
            Task {
                try? await Task.sleep(for: .seconds(2))
                print(registrations.map { "\($0.id): \($0.tool.summary)" }.joined(separator: "\n"))
                exit(0)
            }
        }
        if let bundleID = environment["PRISM_PORTAL_SWITCH"] {
            Task {
                try? await Task.sleep(for: .seconds(3))
                PortalDebug.switchTo(bundleID: bundleID)
            }
        }
        #endif
    }

    /// Opening Prism while it runs, from Finder, Spotlight or Launchpad, opens the Prism window: with no Dock icon,
    /// that is the only thing opening it again can mean.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toolbox?.openWindow(nil)
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        toolbox?.terminate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// The one place that lists the tools. Adding one means adding a module and a line here.
    private static func registrations() -> [ToolRegistration] {
        [
            ToolRegistration(LumenTool(), defaultPlacement: .ownIcon),
            ToolRegistration(VitalsTool(), defaultPlacement: .ownIcon),
            ToolRegistration(PortalTool(), defaultPlacement: .hubOnly),
            ToolRegistration(RecallTool(), defaultPlacement: .hubOnly),
        ]
    }
}
