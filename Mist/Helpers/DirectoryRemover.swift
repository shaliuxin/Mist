//
//  DirectoryRemover.swift
//  Mist
//
//  Created by Nindi Gill on 21/6/2022.
//

import Foundation
import SecureXPC

/// Helper struct to remove directories
enum DirectoryRemover {
    /// Remove the item at the provided URL.
    ///
    /// The removal is attempted locally first, as the logged-in user:
    /// - The privileged helper runs as root, and macOS denies root access to user-mounted
    ///   network volumes (eg. SMB shares), reporting "couldn't be removed because you don't
    ///   have permission to access it".
    /// - macOS 27's App Management protection denies modifications inside an existing app
    ///   bundle. Renaming the bundle to a non-bundle name is permitted, so app bundles are
    ///   staged aside before deletion.
    ///
    /// If local removal is not permitted (eg. root-owned installer content), the privileged
    /// helper is used as a fallback.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory or file to remove.
    ///
    /// - Throws: An `Error` if the item could not be removed.
    static func remove(_ url: URL) async throws {
        let fileManager: FileManager = .default

        guard fileManager.fileExists(atPath: url.path) else {
            return
        }

        var removalURL: URL = url

        if url.pathExtension.lowercased() == "app" {
            let stagedURL: URL = url.deletingLastPathComponent().appendingPathComponent(".mist-remove-\(UUID().uuidString)")

            do {
                try fileManager.moveItem(at: url, to: stagedURL)
                removalURL = stagedURL
            } catch {
                // Fall back to `mv` in the app process before attempting removal at the original path.
                if let response: HelperToolCommandResponse = try? ShellExecutor.shared.execute(["/bin/mv", url.path, stagedURL.path]),
                   response.terminationStatus == 0 {
                    removalURL = stagedURL
                }
            }
        }

        if removeLocally(removalURL, fileManager: fileManager) {
            return
        }

        let arguments: [String] = [removalURL.path]
        let client: XPCClient = .forMachService(named: .helperIdentifier)
        let request: HelperToolCommandRequest = .init(type: .remove, arguments: arguments, environment: [:])
        let response: HelperToolCommandResponse = try await client.sendMessage(request, to: XPCRoute.commandRoute)

        guard response.terminationStatus == 0 else {
            throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
        }
    }

    /// Removes an item in the app process, falling back to `/bin/rm -rf`.
    ///
    /// - Parameters:
    ///   - url:         The URL of the item to remove.
    ///   - fileManager: The file manager used for the first attempt.
    ///
    /// - Returns: `true` if the item no longer exists.
    private static func removeLocally(_ url: URL, fileManager: FileManager) -> Bool {
        if (try? fileManager.removeItem(at: url)) != nil, !fileManager.fileExists(atPath: url.path) {
            return true
        }

        // `rm -rf` also removes SMB AppleDouble metadata sidecars alongside the item.
        if let response: HelperToolCommandResponse = try? ShellExecutor.shared.execute(["/bin/rm", "-rf", url.path]),
           response.terminationStatus == 0,
           !fileManager.fileExists(atPath: url.path) {
            return true
        }

        return false
    }
}
