// swift-tools-version:5.9
import PackageDescription

// Sin dependencias externas. XiaoHealth = lógica pura (se puede probar sin interfaz).
// XiaoStatus = la app de barra de menús (SwiftUI, solo macOS).
let package = Package(
    name: "XiaoStatus",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "XiaoStatus", targets: ["XiaoStatus"])],
    targets: [
        .target(name: "XiaoHealth"),
        .executableTarget(name: "XiaoStatus", dependencies: ["XiaoHealth"]),
        .testTarget(name: "XiaoHealthTests", dependencies: ["XiaoHealth"]),
    ]
)
