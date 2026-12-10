//
//  AtlasURLSchemeHandler.swift
//  Kishi-Teishi
//
//  Custom URL scheme handler to serve Human Atlas static assets locally via atlas://localhost/
//

import Foundation
import WebKit
import UniformTypeIdentifiers

final class AtlasURLSchemeHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }

        var path = url.path
        if path.isEmpty || path == "/" {
            path = "/index.html"
        }

        // Remove leading slash
        let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let filename = (cleanPath as NSString).lastPathComponent
        let ext = (cleanPath as NSString).pathExtension
        let nameWithoutExt = (filename as NSString).deletingPathExtension

        // Try finding resource in main bundle
        var fileURL: URL?

        // 1. Check exact relative path in bundle
        fileURL = Bundle.main.url(forResource: cleanPath, withExtension: nil)

        // 2. Check inside AtlasWeb subfolder if preserved
        if fileURL == nil {
            fileURL = Bundle.main.url(forResource: "AtlasWeb/" + cleanPath, withExtension: nil)
        }

        // 3. Fallback: Check flat by filename & extension
        if fileURL == nil && !ext.isEmpty {
            fileURL = Bundle.main.url(forResource: nameWithoutExt, withExtension: ext)
        }

        // 4. Fallback: Search directly in bundle path by filename
        if fileURL == nil {
            let flatURL = Bundle.main.bundleURL.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: flatURL.path) {
                fileURL = flatURL
            }
        }
        if fileURL == nil {
            let direct = Bundle.main.bundleURL.appendingPathComponent(cleanPath)
            if FileManager.default.fileExists(atPath: direct.path) {
                fileURL = direct
            }
        }

        guard let targetURL = fileURL, let data = try? Data(contentsOf: targetURL) else {
            let errorResponse = HTTPURLResponse(
                url: url,
                statusCode: 404,
                httpVersion: "HTTP/1.1",
                headerFields: ["Access-Control-Allow-Origin": "*"]
            )!
            urlSchemeTask.didReceive(errorResponse)
            urlSchemeTask.didReceive("File not found: \(cleanPath)".data(using: .utf8)!)
            urlSchemeTask.didFinish()
            return
        }

        let mimeType = mimeType(forExtension: ext)
        var headers: [String: String] = [
            "Content-Type": mimeType,
            "Content-Length": "\(data.count)",
            "Access-Control-Allow-Origin": "*",
            "Cache-Control": "public, max-age=3600"
        ]

        if ext == "gz" {
            headers["Content-Type"] = "application/gzip"
        }

        let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: headers
        )!

        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        // Task stopped / cancelled
    }

    private func mimeType(forExtension ext: String) -> String {
        switch ext.lowercased() {
        case "html", "htm":
            return "text/html; charset=utf-8"
        case "js", "mjs":
            return "application/javascript; charset=utf-8"
        case "css":
            return "text/css; charset=utf-8"
        case "json":
            return "application/json; charset=utf-8"
        case "svg":
            return "image/svg+xml"
        case "png":
            return "image/png"
        case "jpg", "jpeg":
            return "image/jpeg"
        case "bin":
            return "application/octet-stream"
        case "gz":
            return "application/gzip"
        default:
            if let utType = UTType(filenameExtension: ext), let mime = utType.preferredMIMEType {
                return mime
            }
            return "application/octet-stream"
        }
    }
}
