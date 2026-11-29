import Foundation
import PrismKit
import Testing

/// Two tools sharing one defaults database must not be able to read or clobber each other's keys.
@MainActor
struct ToolSettingsTests {
    @Test func twoToolsWithTheSameKeyNameDoNotCollide() {
        let defaults = MemoryDefaults()
        let lumen = ToolSettings(tool: ToolID("lumen"), defaults: defaults)
        let disk = ToolSettings(tool: ToolID("disk"), defaults: defaults)

        lumen.setPlainInt(30, for: "threshold")
        disk.setPlainInt(90, for: "threshold")

        #expect(lumen.plainInt("threshold", default: 0) == 30)
        #expect(disk.plainInt("threshold", default: 0) == 90)
    }

    @Test func valuesSurviveANewInstance() {
        let defaults = MemoryDefaults()
        ToolSettings(tool: ToolID("disk"), defaults: defaults).set("Volumes/Backup", for: "volumePath")
        #expect(ToolSettings(tool: ToolID("disk"), defaults: defaults).string("volumePath", default: "/") == "Volumes/Backup")
    }

    @Test func aToolOnlySeesItsOwnKeys() {
        let defaults = MemoryDefaults()
        let lumen = ToolSettings(tool: ToolID("lumen"), defaults: defaults)
        let disk = ToolSettings(tool: ToolID("disk"), defaults: defaults)
        lumen.set(true, for: "showsTimeInMenuBar")
        disk.set(true, for: "showsFreeSpace")

        #expect(lumen.allKeys == ["showsTimeInMenuBar"])
        #expect(disk.allKeys == ["showsFreeSpace"])
    }
}
