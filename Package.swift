// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "VolumeControl",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "VolumeControl", targets: ["VolumeControl"]),
    ],
    targets: [
        .target(
            name: "PrivateAPI",
            path: "Sources/PrivateAPI",
            publicHeadersPath: "include"
        ),
        .executableTarget(
            name: "VolumeControl",
            dependencies: ["PrivateAPI"],
            path: "Sources/VolumeControl",
            exclude: ["MediaKeyTap/LICENSE"],
            linkerSettings: [
                .unsafeFlags(["-F/System/Library/PrivateFrameworks", "-framework", "OSD"]),
                .linkedFramework("IOKit"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("CoreDisplay"),
            ]
        ),
    ],
    swiftLanguageVersions: [.v5]
)
