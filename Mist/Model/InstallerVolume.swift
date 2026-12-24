//
//  InstallerVolume.swift
//  Mist
//
//  Created by Nindi Gill on 13/6/2023.
//

import Foundation

struct InstallerVolume: Identifiable, Hashable {
    static let placeholder: InstallerVolume = .init(id: "placeholder", name: "No volume selected", path: "", capacity: 0)
    static let invalid: InstallerVolume = .init(id: "invalid", name: "No available volumes found", path: "", capacity: 0)

    var id: String
    var name: String
    var path: String
    var capacity: UInt64

    var localizedName: String {
        switch id {
        case "placeholder":
            L10n.string("No volume selected")
        case "invalid":
            L10n.string("No available volumes found")
        default:
            name
        }
    }
}
