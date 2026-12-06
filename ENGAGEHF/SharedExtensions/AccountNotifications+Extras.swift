//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import GroveAccount

extension AccountNotifications.Event {
    var newEnrolledAccountDetails: AccountDetails? {
        switch self {
        case let .didAssociate(details) where details.invitationCode != nil:
            return details
        case let .detailsChanged(before, after) where before.invitationCode == nil && after.invitationCode != nil:
            return after
        case .didAssociate, .detailsChanged, .willLogOut, .didDisassociate, .willDelete:
            return nil
        }
    }
    
    var accountDetails: AccountDetails? {
        switch self {
        case let .didAssociate(details), let .willLogOut(details):
            return details
        case let .detailsChanged(_, after):
            return after
        case .willDelete, .didDisassociate:
            return nil
        }
    }
}
