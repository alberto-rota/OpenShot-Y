// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "OpenShot",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "OpenShot",
            path: "Sources/OpenShot",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AVKit"),
                .linkedFramework("CoreImage"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        // Login item that keeps the global shortcuts alive when "Stay in menu bar" is off.
        .executableTarget(
            name: "OpenShotHelper",
            path: "Sources/OpenShotHelper",
            linkerSettings: [.linkedFramework("AppKit"), .linkedFramework("Carbon")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
