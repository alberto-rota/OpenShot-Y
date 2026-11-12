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
        )
    ],
    swiftLanguageModes: [.v5]
)
