//
//  AtlasQuizWebView.swift
//  Kishi-Teishi
//
//  SwiftUI wrapper for the 3D Landmark Quiz WebGL viewer
//

import SwiftUI
import WebKit

struct AtlasQuizWebView: UIViewRepresentable {
    let question: LandmarkQuestion
    let selectedID: String?
    let quizState: QuizState
    let onSelectLandmark: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()

        // Register custom scheme handler
        let schemeHandler = AtlasURLSchemeHandler()
        config.setURLSchemeHandler(schemeHandler, forURLScheme: "atlas")

        config.allowsInlineMediaPlayback = true
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "acuBridge")
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor.systemBackground
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false

        if let url = URL(string: "atlas://localhost/quiz.html") {
            let request = URLRequest(url: url)
            webView.load(request)
        }

        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.update(question: question, selectedID: selectedID, quizState: quizState)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: AtlasQuizWebView
        weak var webView: WKWebView?
        private var isLoaded = false
        private var lastQuestionPrompt = ""
        private var lastState: QuizState = .answering

        init(_ parent: AtlasQuizWebView) {
            self.parent = parent
        }

        /// 描画の処理(WebContent プロセス)が落ちたら読み直す(何もしないと白いままになる)
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            isLoaded = false   // 読み直し後の didFinish で、いまの問題を送り直す
            webView.reload()
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "acuBridge",
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String else {
                return
            }

            if type == "LANDMARK_SELECTED", let landmarkId = body["landmarkId"] as? String {
                DispatchQueue.main.async {
                    self.parent.onSelectLandmark(landmarkId)
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoaded = true
            syncQuestion(question: parent.question, selectedID: parent.selectedID, quizState: parent.quizState)
        }

        func update(question: LandmarkQuestion, selectedID: String?, quizState: QuizState) {
            guard isLoaded else { return }

            if question.prompt != lastQuestionPrompt {
                lastQuestionPrompt = question.prompt
                lastState = quizState
                syncQuestion(question: question, selectedID: selectedID, quizState: quizState)
            } else if quizState != lastState {
                lastState = quizState
                let isCorrect = quizState == .correct
                let sel = selectedID ?? ""
                let js = "window.showAnswer('\(sel)', '\(question.correctID)', \(isCorrect));"
                webView?.evaluateJavaScript(js, completionHandler: nil)
            }
        }

        private func syncQuestion(question: LandmarkQuestion, selectedID: String?, quizState: QuizState) {
            let landmarksArray = question.landmarks.map { ["id": $0.id, "name": $0.name] }
            guard let jsonData = try? JSONSerialization.data(withJSONObject: landmarksArray),
                  let jsonString = String(data: jsonData, encoding: .utf8) else {
                return
            }

            // Decide initial camera view based on landmarks
            let isPosterior = question.landmarks.first(where: { $0.id == question.correctID })?.subtitle.contains("後面") == true ||
                question.landmarks.contains { $0.id == "supraspinous" || $0.id == "infraspinous" || $0.id == "lateral-border" }
            let defaultView = isPosterior ? "back" : "front"
            let boneGroup = question.boneGroup

            let js = "window.setQuestion(\(jsonString), '\(question.correctID)', '\(defaultView)', '\(boneGroup)');"
            webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }
}
