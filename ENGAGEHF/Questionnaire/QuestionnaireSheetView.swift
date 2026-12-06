//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import FHIRQuestionnaires
import FirebaseFirestore
import Grove
import GroveQuestionnaireUI
import GroveViews
import struct ModelsR4.Questionnaire
import SwiftUI


struct QuestionnaireSheetView: View {
    // MARK: - Properties
    @Environment(ENGAGEHFStandard.self) private var standard
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone
    
    @State private var instrument: StudyQuestionnaire?
    @State private var viewState: ViewState = .idle
    
    private let questionnaireId: String
    
    // MARK: - View
    var body: some View {
        ZStack {
            if let instrument {
                QuestionnaireSheet(instrument.questionnaire, progress: .bar) { result in
                    guard case .completed(let responses) = result else {
                        dismiss()
                        return
                    }
#if DEBUG
                    if ProcessInfo.processInfo.isPreviewSimulator {
                        dismiss()
                        return
                    }
#endif
                    let response = try instrument.response(from: responses, locale: locale, calendar: calendar, timeZone: timeZone)
                    try await standard.add(response: response, for: questionnaireId)
                    dismiss()
                }
            } else {
                ProgressView("Questionnaire Loading")
                    .background(Color(.systemGroupedBackground))
            }
        }
            .task {
                do {
#if DEBUG
                    if ProcessInfo.processInfo.isPreviewSimulator || FeatureFlags.setupTestMessages {
                        instrument = try StudyQuestionnaire(.formExample, timeZone: timeZone)
                        return
                    }
#endif
                    let source = try await Firestore.questionnairesCollectionReference
                        .document(questionnaireId)
                        .getDocument(as: ModelsR4.Questionnaire.self)
                    instrument = try StudyQuestionnaire(source, timeZone: timeZone)
                } catch {
                    viewState = .error(AnyLocalizedError(error: error, defaultErrorDescription: String(localized: "Unable to load questionnaire.")))
                }
            }
            .viewStateAlert(state: $viewState)
    }
    
    
    init(questionnaireId: String) {
        self.questionnaireId = questionnaireId
    }
}


#Preview {
    struct QuestionnaireSheetViewPreviewWrapper: View {
        @State private var questionnaireId: String?
        
        
        var body: some View {
            Button(action: { questionnaireId = "0" }) {
                Text(verbatim: "Tap Here")
            }
                .buttonStyle(.borderedProminent)
                .sheet(item: $questionnaireId) { questionnaireId in
                    QuestionnaireSheetView(questionnaireId: questionnaireId)
                }
        }
    }
    
    return QuestionnaireSheetViewPreviewWrapper()
        .previewWith(standard: ENGAGEHFStandard()) {}
}
