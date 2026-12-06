//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import GroveViews
import SwiftUI
import WebKit


@MainActor
@Observable
final class VideoPlayback: NSObject, WKNavigationDelegate {
    let selection: NavigationManager.VideoSelection
    let webView = WKWebView()
#if DEBUG
    let accessibilityID = "EducationPlayer-" + UUID().uuidString
#endif
    var viewState: ViewState = .processing

    private let request: URLRequest
    private var retries = 0
    private var retry: Task<Void, Never>?

    init(selection: NavigationManager.VideoSelection) {
        self.selection = selection
        let url = URL(string: "https://youtube.com/embed")!.appending(component: selection.video.youtubeId)
        var request = URLRequest(url: url)
        request.setValue("http://localhost", forHTTPHeaderField: "Referer")
        self.request = request
        super.init()
        webView.navigationDelegate = self
        webView.load(request)
    }

    func stop() {
        retry?.cancel()
        webView.navigationDelegate = nil
        webView.pauseAllMediaPlayback(completionHandler: nil)
        webView.stopLoading()
        webView.removeFromSuperview()
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation) {
        viewState = .processing
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation) {
        retry?.cancel()
        retries = 0
        viewState = .idle
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation, withError error: any Error) {
        handle(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation, withError error: any Error) {
        handle(error)
    }

    private func handle(_ error: any Error) {
        guard (error as? URLError)?.code != .cancelled else {
            return
        }
        retry?.cancel()
        guard retries < 3 else {
            viewState = .error(AnyLocalizedError(error: error, defaultErrorDescription: String(localized: "defaultLoadingError")))
            return
        }
        retries += 1
        viewState = .processing
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, let self, webView.navigationDelegate === self else {
                return
            }
            webView.load(request)
        }
    }
}


struct WebView: UIViewRepresentable {
    let playback: VideoPlayback

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        playback.webView.frame = host.bounds
        playback.webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(playback.webView)
        return host
    }

    func updateUIView(_ host: UIView, context: Context) {}
}
