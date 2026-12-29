import AppKit

struct ReleaseVersion: Comparable {
    private let parts: [Int]

    init?(_ version: String) {
        let number = version.hasPrefix("v") ? version.dropFirst() : version[...]
        let fields = number.split(separator: ".", omittingEmptySubsequences: false)
        let values = fields.compactMap { field in
            field.isEmpty || !field.utf8.allSatisfy { (48...57).contains($0) } ? nil : Int(field)
        }
        guard (1...3).contains(fields.count), fields.count == values.count else { return nil }
        parts = values + Array(repeating: 0, count: 3 - values.count)
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.parts.lexicographicallyPrecedes(rhs.parts)
    }
}

enum Updates {
    private struct Release: Decodable {
        let tag_name: String
        let html_url: URL
    }

    static func available(after currentVersion: String) async throws -> (version: String, url: URL)? {
        let endpoint = URL(string: "https://api.github.com/repos/jmpanozzoz/wallpaper-plus/releases/latest")!
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let release = try JSONDecoder().decode(Release.self, from: data)
        guard let installed = ReleaseVersion(currentVersion),
              let published = ReleaseVersion(release.tag_name),
              release.html_url.scheme == "https", release.html_url.host == "github.com",
              release.html_url.path.hasPrefix("/jmpanozzoz/wallpaper-plus/releases/tag/") else {
            throw URLError(.cannotParseResponse)
        }
        return published > installed ? (String(release.tag_name.drop(while: { $0 == "v" })), release.html_url) : nil
    }
}

@MainActor
final class AboutWindow: NSWindowController {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    private let result = NSTextField(wrappingLabelWithString: "")
    private let checkButton = NSButton()
    private var updateURL: URL?

    init() {
        super.init(window: NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 310),
            styleMask: [.titled, .closable], backing: .buffered, defer: false
        ))
        guard let window, let content = window.contentView else { return }
        window.title = String(localized: "About Wallpaper+")
        window.isReleasedWhenClosed = false
        window.center()

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 64).isActive = true
        let title = NSTextField(labelWithString: "Wallpaper+")
        title.font = .systemFont(ofSize: 24, weight: .semibold)
        let versionLabel = NSTextField(labelWithString: String.localizedStringWithFormat(String(localized: "Version %@"), version))
        versionLabel.textColor = .secondaryLabelColor
        let author = NSTextField(labelWithString: "Juan Manuel Panozzo Zenere")
        let portfolio = NSButton(title: String(localized: "Open Portfolio"), target: self, action: #selector(openPortfolio))
        portfolio.toolTip = "juanpanozzo.dev"
        checkButton.title = String(localized: "Check for Updates")
        checkButton.target = self
        checkButton.action = #selector(checkOrOpenUpdate)
        result.alignment = .center
        result.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [icon, title, versionLabel, author, portfolio, checkButton, result])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 7
        stack.setCustomSpacing(13, after: versionLabel)
        stack.setCustomSpacing(12, after: portfolio)
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 17),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -12),
            result.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    @objc private func openPortfolio() {
        NSWorkspace.shared.open(URL(string: "https://juanpanozzo.dev")!)
    }

    @objc private func checkOrOpenUpdate() {
        if let updateURL {
            NSWorkspace.shared.open(updateURL)
            self.updateURL = nil
            checkButton.title = String(localized: "Check for Updates")
            return
        }
        checkButton.isEnabled = false
        result.stringValue = String(localized: "Checking for updates…")
        Task {
            defer { checkButton.isEnabled = true }
            do {
                if let update = try await Updates.available(after: version) {
                    updateURL = update.url
                    result.stringValue = String.localizedStringWithFormat(
                        String(localized: "Version %@ is available."), update.version
                    )
                    checkButton.title = String(localized: "View Release")
                } else {
                    result.stringValue = String(localized: "Wallpaper+ is up to date.")
                }
            } catch {
                result.stringValue = String(localized: "Could not check for updates. Try again later.")
            }
        }
    }
}
