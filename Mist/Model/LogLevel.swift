//
//  LogLevel.swift
//  Mist
//
//  Created by Nindi Gill on 11/2/2024.
//

import Foundation
import SwiftUI

enum LogLevel: String, Identifiable, CaseIterable {
    case info
    case warning
    case error

    var id: String {
        rawValue
    }

    var description: String {
        L10n.string(rawValue.capitalized)
    }

    var detailLevelDescription: String {
        switch self {
        case .info:
            L10n.string("Show all logs")
        case .warning:
            L10n.string("Show errors and warnings")
        case .error:
            L10n.string("Show errors only")
        }
    }

    var color: Color {
        switch self {
        case .info:
            .blue
        case .warning:
            .yellow
        case .error:
            .red
        }
    }
}
