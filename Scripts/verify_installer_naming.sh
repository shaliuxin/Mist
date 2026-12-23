#!/usr/bin/env bash

# Verifies the installer app naming and discovery logic in Mist/Model/Installer.swift
# without building the full app.
set -euo pipefail

cd "$(dirname "$0")/.."

harness_dir="$(mktemp -d)"
trap 'rm -rf "$harness_dir"' EXIT

cat > "$harness_dir/main.swift" <<'EOF'
import Foundation

func check(_ condition: Bool, _ message: String) {
    if !condition {
        print("FAIL: \(message)")
        exit(1)
    }
}

func makeInstaller(id: String = "TEST", version: String, build: String) -> Installer {
    Installer(
        id: id,
        version: version,
        build: build,
        date: "2026-01-01",
        distributionURL: "",
        distributionSize: 0,
        packages: [
            Package(url: "https://example.com/InstallAssistant.pkg", size: 1, integrityDataURL: nil, integrityDataSize: nil)
        ],
        boardIDs: [],
        deviceIDs: [],
        unsupportedModelIdentifiers: []
    )
}

func makeInstallerApp(at applicationsURL: URL, name: String) throws {
    let resourcesURL = applicationsURL.appendingPathComponent("\(name).app/Contents/Resources")
    try FileManager.default.createDirectory(at: resourcesURL, withIntermediateDirectories: true)
    FileManager.default.createFile(atPath: resourcesURL.appendingPathComponent("createinstallmedia").path, contents: Data())
}

let fileManager = FileManager.default

// macOS 27 Golden Gate: Apple names the bundle "Install macOS 27 Golden Gate.app".
let goldenGate = makeInstaller(version: "27.0", build: "26A428")
check(goldenGate.applicationName == "Install macOS 27 Golden Gate", "27.0 applicationName")
check(goldenGate.temporaryInstallerURL.path == "/Volumes/TEST/Applications/Install macOS 27 Golden Gate.app", "27.0 temporaryInstallerURL")

let goldenGateBeta = makeInstaller(version: "27.0", build: "26A123a")
check(goldenGateBeta.applicationName == "Install macOS 27 Golden Gate beta", "27.0 beta applicationName")

// Earlier releases keep the existing naming scheme.
check(makeInstaller(version: "26.0", build: "25A354").applicationName == "Install macOS Tahoe", "26.0 applicationName")
check(makeInstaller(version: "15.8", build: "24G100").applicationName == "Install macOS Sequoia", "15.8 applicationName")
check(makeInstaller(version: "10.15.7", build: "19H15").applicationName == "Install macOS Catalina", "10.15 applicationName")
check(makeInstaller(version: "10.13.6", build: "17G66").applicationName == "Install macOS High Sierra", "10.13 applicationName")

// Dynamic discovery: falls back to the actual .app bundle on the mounted volume.
let root = "/tmp/mist_discovery_test"
try? fileManager.removeItem(atPath: root)
let applicationsURL = URL(fileURLWithPath: root).appendingPathComponent("Applications")
try fileManager.createDirectory(at: applicationsURL, withIntermediateDirectories: true)

try makeInstallerApp(at: applicationsURL, name: "Install macOS 27 Golden Gate")

let discovered = makeInstaller(id: "../tmp/mist_discovery_test", version: "26.0", build: "25A354")
check(discovered.temporaryInstallerURL.lastPathComponent == "Install macOS 27 Golden Gate.app", "falls back to discovered app")

try makeInstallerApp(at: applicationsURL, name: "Install macOS Tahoe")
check(discovered.temporaryInstallerURL.lastPathComponent == "Install macOS Tahoe.app", "prefers expected app when present")

let empty = makeInstaller(id: "../tmp/mist_discovery_empty", version: "26.0", build: "25A354")
check(empty.temporaryInstallerURL.path.hasSuffix("Applications/Install macOS Tahoe.app"), "returns expected URL when nothing is mounted")

try? fileManager.removeItem(atPath: root)
print("ALL CHECKS PASSED")
EOF

swiftc \
    -o "$harness_dir/test" \
    Mist/Model/Installer.swift \
    Mist/Model/Package.swift \
    Mist/Model/Architecture.swift \
    Mist/Model/Hardware.swift \
    Mist/Extensions/UInt64+Extension.swift \
    Mist/Extensions/Double+Extension.swift \
    Mist/Extensions/String+Extension.swift \
    Mist/Extensions/URL+Extension.swift \
    "$harness_dir/main.swift"

"$harness_dir/test"
