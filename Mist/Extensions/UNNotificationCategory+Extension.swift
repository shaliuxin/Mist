//
//  UNNotificationCategory+Extension.swift
//  Mist
//
//  Created by Nindi Gill on 23/6/2022.
//

import UserNotifications

extension UNNotificationCategory {
    /// Mist Notification identifiers
    enum Identifier {
        /// Success Identifier
        static let success: String = L10n.string("Success")
        /// Failure Identifier
        static let failure: String = L10n.string("Failure")
    }
}
