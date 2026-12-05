//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@testable import ENGAGEHF
import FirebaseFirestore
import XCTest


final class MedicationIdentityTests: XCTestCase {
    func testRecommendationSelectionFollowsFirestoreDocumentAcrossSnapshots() throws {
        let collection = Firestore.firestore().collection("medicationRecommendations")
        let first = collection.document("first")
        let second = collection.document("second")

        func decode(title: String, reference: DocumentReference) throws -> MedicationDetails {
            let displayInformation: [String: Any] = [
                "title": title,
                "subtitle": "Class",
                "description": "",
                "type": "notStarted",
                "dosageInformation": ["currentSchedule": [], "targetSchedule": [], "unit": "mg"] as [String: Any]
            ]
            return try Firestore.Decoder()
                .decode(MedicationDetailsWrapper.self, from: ["displayInformation": displayInformation], in: reference)
                .medicationDetails
        }

        let initial = try decode(title: "Medication", reference: first)
        let renamed = try decode(title: "Updated name", reference: first)
        let sameTitle = try decode(title: "Medication", reference: second)
        XCTAssertEqual(initial.id, first.documentID)
        XCTAssertEqual(renamed.id, initial.id)
        XCTAssertEqual(sameTitle.id, second.documentID)
        XCTAssertNotEqual(sameTitle.id, initial.id)
    }
}
