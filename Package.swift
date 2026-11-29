// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Prism",
    platforms: [.macOS(.v14)],
    targets: [
        // The shell: everything a tool needs, and nothing any particular tool knows.
        .target(name: "PrismKit"),

        // One module per tool. A tool only exposes the type that conforms to `Tool`; the rest stays internal to it,
        // so two tools cannot reach into each other by accident.
        .target(name: "LumenTool", dependencies: ["PrismKit"]),
        .target(name: "VitalsTool", dependencies: ["PrismKit"]),
        .target(name: "PortalTool", dependencies: ["PrismKit"]),
        .target(name: "RecallTool", dependencies: ["PrismKit"]),

        .executableTarget(
            name: "Prism",
            dependencies: ["PrismKit", "LumenTool", "VitalsTool", "PortalTool", "RecallTool"]
        ),
        .testTarget(
            name: "PrismTests",
            dependencies: ["Prism", "PrismKit", "LumenTool", "VitalsTool", "PortalTool", "RecallTool"]
        ),
    ]
)
