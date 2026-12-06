//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import XCTest


/// Reads the survey items and answers that the test compares.
@MainActor
private enum SurveyAnswers {
    struct Option {
        let identifier: String
        let label: String
    }


    /// The first option of every choice question, as the app identifies and labels it: `Choice:<system>|<code>` and
    /// `Option: <display>, Not Selected`. Questions that share an answer value set share the identifier, so the label tells them apart.
    static func firstOptions(in items: [[String: Any]]) -> [Option] {
        firstOptionCodings(in: items).values.compactMap { coding in
            guard let system = coding["system"], let code = coding["code"], let display = coding["display"] else {
                return nil
            }
            return Option(identifier: "Choice:\(system)|\(code)", label: "Option: \(display), Not Selected")
        }
    }

    /// The first options on screen that are not selected yet, read from one snapshot so that they belong to the same layout.
    static func unselected(_ firstOptions: [Option], in app: XCUIApplication) throws -> [Option] {
        let wanted = Set(firstOptions.map { "\($0.identifier)\n\($0.label)" })
        var found: [Option] = []
        func collect(_ node: any XCUIElementSnapshot) {
            if node.elementType == .button, wanted.contains("\(node.identifier)\n\(node.label)") {
                found.append(Option(identifier: node.identifier, label: node.label))
            }
            node.children.forEach(collect)
        }
        collect(try app.snapshot())
        return found
    }

    static func firstOptionCodings(in items: [[String: Any]]) -> [String: [String: String]] {
        items.reduce(into: [:]) { result, item in
            if let children = item["item"] as? [[String: Any]] {
                result.merge(firstOptionCodings(in: children)) { first, _ in first }
            }
            guard item["type"] as? String == "choice",
                  let linkId = item["linkId"] as? String,
                  let coding = (item["answerOption"] as? [[String: Any]])?.first?["valueCoding"] as? [String: Any] else {
                return
            }
            result[linkId] = coding.compactMapValues { $0 as? String }
        }
    }

    static func answeredCodings(in items: [[String: Any]]) -> [String: [String: String]] {
        items.reduce(into: [:]) { result, item in
            if let children = item["item"] as? [[String: Any]] {
                result.merge(answeredCodings(in: children)) { first, _ in first }
            }
            guard let linkId = item["linkId"] as? String,
                  let coding = (item["answer"] as? [[String: Any]])?.first?["valueCoding"] as? [String: Any] else {
                return
            }
            result[linkId] = coding.compactMapValues { $0 as? String }
        }
    }

    /// Converts a Firestore REST value into plain dictionaries, arrays and scalars.
    static func plain(_ value: Any) -> Any {
        guard let value = value as? [String: Any], let (kind, content) = value.first else {
            return value
        }
        switch kind {
        case "mapValue":
            let fields = (content as? [String: Any])?["fields"] as? [String: Any] ?? [:]
            return fields.mapValues { plain($0) }
        case "arrayValue":
            return ((content as? [String: Any])?["values"] as? [Any] ?? []).map { plain($0) }
        default:
            return content
        }
    }
}


/// Completes the deployed KCCQ symptom survey in the app and checks what the backend receives.
///
/// The test talks to the local Firebase emulator directly: it schedules a survey reminder for the test participant,
/// answers every question with its first option, and then reads the stored response and the computed symptom score.
/// The backend completes all of the participant's survey reminders when it scores the response. XCTest runs the classes
/// of a shard in alphabetical order, so this class runs after the others in its shard that expect a pending reminder.
@MainActor
final class SymptomSurveyUITests: XCTestCase {
    private enum Emulator {
        static let auth = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo"
        static let documents = "http://127.0.0.1:8080/v1/projects/demo-engage-hf/databases/(default)/documents/"
        static let surveyCanonical = "https://www.engage-hf.com/fhir/questionnaire/9528ccc2-d1be-4c4c-9c3c-19f78e51ec19"
    }


