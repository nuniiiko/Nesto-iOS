// swift-tools-version: 6.0

import PackageDescription

/// Nesto'nun ağ katmanı. Uygulamadan bağımsız bir Swift paketi olduğu için
/// tek başına derlenip test edilebilir (`swift test`).
///
/// Paket adı `Network` yerine `NestoNetwork` seçildi: Apple'ın `Network.framework`
/// modülüyle aynı adı taşımak, `import Network` satırını belirsizleştirir.
let package = Package(
    name: "NestoNetwork",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NestoNetwork", targets: ["NestoNetwork"])
    ],
    targets: [
        .target(name: "NestoNetwork"),
        .testTarget(name: "NestoNetworkTests", dependencies: ["NestoNetwork"])
    ],
    swiftLanguageModes: [.v6]
)
