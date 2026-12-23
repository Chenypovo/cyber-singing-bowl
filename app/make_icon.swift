// Renders icon.html in WebKit and writes the PNG given as the second argument.
import AppKit
import WebKit
final class Job: NSObject, WKNavigationDelegate {
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        Task { @MainActor in
            let s = try await w.callAsyncJavaScript("return await icon()", contentWorld: .page) as! String
            try Data(base64Encoded: String(s.split(separator: ",")[1]))!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
            exit(0)
        }
    }
}
let page = URL(fileURLWithPath: CommandLine.arguments[1]), job = Job()
let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 1024))
web.navigationDelegate = job
NSApplication.shared.setActivationPolicy(.prohibited)
web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline: .now() + 20) { fputs("icon render timed out\n", stderr); exit(1) }
NSApplication.shared.run()
