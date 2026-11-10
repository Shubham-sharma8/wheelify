// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Wheelify",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Wheelify", targets: ["Wheelify"])
    ],
    targets: [
        .executableTarget(
            name: "Wheelify",
            path: "Sources/Wheelify",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Combine"),
                .linkedFramework("Carbon"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("EventKit"),
                .linkedFramework("Security"),
                .linkedFramework("UserNotifications")
            ]
        ),
        .testTarget(
            name: "WheelifyTests",
            dependencies: ["Wheelify"],
            path: "Tests/WheelifyTests"
        )
    ]
)
