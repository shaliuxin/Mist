//
//  InstallerCreator.swift
//  Mist
//
//  Created by Nindi Gill on 21/6/2022.
//

import Foundation
import SecureXPC

/// Helper Struct used to create macOS Installers.
enum InstallerCreator {
    /// Creates a recently downloaded macOS Installer.
    ///
    /// - Parameters:
    ///   - installer:      The selected macOS Installer that was downloaded.
    ///   - mountPoint:     The URL of the directory mount point.
    ///   - cacheDirectory: The cache directory storing all macOS Installer components.
    ///
    /// - Throws: A `MistError` if the downloaded macOS Installer fails to generate.
    static func create(_ installer: Installer, mountPoint: URL, cacheDirectory: String) async throws {
        let installerCacheDirectoryURL = URL(fileURLWithPath: cacheDirectory).appendingPathComponent(installer.id)
        let packageURL: URL

        if installer.sierraOrOlder {
            guard let package: Package = installer.packages.first else {
                throw MistError.invalidData
            }

            packageURL = URL(fileURLWithPath: "/Volumes/Install \(installer.name)").appendingPathComponent(package.filename.replacingOccurrences(of: ".dmg", with: ".pkg"))
        } else {
            if installer.containsInstallAssistantPackage {
                packageURL = installerCacheDirectoryURL.appendingPathComponent("InstallAssistant.pkg")
            } else if installer.containsInstallAssistantAutoPackage {
                packageURL = installerCacheDirectoryURL.appendingPathComponent("InstallAssistantAuto.pkg")
            } else {
                guard let url: URL = URL(string: installer.distributionURL) else {
                    throw MistError.invalidURL(installer.distributionURL)
                }

                packageURL = installerCacheDirectoryURL.appendingPathComponent(url.lastPathComponent)
            }
        }

        try await removeBundleSafely(installer.temporaryInstallerURL)

        let variables: [String: String] = ["CM_BUILD": "CM_BUILD"]
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion

        if
            installer.highSierraOrNewer, !installer.bigSurOrNewer,
            (osVersion.majorVersion > 15 || (osVersion.majorVersion == 15 && osVersion.minorVersion >= 6)) {
            // Use special method for macOS >= 15.6
            let installAssistantExpansionDirectory = installerCacheDirectoryURL.appendingPathComponent("InstallAssistantAuto")
            let payloadInstallerApp = installAssistantExpansionDirectory.appendingPathComponent("Payload/\(installer.applicationName).app")
            let sharedSupportDirectory = payloadInstallerApp.appendingPathComponent("Contents/SharedSupport")
            // File merges are performed directly by the app: the privileged helper is a separate
            // ad-hoc daemon and can be denied write access by TCC to user-mounted volumes.
            let commands: [(arguments: [String], runsLocally: Bool)] = [
                (["pkgutil", "--expand-full", packageURL.path, installAssistantExpansionDirectory.path], false),
                (["cp", installerCacheDirectoryURL.appendingPathComponent("AppleDiagnostics.chunklist").path, sharedSupportDirectory.path], false),
                (["cp", installerCacheDirectoryURL.appendingPathComponent("AppleDiagnostics.dmg").path, sharedSupportDirectory.path], false),
                (["cp", installerCacheDirectoryURL.appendingPathComponent("BaseSystem.chunklist").path, sharedSupportDirectory.path], false),
                (["cp", installerCacheDirectoryURL.appendingPathComponent("BaseSystem.dmg").path, sharedSupportDirectory.path], false),
                (["cp", installerCacheDirectoryURL.appendingPathComponent("InstallESDDmg.pkg").path, sharedSupportDirectory.appendingPathComponent("InstallESD.dmg").path], false),
                (["ditto", payloadInstallerApp.path, mountPoint.appendingPathComponent("Applications").appendingPathComponent("\(installer.applicationName).app").path], true),
                (["rm", "-r", installAssistantExpansionDirectory.path], false)
            ]

            for command in commands {
                let response: HelperToolCommandResponse = try await run(command.arguments, locally: command.runsLocally, environment: variables)

                guard response.terminationStatus == 0 else {
                    throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
                }
            }
        } else {
            // Use /usr/sbin/installer for macOS < 15.6
            let response: HelperToolCommandResponse = try await run(
                ["installer", "-pkg", packageURL.path, "-target", mountPoint.path],
                locally: false,
                environment: variables
            )

            guard response.terminationStatus == 0 else {
                throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
            }

            try await mergeInstalledApplication(for: installer, mountPoint: mountPoint, environment: variables)
        }
    }

