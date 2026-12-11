// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "rose_shell",
  platforms: [.macOS("12.0")],
  products: [.library(name: "rose-shell", targets: ["rose_shell"])],
  dependencies: [.package(name: "FlutterFramework", path: "../FlutterFramework")],
  targets: [
    .target(
      name: "rose_shell",
      dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")])
  ]
)
