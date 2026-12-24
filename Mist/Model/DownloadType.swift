//
//  DownloadType.swift
//  Mist
//
//  Created by Nindi Gill on 13/6/2022.
//

enum DownloadType: String, CaseIterable, Identifiable {
    case firmware = "Firmware"
    case installer = "Installer"

    var id: String {
        rawValue
    }

    var description: String {
        rawValue
    }

    var localizedDescription: String {
        L10n.string(description)
    }

    var localizedPluralDescription: String {
        switch self {
        case .firmware:
            L10n.string("Firmwares")
        case .installer:
            L10n.string("Installers")
        }
    }
}
