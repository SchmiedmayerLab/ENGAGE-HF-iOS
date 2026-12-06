//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@testable import ENGAGEHF
@testable import GroveQuestionnaire
import GroveQuestionnaireFHIR
import GroveQuestionnaireUI
import ModelsR4
import XCTest


final class StudyQuestionnaireTests: XCTestCase {
    private static func answerableItems(_ items: [QuestionnaireItem]) -> [QuestionnaireItem] {
        items.flatMap { item -> [QuestionnaireItem] in
            switch item.type.value {
            case .display: []
            case .group: answerableItems(item.item ?? [])
            default: [item]
            }
        }
    }

    private static func sampleAnswer(for item: QuestionnaireItem) throws -> StudyQuestionnaire.Answer {
        switch item.type.value {
        case .decimal:
            return .number(2.5)
        case .boolean:
            return .bool(true)
        case .date, .dateTime:
            return .date(DateComponents(year: 2025, month: 11, day: 14, hour: 10, minute: 45))
        case .choice:
            let option = try XCTUnwrap(item.answerOption?.last)
            guard case .coding(let coding) = option.value else {
                throw StudyQuestionnaire.ConversionError.other("Expected a coded study answer.")
            }
            let code = try XCTUnwrap(coding.code?.value?.string)
            let choice = DynamicChoiceQuestion("choice", "", choices: [Choice(code, "", system: coding.system?.value?.url)])
            return choice._storeAnswer(code)
        default:
            throw StudyQuestionnaire.ConversionError.other("Unexpected item type in study instrument.")
        }
    }

    private static func checkItems(_ originals: [QuestionnaireItem], against actual: [QuestionnaireResponseItem]) throws {
        let originals = originals.filter { $0.type.value != .display }
        XCTAssertEqual(actual.map(\.linkId), originals.map(\.linkId))
        for (item, response) in zip(originals, actual) {
            if item.type.value == .group {
                try checkItems(item.item ?? [], against: response.item ?? [])
                continue
            }
            let value = try XCTUnwrap(response.answer?.first?.value)
            switch (item.type.value, value) {
            case (.choice, .coding(let result)):
                guard case .coding(let expected) = item.answerOption?.last?.value else {
                    XCTFail("Missing original coding")
                    continue
                }
                XCTAssertEqual(result, expected)
            case (.dateTime, .dateTime(let date)):
                XCTAssertEqual(date.value?.time?.hour, 10)
                XCTAssertEqual(date.value?.time?.minute, 45)
            case (.date, .date(let date)):
                XCTAssertEqual(date.value?.year, 2025)
            case (.decimal, .decimal(let number)):
                XCTAssertEqual(number.value?.decimal, 2.5)
            case (.boolean, .boolean(let bool)):
                XCTAssertEqual(bool.value?.bool, true)
            default:
                XCTFail("Unexpected answer type for \(item.linkId)")
            }
        }
    }

    /// The forms the backend publishes, read from the checked-out backend so the tests follow its data without a copy.
    private func publishedForms() throws -> [String: ModelsR4.Questionnaire] {
        let fixture = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appending(path: "../ENGAGE-HF-Firebase/functions/data/questionnaires.json")
        return try JSONDecoder().decode([String: ModelsR4.Questionnaire].self, from: Data(contentsOf: fixture))
    }