    /// Merges the installer application components produced by `/usr/sbin/installer`.
    ///
    /// On macOS 27, `installer` places the base `Install ...app` bundle on the target volume and the
    /// `Contents/SharedSupport` component in a sibling directory (`/Volumes/<id>Applications/...`).
    /// macOS 27's App Management privacy protection (kTCCServiceSystemPolicyAppBundles) denies third-party
    /// processes any write inside the installer-created bundle, including `ditto` and `rm`.
    ///
    /// To stay compatible, the complete bundle is assembled in a fresh staging directory (which is not subject
    /// to the protection), the protected original is renamed away before removal, and the finished staged
    /// bundle is renamed into its final location. Renaming a bundle is permitted by the system policy.
    ///
    /// - Parameters:
    ///   - installer:   The selected macOS Installer that was downloaded.
    ///   - mountPoint:  The URL of the directory mount point.
    ///   - environment: Additional environment variables passed to spawned commands.
    ///
    /// - Throws: A `MistError` if the assembled installer fails verification.
    private static func mergeInstalledApplication(for installer: Installer, mountPoint: URL, environment: [String: String]) async throws {
        let fileManager: FileManager = .default
        let applicationsURL: URL = mountPoint.appendingPathComponent("Applications")
        let finalURL: URL = applicationsURL.appendingPathComponent("\(installer.applicationName).app")
        let siblingRootURL: URL = .init(fileURLWithPath: mountPoint.path + "Applications")
        let siblingURL: URL = siblingRootURL.appendingPathComponent("\(installer.applicationName).app")

        let hasInstalledApp: Bool = fileManager.fileExists(atPath: finalURL.path)
        let hasSiblingApp: Bool = fileManager.fileExists(atPath: siblingURL.path)

        guard hasInstalledApp || hasSiblingApp else {
            throw MistError.invalidData
        }

        if hasSiblingApp {
            let stagingURL: URL = applicationsURL.appendingPathComponent(".mist-staging-\(UUID().uuidString)")
            let primarySourceURL: URL = hasInstalledApp ? finalURL : siblingURL

            do {
                try await runChecked(["ditto", primarySourceURL.path, stagingURL.path], locally: true, environment: environment)

                if hasInstalledApp {
                    // Overlay the sibling component (eg. Contents/SharedSupport) onto the fresh staging copy.
                    try await runChecked(["ditto", siblingURL.path, stagingURL.path], locally: true, environment: environment)
                }

                if hasInstalledApp {
                    try await removeBundleSafely(finalURL)
                }

                try fileManager.moveItem(at: stagingURL, to: finalURL)
            } catch {
                try? fileManager.removeItem(at: stagingURL)
                throw error
            }

            // The sibling directory is owned by root, so let the privileged helper rename the bundle
            // to a non-bundle name before removing the directory.
            let payloadURL: URL = siblingRootURL.appendingPathComponent(".mist-sibling-payload-\(UUID().uuidString)")
            let response: HelperToolCommandResponse = try await run(["mv", siblingURL.path, payloadURL.path], locally: false, environment: environment)

            guard response.terminationStatus == 0 else {
                throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
            }
        }

        if fileManager.fileExists(atPath: siblingRootURL.path) {
            let client: XPCClient = .forMachService(named: .helperIdentifier)
            let request: HelperToolCommandRequest = .init(type: .remove, arguments: [siblingRootURL.path], environment: [:])
            let response: HelperToolCommandResponse = try await client.sendMessage(request, to: XPCRoute.commandRoute)

            guard response.terminationStatus == 0 else {
                throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
            }
        }
    }

    /// Removes an app bundle without triggering App Management denials on its contents.
    ///
    /// The bundle is first renamed to a non-bundle path in the same directory, then deleted by the helper.
    ///
    /// - Parameters:
    ///   - url: The URL of the app bundle to remove.
    ///
    /// - Throws: A `MistError` if the helper fails to delete the bundle.
    private static func removeBundleSafely(_ url: URL) async throws {
        let fileManager: FileManager = .default

        guard fileManager.fileExists(atPath: url.path) else {
            return
        }

        let renamedURL: URL = url.deletingLastPathComponent().appendingPathComponent(".mist-remove-\(UUID().uuidString)")
        var removalURL: URL = url

        if (try? fileManager.moveItem(at: url, to: renamedURL)) != nil {
            removalURL = renamedURL
        }

        let client: XPCClient = .forMachService(named: .helperIdentifier)
        let request: HelperToolCommandRequest = .init(type: .remove, arguments: [removalURL.path], environment: [:])
        let response: HelperToolCommandResponse = try await client.sendMessage(request, to: XPCRoute.commandRoute)

        guard response.terminationStatus == 0 else {
            throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
        }
    }

    /// Runs a command locally in the app process or remotely via the privileged helper.
    private static func run(_ arguments: [String], locally: Bool, environment: [String: String]) async throws -> HelperToolCommandResponse {
        if locally {
            return try await executeLocally(arguments, environment: environment)
        }

        let client: XPCClient = .forMachService(named: .helperIdentifier)
        let request: HelperToolCommandRequest = .init(type: .installer, arguments: arguments, environment: environment)
        return try await client.sendMessage(request, to: XPCRoute.commandRoute)
    }

    /// Runs a command and throws `MistError.invalidTerminationStatus` if it exits unsuccessfully.
    private static func runChecked(_ arguments: [String], locally: Bool, environment: [String: String]) async throws {
        let response: HelperToolCommandResponse = try await run(arguments, locally: locally, environment: environment)

        guard response.terminationStatus == 0 else {
            throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
        }
    }

    private static func executeLocally(_ arguments: [String], environment variables: [String: String]) async throws -> HelperToolCommandResponse {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let response: HelperToolCommandResponse = try ShellExecutor().execute(arguments, environment: variables)
                    continuation.resume(returning: response)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
