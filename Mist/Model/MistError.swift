//
//  MistError.swift
//  Mist
//
//  Created by Nindi Gill on 17/6/2022.
//

import Foundation

enum MistError: Error, Equatable {
    case generalError(_ string: String)
    case chunklistValidationError(_ string: String)
    case fileSizeAttributesError(_ url: URL)
    case invalidData
    case invalidDestinationURL
    case invalidDownloadResumeData
    case invalidFileSize(invalid: UInt64, valid: UInt64)
    case invalidShasum(invalid: String, valid: String)
    case invalidTerminationStatus(status: Int32, output: String?, error: String?)
    case invalidURL(_ url: String)
    case maximumRetriesReached
    case missingDevicesKey
    case missingFileAttributes
    case outputStreamBufferError
    case outputStreamWriteError
    case userCancelled

    var description: String {
        switch self {
        case let .generalError(string):
            return string
        case let .chunklistValidationError(string):
            return L10n.string("Chunklist validation failed: %@", string)
        case let .fileSizeAttributesError(url):
            return L10n.string("Unble to retrieve file size from file '%@'", url.path)
        case .invalidData:
            return L10n.string("Invalid data")
        case .invalidDestinationURL:
            return L10n.string("Invalid destination URL")
        case .invalidDownloadResumeData:
            return L10n.string("Invalid download resume data")
        case let .invalidFileSize(invalid, valid):
            return L10n.string("Invalid File Size: '%@', should be: '%@'", "\(invalid)", "\(valid)")
        case let .invalidShasum(invalid, valid):
            return L10n.string("Invalid Shasum: '%@', should be: '%@'", invalid, valid)
        case let .invalidTerminationStatus(status, output, error):
            var string: String = L10n.string("Invalid Termination Status: %@", "\(status)")

            if
                let output: String = output,
                !output.isEmpty {
                string += "\n\n\(output)"
            }

            if
                let error: String = error,
                !error.isEmpty {
                string += "\n\n\(error)"
            }

            return string
        case let .invalidURL(url):
            return L10n.string("Invalid URL: '%@'", url)
        case .maximumRetriesReached:
            return L10n.string("Maximum number of retries reached")
        case .missingDevicesKey:
            return L10n.string("Missing 'devices' key")
        case .missingFileAttributes:
            return L10n.string("Missing file attributes")
        case .outputStreamBufferError:
            return L10n.string("Output Stream Buffer Error")
        case .outputStreamWriteError:
            return L10n.string("Output Stream Write Error")
        case .userCancelled:
            return L10n.string("User cancelled")
        }
    }
}
