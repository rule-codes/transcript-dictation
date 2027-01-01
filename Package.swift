// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "transcript-dictation",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Transcript Dictation", targets: ["Transcript Dictation"]),
        .library(name: "Transcript Dictation Speech", targets: ["Transcript Dictation Speech"]),
    ],
    traits: [
        .trait(
            name: "Speech",
            description: "Transcript Dictation Speech: a recording heard on the device by the system's dictation, on Apple platforms"
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/transcript", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5646", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/sound", branch: "main", traits: ["File", "Path"]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Transcript Dictation",
            dependencies: [
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Sound", package: "sound"),
            ]
        ),
        .target(
            name: "Transcript Dictation AVF Audio",
            dependencies: [
                .target(name: "Transcript Dictation"),
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Sound", package: "sound"),
                .product(name: "Ownership", package: "ownership"),
            ]
        ),
        .target(
            name: "Transcript Dictation CoreMedia",
            dependencies: [
                .target(name: "Transcript Dictation"),
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Rational", package: "rational"),
            ]
        ),
        .target(
            name: "Transcript Dictation Speech",
            dependencies: [
                .target(name: "Transcript Dictation"),
                .target(name: "Transcript Dictation AVF Audio"),
                .target(name: "Transcript Dictation CoreMedia"),
                .product(name: "Transcript", package: "transcript", condition: .when(traits: ["Speech"])),
                .product(name: "Rational", package: "rational", condition: .when(traits: ["Speech"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Speech"])),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646", condition: .when(traits: ["Speech"])),
                .product(name: "Sound", package: "sound", condition: .when(traits: ["Speech"])),
                .product(name: "Sound AVFoundation", package: "sound", condition: .when(traits: ["Speech"])),
            ]
        ),
        .testTarget(
            name: "Transcript Dictation Tests",
            dependencies: [
                .target(name: "Transcript Dictation"),
                .target(name: "Transcript Dictation AVF Audio"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Sound", package: "sound"),
            ]
        ),
        .testTarget(
            name: "Transcript Dictation Speech Tests",
            dependencies: [
                .target(name: "Transcript Dictation Speech"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Speech"])),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646", condition: .when(traits: ["Speech"])),
                .product(name: "Sound", package: "sound"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Speech"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
