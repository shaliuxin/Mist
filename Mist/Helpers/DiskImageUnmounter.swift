//
//  DiskImageUnmounter.swift
//  Mist
//
//  Created by Nindi Gill on 21/6/2022.
//

import Foundation

/// Helper struct to unmount Disk Images.
enum DiskImageUnmounter {
    /// Unmount a Disk Image at the provided mount point.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory mount point.
    ///
    /// - Throws: A `MistError` if the command failed to execute.
    static func unmount(_ url: URL) async throws {
        let arguments: [String] = ["hdiutil", "detach", url.path, "-force"]
        let response: HelperToolCommandResponse = try ShellExecutor.shared.execute(arguments)

        guard response.terminationStatus == 0 else {
            throw MistError.invalidTerminationStatus(status: response.terminationStatus, output: response.standardOutput, error: response.standardError)
        }
    }

    /// Force detach a Disk Image that was attached from the provided image URL.
    ///
    /// Unmounting by mount point alone can miss a volume that was renamed after it was
    /// attached (eg. by `createinstallmedia`), leaving the image attached and causing
    /// `hdiutil convert` to fail with "Resource temporarily unavailable".
    ///
    /// - Parameters:
    ///   - url: The URL of the Disk Image to detach.
    ///
    /// - Throws: A `MistError` if the command failed to execute.
    static func unmountImage(at url: URL) async throws {
        let infoArguments: [String] = ["hdiutil", "info", "-plist"]
        let infoResponse: HelperToolCommandResponse = try ShellExecutor.shared.execute(infoArguments)

        guard infoResponse.terminationStatus == 0 else {
            throw MistError.invalidTerminationStatus(status: infoResponse.terminationStatus, output: infoResponse.standardOutput, error: infoResponse.standardError)
        }

        guard
            let output: String = infoResponse.standardOutput,
            let data: Data = output.data(using: .utf8),
            let plist: [String: Any] = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let images: [[String: Any]] = plist["images"] as? [[String: Any]] else {
            return
        }

        let standardizedPath: String = url.standardizedFileURL.resolvingSymlinksInPath().path

        for image in images {
            guard let imagePath: String = image["image-path"] as? String else {
                continue
            }

            let resolvedPath: String = URL(fileURLWithPath: imagePath).standardizedFileURL.resolvingSymlinksInPath().path

            guard resolvedPath == standardizedPath else {
                continue
            }

            guard
                let entities: [[String: Any]] = image["system-entities"] as? [[String: Any]],
                let device: String = entities.compactMap({ $0["dev-entry"] as? String }).first else {
                continue
            }

            let detachArguments: [String] = ["hdiutil", "detach", device, "-force"]
            let detachResponse: HelperToolCommandResponse = try ShellExecutor.shared.execute(detachArguments)

            guard detachResponse.terminationStatus == 0 else {
                throw MistError.invalidTerminationStatus(status: detachResponse.terminationStatus, output: detachResponse.standardOutput, error: detachResponse.standardError)
            }
        }
    }
}
