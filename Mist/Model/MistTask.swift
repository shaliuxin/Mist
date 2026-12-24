//
//  MistTask.swift
//  Mist
//
//  Created by Nindi Gill on 17/6/2022.
//

import Foundation

struct MistTask: Identifiable {
    let id: UUID = .init()
    let type: MistTaskType
    var state: MistTaskState = .pending
    let description: String
    var downloadSize: UInt64?
    let operation: @Sendable () async throws -> Void

    var currentDescription: String {
        let verb: String = type.description
        let target: String = L10n.string(description)

        switch state {
        case .pending:
            return L10n.string("Pending: %@ %@", verb, target)
        case .inProgress:
            return L10n.string("In Progress: %@ %@...", verb, target)
        case .complete:
            return L10n.string("Complete: %@ %@", verb, target)
        case .error:
            return L10n.string("Error: %@ %@...", verb, target)
        }
    }
}

extension MistTask: Equatable {
    static func == (lhs: MistTask, rhs: MistTask) -> Bool {
        lhs.id == rhs.id
    }
}

extension MistTask: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