    func testChangedCreatinineAnswerOmitsPreviouslyEnteredValue() throws {
        let sources = try publishedForms()
        let calendar = Calendar(identifier: .gregorian)
        let locale = Locale(identifier: "en-US")
        for name in ["registration_en_US", "dataUpdate_en_US", "postAppointment_en_US"] {
            let study = try StudyQuestionnaire(XCTUnwrap(sources[name]), timeZone: calendar.timeZone)
            let responses = QuestionnaireResponses(questionnaire: study.questionnaire)
            let value = try XCTUnwrap(study.questionnaire.sections.flatMap(\.tasks).first { $0.id == "lab.2160-0.value" })
            responses.responses["lab.2160-0.exists"] = .init(value: .bool(true))
            XCTAssertTrue(responses.shouldEnable(task: value), name)
            responses.responses[value.id] = .init(value: .number(2.5))
            let positive = try study.response(from: responses, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            let labGroup = try XCTUnwrap(positive.item?.first { $0.linkId.value?.string == "lab.2160-0.page1" })
            let lab = try XCTUnwrap(labGroup.item?.first { $0.linkId.value?.string == value.id })
            XCTAssertEqual(lab.answer?.first?.value, .decimal(FHIRPrimitive(FHIRDecimal(2.5))), name)

            responses.responses["lab.2160-0.exists"] = .init(value: .bool(false))
            XCTAssertFalse(responses.shouldEnable(task: value), name)
            // QuestionnaireSheet performs this step before invoking its completion handler.
            responses.purgeResponsesToDisabledTasks()
            let negative = try study.response(from: responses, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            XCTAssertFalse((negative.item ?? []).contains { $0.linkId.value?.string == "lab.2160-0.page1" }, name)
            let gate = try XCTUnwrap(negative.item?.first { $0.linkId.value?.string == "lab.2160-0.exists" }?.item?.first)
            XCTAssertEqual(gate.linkId.value?.string, "lab.2160-0.exists")
            XCTAssertEqual(gate.answer?.first?.value, .boolean(FHIRPrimitive(FHIRBool(false))), name)
        }
    }

    func testPublishedFormsKeepCanonicalHierarchyAndAnswers() throws {
        let sources = try publishedForms()
        XCTAssertEqual(Set(sources.keys), ["0", "registration_en_US", "dataUpdate_en_US", "postAppointment_en_US"])
        let calendar = Calendar(identifier: .gregorian)
        for (name, source) in sources {
            let study = try StudyQuestionnaire(source, timeZone: calendar.timeZone)
            let leaves = Self.answerableItems(source.item ?? [])
            let responses = QuestionnaireResponses(questionnaire: study.questionnaire)
            for item in leaves {
                let id = try XCTUnwrap(item.linkId.value?.string)
                responses.responses[id] = .init(value: try Self.sampleAnswer(for: item))
            }
            if name == "0" {
                XCTAssertEqual(leaves.count, 13)
            }
            let id = FHIRPrimitive(FHIRString(responses.id.uuidString.lowercased()))
            let result = try study.response(from: responses, locale: Locale(identifier: "en-US"), calendar: calendar, timeZone: calendar.timeZone)
            XCTAssertEqual(result.questionnaire?.value?.url.absoluteString, source.url?.value?.url.absoluteString)
            XCTAssertNil(result.questionnaire?.value?.version)
            XCTAssertEqual(result.id, id)
            XCTAssertEqual(result.identifier?.value, id)
            XCTAssertEqual(result.identifier?.system, source.url)
            XCTAssertEqual(result.language, source.language)
            XCTAssertEqual(result.status.value, .completed)
            try Self.checkItems(source.item ?? [], against: result.item ?? [])
        }
    }

    func testIntegerAndTextAnswersUseTheirFHIRTypes() throws {
        var source = ModelsR4.Questionnaire(status: FHIRPrimitive(.active))
        source.url = FHIRPrimitive(FHIRURI(try XCTUnwrap(URL(string: "https://example.org/fhir/questionnaire/unversioned"))))
        source.item = [
            QuestionnaireItem(linkId: "count", text: "How many times?", type: FHIRPrimitive(.integer)),
            QuestionnaireItem(linkId: "note", text: "Anything else?", type: FHIRPrimitive(.string))
        ]
        let calendar = Calendar(identifier: .gregorian)
        let study = try StudyQuestionnaire(source, timeZone: calendar.timeZone)
        let responses = QuestionnaireResponses(questionnaire: study.questionnaire)
        responses.responses["count"] = .init(value: .number(3))
        responses.responses["note"] = .init(value: .string("Feeling fine"))
        let result = try study.response(from: responses, locale: Locale(identifier: "en-US"), calendar: calendar, timeZone: calendar.timeZone)
        XCTAssertEqual(result.item?.first?.answer?.first?.value, .integer(FHIRPrimitive(FHIRInteger(3))))
        XCTAssertEqual(result.item?.last?.answer?.first?.value, .string("Feeling fine".asFHIRStringPrimitive()))

        responses.responses["count"] = .init(value: .number(2.5))
        XCTAssertThrowsError(
            try study.response(from: responses, locale: Locale(identifier: "en-US"), calendar: calendar, timeZone: calendar.timeZone)
        )
    }
}
