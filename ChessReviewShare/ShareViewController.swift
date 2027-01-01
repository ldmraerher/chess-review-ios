import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private let cardView = UIView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let actionButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)

    private var extractedPayload: String?
    private var isTR: Bool {
        Locale.current.language.languageCode?.identifier == "tr"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        extractSharedContent()
    }

    private func setupUI() {
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)

        cardView.backgroundColor = UIColor(red: 0.14, green: 0.135, blue: 0.125, alpha: 1.0)
        cardView.layer.cornerRadius = 18
        cardView.layer.borderWidth = 1
        cardView.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        cardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cardView)

        titleLabel.text = isTR ? "ChessReview ile Analiz Et" : "Analyze with ChessReview"
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.text = isTR ? "Oyun verisi hazırlanıyor..." : "Preparing game data..."
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.75)
        subtitleLabel.font = .systemFont(ofSize: 13)
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 4
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        spinner.color = UIColor(red: 0.51, green: 0.71, blue: 0.30, alpha: 1.0)
        spinner.startAnimating()
        spinner.translatesAutoresizingMaskIntoConstraints = false

        var actCfg = UIButton.Configuration.filled()
        actCfg.title = isTR ? "ChessReview'da Aç" : "Open ChessReview"
        actCfg.baseBackgroundColor = UIColor(red: 0.51, green: 0.71, blue: 0.30, alpha: 1.0)
        actCfg.baseForegroundColor = .black
        actCfg.cornerStyle = .medium
        actionButton.configuration = actCfg
        actionButton.isHidden = true
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        actionButton.addTarget(self, action: #selector(onOpenTapped), for: .touchUpInside)

        var closeCfg = UIButton.Configuration.plain()
        closeCfg.title = isTR ? "Kapat" : "Close"
        closeCfg.baseForegroundColor = UIColor.white.withAlphaComponent(0.75)
        closeButton.configuration = closeCfg
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(onCloseTapped), for: .touchUpInside)

        cardView.addSubview(titleLabel)
        cardView.addSubview(subtitleLabel)
        cardView.addSubview(spinner)
        cardView.addSubview(actionButton)
        cardView.addSubview(closeButton)

        NSLayoutConstraint.activate([
            cardView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            titleLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),

            spinner.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            spinner.centerXAnchor.constraint(equalTo: cardView.centerXAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 12),
            subtitleLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            subtitleLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),

            actionButton.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 16),
            actionButton.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            actionButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            actionButton.heightAnchor.constraint(equalToConstant: 44),

            closeButton.topAnchor.constraint(equalTo: actionButton.bottomAnchor, constant: 6),
            closeButton.centerXAnchor.constraint(equalTo: cardView.centerXAnchor),
            closeButton.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14)
        ])
    }

    private func extractSharedContent() {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        var providers: [NSItemProvider] = []
        for item in items {
            if let list = item.attachments {
                providers.append(contentsOf: list)
            }
        }

        guard !providers.isEmpty else {
            showReadyFallback(message: isTR ? "Paylaşılan veri bulunamadı." : "No shared game data found.")
            return
        }

        let group = DispatchGroup()
        var foundURLs: [String] = []
        var foundTexts: [String] = []
        let lock = NSLock()

        for p in providers {
            if p.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                group.enter()
                p.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { obj, _ in
                    if let url = obj as? URL,
                       let data = try? Data(contentsOf: url),
                       let text = String(data: data, encoding: .utf8), !text.isEmpty {
                        lock.lock(); foundTexts.append(text); lock.unlock()
                    }
                    group.leave()
                }
            }
            if p.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                group.enter()
                p.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { obj, _ in
                    if let url = obj as? URL {
                        lock.lock(); foundURLs.append(url.absoluteString); lock.unlock()
                    } else if let str = obj as? String {
                        lock.lock(); foundURLs.append(str); lock.unlock()
                    }
                    group.leave()
                }
            }
            if p.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                group.enter()
                p.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { obj, _ in
                    if let str = obj as? String, !str.isEmpty {
                        lock.lock(); foundTexts.append(str); lock.unlock()
                    }
                    group.leave()
                }
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            let combined = (foundTexts + foundURLs)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")

            guard !combined.isEmpty else {
                self.showReadyFallback(message: self.isTR ? "Paylaşılan içerik okunamadı." : "Could not read shared content.")
                return
            }

            self.extractedPayload = combined
            self.persistPayload(combined)
            self.attemptOpenMainApp(payload: combined)
        }
    }

    private func sharedGroupIDs() -> [String] {
        var ids: [String] = []
        if let extId = Bundle.main.bundleIdentifier {
            let comps = extId.split(separator: ".").dropLast()
            if !comps.isEmpty {
                ids.append("group.\(comps.joined(separator: "."))")
            }
        }
        if !ids.contains("group.com.ldmraerher.chessreview") {
            ids.append("group.com.ldmraerher.chessreview")
        }
        return ids
    }

    private func persistPayload(_ payload: String) {
        for gid in sharedGroupIDs() {
            if let defaults = UserDefaults(suiteName: gid) {
                defaults.set(payload, forKey: "pendingSharePayload")
                defaults.synchronize()
            }
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) {
                let fileURL = container.appendingPathComponent("pending_share.txt")
                try? payload.write(to: fileURL, atomically: true, encoding: .utf8)
            }
        }
        UIPasteboard.general.string = payload
    }

    private func buildDeepLinkURL(payload: String) -> URL? {
        var comps = URLComponents()
        comps.scheme = "chessreview"
        comps.host = "import"
        if payload.count < 4000 {
            comps.queryItems = [URLQueryItem(name: "text", value: payload)]
        }
        return comps.url
    }

    private func openViaResponder(_ url: URL) -> Bool {
        let sel = sel_registerName("openURL:")
        var responder: UIResponder? = self
        while let current = responder {
            if current.responds(to: sel), current !== self {
                current.perform(sel, with: url)
                return true
            }
            responder = current.next
        }
        return false
    }

    private func attemptOpenMainApp(payload: String) {
        guard let targetURL = buildDeepLinkURL(payload: payload) else {
            showManualReady()
            return
        }

        _ = openViaResponder(targetURL)
        extensionContext?.open(targetURL) { [weak self] ok in
            DispatchQueue.main.async {
                if ok {
                    self?.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
                } else {
                    self?.showManualReady()
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
            guard let self, self.actionButton.isHidden else { return }
            self.showManualReady()
        }
    }

    private func showManualReady() {
        spinner.stopAnimating()
        spinner.isHidden = true
        actionButton.isHidden = false
        subtitleLabel.text = isTR
            ? "Oyun kaydedildi! ChessReview'a geçerek otomatik analiz başlatabilirsin."
            : "Game saved! Open ChessReview to start analysis automatically."
    }

    private func showReadyFallback(message: String) {
        spinner.stopAnimating()
        spinner.isHidden = true
        subtitleLabel.text = message
    }

    @objc private func onOpenTapped() {
        if let payload = extractedPayload {
            persistPayload(payload)
            if let url = buildDeepLinkURL(payload: payload) {
                _ = openViaResponder(url)
            }
        }
        extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }

    @objc private func onCloseTapped() {
        extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }
}
