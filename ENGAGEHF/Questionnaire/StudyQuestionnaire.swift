//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import FHIRModelsExtensions
import Foundation
import GroveQuestionnaireFHIR
import GroveQuestionnaireUI
import ModelsR4


struct StudyQuestionnaire {
    typealias Answer = QuestionnaireResponses.Response.Value
    typealias ConversionError = GroveQuestionnaire.Questionnaire.ConversionError

    /// Firestore document identified by the study backend’s KCCQ questionnaire reference.
    static let symptomSurveyID = "0"

    let questionnaire: GroveQuestionnaire.Questionnaire
    private let source: ModelsR4.Questionnaire

    init(_ source: ModelsR4.Questionnaire, timeZone: TimeZone) throws {
        self.source = source
        var presentation = source
        // Some study forms give a group and its gating question the same linkId.
        // Conditions refer to the question. Only the presentation group needs a distinct id.
        if source.version == nil {
            presentation.item = source.item?.map(Self.presentationItem)
        }
        questionnaire = try .init(presentation, clock: .live(in: timeZone))
    }

    private static func presentationItem(_ source: QuestionnaireItem) -> QuestionnaireItem {
        var item = source
        item.item = source.item?.map(presentationItem)
        if item.type.value == .group, let id = item.linkId.value?.string, item.item?.contains(where: { $0.linkId == source.linkId }) == true {
            item.linkId = (id + ".group").asFHIRStringPrimitive()
        }
        return item
    }

    // Unversioned study forms use the original R4 canonical and answer options, including their coding ids.
    private static func responseItem(_ item: QuestionnaireItem, calendar: Calendar, answer: (String) -> Answer) throws -> QuestionnaireResponseItem? {
        guard let id = item.linkId.value?.string, item.type.value != .display else {
            return nil
        }
        if item.type.value == .group {
            let children = try (item.item ?? []).compactMap { try responseItem($0, calendar: calendar, answer: answer) }
            return children.isEmpty ? nil : QuestionnaireResponseItem(item: children, linkId: item.linkId, text: item.text)
        }
        let values = try answerValues(for: item, answer: answer(id), calendar: calendar)
        guard !values.isEmpty else {
            return nil
        }
        return QuestionnaireResponseItem(answer: values.map { .init(value: $0) }, linkId: item.linkId, text: item.text)
    }

    private static func answerValues(
        for item: QuestionnaireItem,
        answer: Answer,
        calendar: Calendar
    ) throws -> [QuestionnaireResponseItemAnswer.ValueX] {
        let question = item.text?.value?.string ?? item.linkId.value?.string ?? ""
        func failure(_ message: String) -> ConversionError {
            ConversionError.other(message)
        }
        switch (item.type.value, answer) {
        case (_, .none):
            return []
        case (.boolean, .bool(let value)):
            return [.boolean(value.asPrimitive())]
        case (.decimal, .number(let value)):
            return [.decimal(try value.asFHIRDecimalPrimitiveSafe())]
        case (.integer, .number(let value)):
            guard let integer = Int32(exactly: value) else {
                throw failure(String(localized: "Enter a whole number for “\(question)”.", comment: "Questionnaire submission error"))
            }
            return [.integer(FHIRPrimitive(FHIRInteger(integer)))]
        case (.string, .string(let value)), (.text, .string(let value)):
            return [.string(value.asFHIRStringPrimitive())]
        case (.date, .date(let parts)), (.dateTime, .date(let parts)):
            guard let date = calendar.date(from: parts) else {
                throw failure(String(localized: "The date for “\(question)” is not valid.", comment: "Questionnaire submission error"))
            }
            return [try dateValue(date, includesTime: item.type.value == .dateTime, calendar: calendar)]
        case (.choice, .choice(let response)):
            return try choiceAnswers(for: item, selected: response.selectedOptions)
        default:
            throw failure(String(localized: "The answer for “\(question)” cannot be submitted.", comment: "Questionnaire submission error"))
        }
    }

    private static func dateValue(_ date: Date, includesTime: Bool, calendar: Calendar) throws -> QuestionnaireResponseItemAnswer.ValueX {
        if includesTime {
            return .dateTime(try FHIRPrimitive(DateTime(date: date, timeZone: calendar.timeZone.fixedOffset(at: date))))
        }
        return .date(try FHIRPrimitive(FHIRDate(date: date, timeZone: calendar.timeZone)))
    }

    private static func choiceAnswers(for item: QuestionnaireItem, selected: Set<String>) throws -> [QuestionnaireResponseItemAnswer.ValueX] {
        let values = (item.answerOption ?? []).compactMap { option -> QuestionnaireResponseItemAnswer.ValueX? in
            guard case .coding(let coding) = option.value, let code = coding.code?.value?.string else {
                return nil
            }
            let id = coding.system?.value?.url.absoluteString
            return selected.contains(id.map { "\($0)|\(code)" } ?? code) ? .coding(coding) : nil
        }
        guard values.count == selected.count else {
            throw ConversionError.other(
                String(localized: "An answer does not match the questionnaire's options.", comment: "Questionnaire submission error")
            )
        }
        return values
    }

    func response(from responses: QuestionnaireResponses, locale: Locale, calendar: Calendar, timeZone: TimeZone) throws -> QuestionnaireResponse {
        let id = FHIRPrimitive(FHIRString(responses.id.uuidString.lowercased()))
        if source.version != nil {
            var response = try QuestionnaireResponse(responses, renderedIn: locale, authored: .now, authoredTimeZone: timeZone)
            response.id = id
            return response
        }
        var calendar = calendar
        calendar.timeZone = timeZone
        return try studyResponse(id: id, locale: locale, calendar: calendar) { responses.responses[$0].value }
    }

    private func studyResponse(
        id: FHIRPrimitive<FHIRString>,
        locale: Locale,
        calendar: Calendar,
        answer: (String) -> Answer
    ) throws -> QuestionnaireResponse {
        guard let url = source.url?.value?.url else {
            throw ConversionError.other(
                String(localized: "The questionnaire is missing its canonical URL.", comment: "Questionnaire submission error")
            )
        }
        let items = try (source.item ?? []).compactMap { item in
            try Self.responseItem(item, calendar: calendar, answer: answer)
        }
        let language = questionnaire.renderingLanguage(for: locale)
        let authored = Date.now
        return try QuestionnaireResponse(
            authored: FHIRPrimitive(DateTime(date: authored, timeZone: calendar.timeZone.fixedOffset(at: authored))),
            id: id,
            identifier: Identifier(system: source.url, value: id),
            item: items.isEmpty ? nil : items,
            language: language?.asFHIRStringPrimitive(),
            questionnaire: FHIRPrimitive(Canonical(stringLiteral: url.absoluteString)),
            status: FHIRPrimitive(.completed)
        )
    }
}