    func testSurveyResponseKeepsCanonicalLinkIdsAndCodings() async throws {
        continueAfterFailure = false
        // The app creates the test participant on its first launch with a test environment.
        let app = XCUIApplication()
        app.launchArguments = [
            "--assumeOnboardingComplete", "--useFirebaseEmulator", "--setupTestEnvironment", "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        addNotificatinosUIInterruptionMonitor()
        XCTAssertTrue(app.staticTexts["Home"].waitForExistence(timeout: 30))

        let participant = try await testParticipant()
        let previousResponses = try await documentIDs(in: "users/\(participant)/questionnaireResponses")
        let previousScores = try await documentIDs(in: "users/\(participant)/symptomScores")
        let questionnaire = try await document("questionnaires/0")
        let items = questionnaire["item"] as? [[String: Any]] ?? []
        try await scheduleSurveyReminder(for: participant)

        // The seeded data may already hold a survey reminder; any of them opens the same survey.
        let reminder = app.otherElements["Message Card - Symptom Questionnaire"].firstMatch
        XCTAssertTrue(reminder.waitForExistence(timeout: 30))
        reminder.tap()
        try answerAllQuestionsWithTheirFirstOption(in: app, firstOptions: SurveyAnswers.firstOptions(in: items))

        let response = try await waitForNewDocument(in: "users/\(participant)/questionnaireResponses", excluding: previousResponses)
        XCTAssertEqual(response["questionnaire"] as? String, Emulator.surveyCanonical)
        XCTAssertEqual(response["status"] as? String, "completed")

        let expected = SurveyAnswers.firstOptionCodings(in: items)
        let answered = SurveyAnswers.answeredCodings(in: response["item"] as? [[String: Any]] ?? [])
        XCTAssertEqual(expected.count, 13)
        XCTAssertEqual(answered.keys.sorted(), expected.keys.sorted())
        for (linkId, coding) in expected {
            XCTAssertEqual(answered[linkId], coding, linkId)
        }

        _ = try await waitForNewDocument(in: "users/\(participant)/symptomScores", excluding: previousScores)
    }


    private func answerAllQuestionsWithTheirFirstOption(in app: XCUIApplication, firstOptions: [SurveyAnswers.Option]) throws {
        let primary = app.buttons["PrimaryAction"]
        XCTAssertTrue(primary.waitForExistence(timeout: 30), "The survey did not open.")
        for _ in 0..<30 {
            guard primary.waitForExistence(timeout: 5) else {
                return
            }
            // Each option is looked up again before its tap, and XCUITest scrolls it into view: answering changes the layout.
            for _ in 0..<40 {
                guard let option = try SurveyAnswers.unselected(firstOptions, in: app).first else {
                    break
                }
                app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", option.identifier, option.label)).firstMatch.tap()
            }
            XCTAssertTrue(try SurveyAnswers.unselected(firstOptions, in: app).isEmpty, "A question could not be answered.")
            primary.tap()
        }
        XCTFail("The survey did not finish.")
    }


    // MARK: Emulator Access

    /// The app signs up the test participant shortly after its launch, so sign-in is retried until the account exists.
    private func testParticipant() async throws -> String {
        let body = ["email": "test@engage.stanford.edu", "password": "123456789", "returnSecureToken": true] as [String: Any]
        for _ in 0..<30 {
            if let participant = try await signIn(body) {
                return participant
            }
            try await Task.sleep(for: .seconds(1))
        }
        XCTFail("The test participant was not created.")
        throw CancellationError()
    }

    private func signIn(_ body: [String: Any]) async throws -> String? {
        var request = URLRequest(url: try XCTUnwrap(URL(string: Emulator.auth)))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            return nil
        }
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any])?["localId"] as? String
    }

    private func scheduleSurveyReminder(for participant: String) async throws {
        let fields: [String: Any] = [
            "creationDate": ["stringValue": ISO8601DateFormatter().string(from: .now)],
            "dueDate": ["nullValue": NSNull()],
            "completionDate": ["nullValue": NSNull()],
            "type": ["stringValue": "SymptomQuestionnaire"],
            "title": ["mapValue": ["fields": ["en": ["stringValue": "Symptom Questionnaire"]]]],
            "description": ["mapValue": ["fields": ["en": ["stringValue": "Complete your Symptom Survey for your care team."]]]],
            "action": ["stringValue": "questionnaires/0"],
            "isDismissible": ["booleanValue": false],
            "reference": ["nullValue": NSNull()]
        ]
        _ = try await request(Emulator.documents + "users/\(participant)/messages/\(UUID().uuidString)", method: "PATCH", body: ["fields": fields])
    }

    private func documentIDs(in collection: String) async throws -> Set<String> {
        let result = try await request(Emulator.documents + collection + "?pageSize=300")
        return Set((result["documents"] as? [[String: Any]] ?? []).compactMap { ($0["name"] as? String)?.components(separatedBy: "/").last })
    }

    private func document(_ path: String) async throws -> [String: Any] {
        let result = try await request(Emulator.documents + path)
        return SurveyAnswers.plain(["mapValue": ["fields": result["fields"] ?? [:]]]) as? [String: Any] ?? [:]
    }

    private func waitForNewDocument(in collection: String, excluding previous: Set<String>) async throws -> [String: Any] {
        for _ in 0..<60 {
            if let id = try await documentIDs(in: collection).subtracting(previous).first {
                return try await document("\(collection)/\(id)")
            }
            try await Task.sleep(for: .seconds(1))
        }
        XCTFail("No new document appeared in \(collection).")
        throw CancellationError()
    }

    private func request(_ url: String, method: String = "GET", body: [String: Any] = [:]) async throws -> [String: Any] {
        var request = URLRequest(url: try XCTUnwrap(URL(string: url)))
        request.httpMethod = method
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !body.isEmpty {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 200, url)
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }
}
