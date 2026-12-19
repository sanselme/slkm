// swift-tools-version: 6.4

import PackageDescription

let settings: [SwiftSetting] = [
  .strictMemorySafety(),
  .enableUpcomingFeature("ExistentialAny"),
  .enableUpcomingFeature("InternalImportsByDefault"),
  .enableUpcomingFeature("MemberImportVisibility"),
  .enableExperimentalFeature("CImplementation"),
  .enableExperimentalFeature("Embedded"),
  .enableExperimentalFeature("Extern"),
  .enableExperimentalFeature("Lifetimes"),
  .treatWarning("StrictMemorySafety", as: .error),
]

let package = Package(
  name: "slkm",
  platforms: [.macOS(.v15)],
  products: [.library(name: "Hello", type: .static, targets: ["Hello"])],
  targets: [
    .target(
      name: "Hello",
      dependencies: [.target(name: "Kernel")],
      swiftSettings: settings,
    ),
    .target(
      name: "Kernel",
      dependencies: [.target(name: "Linux")],
      swiftSettings: settings,
    ),
    .systemLibrary(name: "Linux"),
  ],
  swiftLanguageModes: [.v6],
)
