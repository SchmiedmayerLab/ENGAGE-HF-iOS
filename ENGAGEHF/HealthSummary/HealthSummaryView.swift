//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import FirebaseAuth
import FirebaseFunctions
import GroveViews
import PDFKit
import SwiftUI


struct HealthSummaryView: View {
    private enum ShareState {
        case pdf
        case qrCode
    }
    
    private struct SharedSummary {
        let url: URL
        let code: String
        let expiresAt: Date

        init(_ data: Any, now: Date = .now) throws {
            guard let fields = data as? [String: Any],
                  let link = fields["url"] as? String, let url = URL(string: link),
                  let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme), url.host != nil,
                  let code = fields["code"] as? String, !code.isEmpty,
                  let timestamp = fields["expiresAt"] as? String,
                  let expiresAt = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(timestamp),
                  expiresAt > now, expiresAt.timeIntervalSince(now) < 600 else {
                throw URLError(.badServerResponse)
            }
            self.url = url
            self.code = code
            self.expiresAt = expiresAt
        }
    }

    @State private var healthSummaryDocument: PDFDocument?
    @State private var viewState: ViewState = .idle
    @State private var sharedSummary: SharedSummary?
    @State private var shareState: ShareState = .pdf

    var body: some View {
        VStack {
            Picker("Health Summary Share Mode", selection: $shareState) {
                Text("PDF").tag(ShareState.pdf)
                Text("QR Code").tag(ShareState.qrCode)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if shareState == .pdf {
                pdfView
            } else {
                qrCodeView
            }
        }
            .navigationTitle("Health Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                shareButton
            }
            .viewStateAlert(state: $viewState)
    }
    
    
    private var pdfView: some View {
        ZStack {
            if let healthSummaryDocument {
                PDFViewer(document: healthSummaryDocument)
            } else {
                ProgressView("Generating Health Summary")
            }
        }
        .task {
            await generateHealthSummary()
        }
    }
    
    private var qrCodeView: some View {
        ZStack {
            if let sharedSummary {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    QRCodeShareView(
                        url: sharedSummary.url.absoluteString,
                        code: sharedSummary.code,
                        timeRemaining: max(0, Int(ceil(sharedSummary.expiresAt.timeIntervalSince(context.date))))
                    )
                }
            } else {
                ProgressView("Generating QR Code")
            }
        }
        .task {
            await refreshSharedSummary()
        }
        .onDisappear { sharedSummary = nil }
    }
    
    private var shareButton: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            if let healthSummaryDocument, shareState == .pdf {
                ShareLink(
                    item: healthSummaryDocument,
                    preview: SharePreview("Health Summary", image: Image(.engagehfIcon))
                )
                .accessibilityLabel("Share Link")
            } else if let sharedSummary, shareState == .qrCode {
                ShareLink(
                    item: sharedSummary.url,
                    preview: SharePreview("Health Summary Link", image: Image(.engagehfIcon))
                )
                .accessibilityLabel("Share Link")
            }
        }
    }
    
    private func generateHealthSummary() async {
        do {
            guard let userId = Auth.auth().currentUser?.uid else {
                return
            }

            let exportHealthSummary = Functions.functions().httpsCallable("exportHealthSummary")
            let result = try await exportHealthSummary.call([ "userId": userId ] )
            
            let dataDictionary = result.data as? [String: Any]
            let content = dataDictionary?["content"] as? String
            
            guard let contentData = content.flatMap({ Data(base64Encoded: $0) }) else {
                return
            }
            
            self.healthSummaryDocument = PDFDocument(data: contentData)
        } catch {
            self.viewState = .error(
                AnyLocalizedError(
                    error: error,
                    defaultErrorDescription: String(localized: "Process timed out.")
                )
            )
        }
    }
    
    private func refreshSharedSummary() async {
        guard let userId = Auth.auth().currentUser?.uid else {
            return
        }
        let shareHealthSummary = Functions.functions().httpsCallable("shareHealthSummary")
        do {
            while !Task.isCancelled {
                let result = try await shareHealthSummary.call(["userId": userId])
                try Task.checkCancellation()
                let summary = try SharedSummary(result.data)
                sharedSummary = summary
                try await Task.sleep(for: .seconds(summary.expiresAt.timeIntervalSinceNow))
                try Task.checkCancellation()
                sharedSummary = nil
            }
        } catch {
            guard !Task.isCancelled else {
                return
            }
            viewState = .error(AnyLocalizedError(error: error, defaultErrorDescription: String(localized: "Process timed out.")))
        }
    }
}


#Preview {
    NavigationStack {
        HealthSummaryView()
    }
}
