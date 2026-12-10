//
//  AtlasWebView.swift
//  Kishi-Teishi
//
//  SwiftUI wrapper for Human Atlas 3D Viewer with two-way JS bridge
//

import SwiftUI
import WebKit

struct AtlasSelectedPart: Hashable, Identifiable {
    var id: String { name }
    let name: String
    let system: String
}

struct AtlasWebView: UIViewRepresentable {
    var targetMuscle: String? = nil
    var onPartSelected: ((AtlasSelectedPart) -> Void)?
    var onLoadingProgress: ((Int) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()

        // Register custom scheme handler
        let schemeHandler = AtlasURLSchemeHandler()
        config.setURLSchemeHandler(schemeHandler, forURLScheme: "atlas")

        // Enable WebGL / inline playback
        config.allowsInlineMediaPlayback = true
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        // User Content Controller for message handling & bridge injection
        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "acuBridge")

        // Bridge script injected at document end
        let bridgeJS = """
        (function() {
            console.log('[AcuBridge] Injected bridge script.');
            
            // Observe DOM changes for structure selection
            let lastSelected = '';
            const observer = new MutationObserver(function() {
                const titleEl = document.querySelector('.structure-title');
                const systemEl = document.querySelector('.detail-header .eyebrow');
                if (titleEl && titleEl.textContent && titleEl.textContent !== lastSelected) {
                    lastSelected = titleEl.textContent;
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.acuBridge) {
                        window.webkit.messageHandlers.acuBridge.postMessage({
                            type: 'PART_SELECTED',
                            name: titleEl.textContent.trim(),
                            system: systemEl ? systemEl.textContent.trim() : ''
                        });
                    }
                }
            });
            
            // Start observing once body is available
            const initObserver = () => {
                if (document.body) {
                    observer.observe(document.body, { childList: true, subtree: true, characterData: true });
                } else {
                    setTimeout(initObserver, 100);
                }
            };
            initObserver();

            // Bridge API for Swift -> JS commands
            window.AcuBridge = {
                clickSearch: function() {
                    const searchBtn = document.querySelector('button[aria-label*="検索"], button[aria-label="Search anatomy"]');
                    if (searchBtn) searchBtn.click();
                },
                clickLayers: function() {
                    const layersBtn = document.querySelector('button[aria-label*="系統"], button[aria-label="Open system layers"]');
                    if (layersBtn) layersBtn.click();
                },
                resetView: function() {
                    const resetBtn = document.querySelector('button[aria-label*="リセット"], button[aria-label="Reset"]');
                    if (resetBtn) resetBtn.click();
                }
            };
        })();
        """

        let userScript = WKUserScript(source: bridgeJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        userContentController.addUserScript(userScript)

        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        // 全身アトラス(外部のビューア)は文字が9〜12pxと小さいため、ページ全体を拡大して表示する
        webView.pageZoom = 1.2
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor.systemBackground
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false

        // Load atlas://localhost/index.html with target query if present
        var urlString = "atlas://localhost/index.html"
        if let target = targetMuscle, !target.isEmpty {
            if let encoded = target.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                urlString += "?select=\(encoded)"
            }
        }
        if let url = URL(string: urlString) {
            let request = URLRequest(url: url)
            webView.load(request)
        }

        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: AtlasWebView
        weak var webView: WKWebView?

        init(_ parent: AtlasWebView) {
            self.parent = parent
        }

        /// 描画の処理(WebContent プロセス)が落ちたら読み直す(何もしないと白いままになる)
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.reload()
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "acuBridge",
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String else {
                return
            }

            if type == "PART_SELECTED" {
                let name = body["name"] as? String ?? ""
                let system = body["system"] as? String ?? ""
                DispatchQueue.main.async {
                    self.parent.onPartSelected?(AtlasSelectedPart(name: name, system: system))
                }
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            print("[AtlasWebView] Navigation failed: \(error.localizedDescription)")
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            print("[AtlasWebView] Navigation finished successfully.")
            if let target = parent.targetMuscle, !target.isEmpty {
                let js = "if (window.selectMuscleByName) { window.selectMuscleByName('\(target)'); }"
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    webView.evaluateJavaScript(js, completionHandler: nil)
                }
            }
        }
    }
}
