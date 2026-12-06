//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct TriggerNewMeasurementButton: View {
    @Binding var selection: GraphSelection
    @Binding var addingMeasurement: GraphSelection?

    var showsMenu = false

    @Environment(MessageManager.self) private var messages
    @Environment(NavigationManager.self) private var navigation

    private var surveyReminder: Message? {
        messages.messages.first {
            $0.action == .completeQuestionnaire(questionnaireId: StudyQuestionnaire.symptomSurveyID)
                && $0.completionDate == nil && messages.processingState(for: $0)?.isStillProcessing != true
        }
    }

    var body: some View {
        if showsMenu || selection == .symptoms {
            Menu {
                ForEach([GraphSelection.weight, .heartRate, .bloodPressure]) { type in
                    Button(type.fullName) {
                        selection = type
                        addingMeasurement = type
                    }
                }
                Button {
                    if let surveyReminder {
                        Task { await navigation.execute(surveyReminder.action) }
                    }
                } label: {
                    if surveyReminder != nil {
                        Text("Symptom Survey")
                    } else {
                        Text("No symptom survey due")
                    }
                }
                .accessibilityIdentifier("Symptom Survey")
                .disabled(surveyReminder == nil)
            } label: {
                Label("Add Measurement", systemImage: "plus")
            }
        } else {
            Button {
                addingMeasurement = selection
            } label: {
                Label("Add Measurement: \(selection.fullName)", systemImage: "plus")
            }
        }
    }
}
