// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "VBoard",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "VBoardCore", targets: ["VBoardCore"]),
        .executable(name: "VBoard", targets: ["VBoard"])
    ],
    targets: [
        .target(
            name: "VBoardCore",
            path: "Sources/VBoardCore"
        ),
        .executableTarget(
            name: "VBoard",
            dependencies: ["VBoardCore"],
            path: "Sources/VBoard",
            linkerSettings: [
                .linkedFramework("Cocoa"),
                .linkedFramework("Carbon"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "VBoardTests",
            dependencies: ["VBoardCore"],
            path: "Tests/VBoardTests"
        )
    ]
)
