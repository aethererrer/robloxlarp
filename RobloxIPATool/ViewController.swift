import UIKit
import WebKit

class ViewController: UIViewController {

    private var webView: WKWebView!
    private var activityIndicator: UIActivityIndicatorView!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Roblox IPA Tool"
        view.backgroundColor = .systemBackground

        // Navigation buttons
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .refresh,
            target: self,
            action: #selector(refresh)
        )

        setupWebView()
        loadInterface()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        // Allow the webview to call back into Swift
        config.userContentController.add(self, name: "fetchRoblox")

        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.scrollView.bounces = false
        view.addSubview(webView)

        activityIndicator = UIActivityIndicatorView(style: .large)
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.hidesWhenStopped = true
        view.addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    private func loadInterface() {
        let html = HTMLTemplate.page
        webView.loadHTMLString(html, baseURL: nil)
    }

    @objc private func refresh() {
        webView.evaluateJavaScript("fetchAll()") { _, _ in }
    }
}

// MARK: - WKScriptMessageHandler
// Handles fetch requests from the HTML page, proxying through Swift to avoid CORS
extension ViewController: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController,
                                didReceive message: WKScriptMessage) {
        guard message.name == "fetchRoblox",
              let body = message.body as? [String: String],
              let urlString = body["url"],
              let callbackId = body["id"],
              let url = URL(string: urlString) else { return }

        let task = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                if let data = data, let text = String(data: data, encoding: .utf8) {
                    // Escape for JS string
                    let escaped = text
                        .replacingOccurrences(of: "\\", with: "\\\\")
                        .replacingOccurrences(of: "`", with: "\\`")
                    self?.webView.evaluateJavaScript("nativeCallback('\(callbackId)', `\(escaped)`)") { _, _ in }
                } else {
                    self?.webView.evaluateJavaScript("nativeCallback('\(callbackId)', null)") { _, _ in }
                }
            }
        }
        task.resume()
    }
}
