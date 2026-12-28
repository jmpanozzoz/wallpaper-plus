import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private struct Source: Sendable {
        let folder: URL
        var original: URL?

        var image: URL { folder.appendingPathComponent("original") }

        func importImageIfNeeded() throws {
            guard let original, !FileManager.default.fileExists(atPath: image.path) else { return }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: original, to: image)
        }
    }

    private struct Screen {
        let native: NSScreen
        let display: Display
    }

    private let sourceKey = "SelectedSource"
    private let renderQueue = DispatchQueue(label: "WallpaperPlus.render", qos: .userInitiated)
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let details = NSMenuItem(title: String(localized: "Choose an image to get started"), action: nil, keyEquivalent: "")
    private var chooseItem: NSMenuItem!
    private var applyItem: NSMenuItem!
    private var savedSource: Source?
    private var pendingSource: Source?
    private var lastApplied: [Display]?
    private var isRendering = false
    private var panel: NSOpenPanel?
    private var scheduledUpdate: DispatchWorkItem?
    private var onboarding: Onboarding?

    private var library: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FondoContinuo", isDirectory: true)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let url = Bundle.main.url(forResource: "MenuIcon", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            image.size = NSSize(width: 26, height: 26)
            image.isTemplate = true
            image.accessibilityDescription = "Wallpaper+"
            statusItem.length = 30
            statusItem.button?.image = image
        }
        statusItem.button?.toolTip = "Wallpaper+"

        let menu = NSMenu()
        menu.autoenablesItems = false
        details.isEnabled = false
        menu.addItem(details)
        menu.addItem(.separator())
        chooseItem = menu.addItem(withTitle: String(localized: "Choose Image…"), action: #selector(chooseImage), keyEquivalent: "o")
        applyItem = menu.addItem(withTitle: String(localized: "Reapply Wallpaper"), action: #selector(reapply), keyEquivalent: "r")
        chooseItem.target = self
        applyItem.target = self
        menu.addItem(.separator())
        let tutorial = menu.addItem(withTitle: String(localized: "Tutorial"), action: #selector(showTutorial), keyEquivalent: "")
        tutorial.target = self
        let quit = menu.addItem(withTitle: String(localized: "Quit Wallpaper+"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        statusItem.menu = menu

        if let name = UserDefaults.standard.string(forKey: sourceKey),
           let id = UUID(uuidString: name) {
            let source = Source(folder: library.appendingPathComponent(id.uuidString))
            if FileManager.default.fileExists(atPath: source.image.path) {
                savedSource = source
            }
        }

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
        updateMenu()
        applyWallpaper()
        if !UserDefaults.standard.bool(forKey: "HasSeenTutorial") {
            showTutorial()
            UserDefaults.standard.set(true, forKey: "HasSeenTutorial")
        }
    }

    @objc private func showTutorial() {
        if onboarding == nil {
            onboarding = Onboarding(menuIcon: statusItem.button?.image) { [weak self] in
                self?.onboarding = nil
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        onboarding?.showWindow(nil)
        onboarding?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func chooseImage() {
        guard !isRendering, panel == nil else { return }
        let picker = NSOpenPanel()
        picker.title = String(localized: "Choose an image to span your displays")
        picker.allowedContentTypes = [.image]
        picker.canChooseDirectories = false
        panel = picker
        NSApp.activate(ignoringOtherApps: true)
        picker.begin { [weak self] result in
            guard let self else { return }
            self.panel = nil
            guard result == .OK, let url = picker.url else { return }
            self.pendingSource = Source(
                folder: self.library.appendingPathComponent(UUID().uuidString), original: url
            )
            self.applyWallpaper(force: true)
        }
    }

    @objc private func reapply() {
        applyWallpaper(force: true)
    }

    @objc private func screensChanged() {
        scheduledUpdate?.cancel()
        let update = DispatchWorkItem { [weak self] in self?.applyWallpaper() }
        scheduledUpdate = update
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: update)
    }

    private func screens() -> [Screen] {
        NSScreen.screens.compactMap { screen -> Screen? in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let id = screen.deviceDescription[key] as? NSNumber, !screen.frame.isEmpty else { return nil }
            return Screen(native: screen, display: Display(id: id.uint32Value, frame: screen.frame, scale: screen.backingScaleFactor))
        }.sorted { $0.display.id < $1.display.id }
    }

    private func applyWallpaper(force: Bool = false) {
        guard !isRendering, let source = pendingSource ?? savedSource else { return }
        let displays = screens().map(\.display)
        guard !displays.isEmpty else {
            details.title = String(localized: "Waiting for an available display…")
            return
        }
        guard force || pendingSource != nil || displays != lastApplied else { return }

        isRendering = true
        details.title = String(localized: "Preparing wallpaper…")
        updateMenu()

        renderQueue.async { [weak self] in
            let result = Result {
                try source.importImageIfNeeded()
                return try WallpaperRenderer.render(source: source.image, folder: source.folder, displays: displays)
            }
            if case .failure = result, source.original != nil {
                try? FileManager.default.removeItem(at: source.folder)
            }
            DispatchQueue.main.async {
                self?.finish(result, source: source, expected: displays)
            }
        }
    }

    private func finish(_ result: Result<[URL], Error>, source: Source, expected: [Display]) {
        isRendering = false
        updateMenu()

        do {
            let urls = try result.get()
            if pendingSource?.folder == source.folder { pendingSource?.original = nil }
            let current = screens()
            guard current.map(\.display) == expected else {
                applyWallpaper(force: true)
                return
            }
            try install(urls, on: current)
            savedSource = Source(folder: source.folder)
            pendingSource = nil
            UserDefaults.standard.set(source.folder.lastPathComponent, forKey: sourceKey)
            lastApplied = expected
            details.title = expected.count == 1
                ? String(localized: "Wallpaper applied to 1 display")
                : String.localizedStringWithFormat(String(localized: "Wallpaper extended across %ld displays"), expected.count)
            updateMenu()
        } catch {
            let pickedImage = pendingSource != nil
            pendingSource = nil
            updateMenu()
            details.title = String(localized: "Could not apply wallpaper")
            if pickedImage {
                let alert = NSAlert()
                alert.messageText = details.title
                alert.informativeText = error.localizedDescription
                NSApp.activate(ignoringOtherApps: true)
                alert.runModal()
            }
        }
    }

    private func install(_ urls: [URL], on screens: [Screen]) throws {
        let workspace = NSWorkspace.shared
        let options: [NSWorkspace.DesktopImageOptionKey: Any] = [
            .imageScaling: NSImageScaling.scaleAxesIndependently.rawValue,
            .allowClipping: false
        ]
        let previous = screens.map { screen in
            (workspace.desktopImageURL(for: screen.native), workspace.desktopImageOptions(for: screen.native) ?? [:])
        }
        var applied = 0
        do {
            for (screen, url) in zip(screens, urls) {
                if workspace.desktopImageURL(for: screen.native) != url {
                    try workspace.setDesktopImageURL(url, for: screen.native, options: options)
                }
                applied += 1
            }
        } catch {
            for index in 0..<applied {
                if let oldURL = previous[index].0, oldURL != urls[index] {
                    try? workspace.setDesktopImageURL(oldURL, for: screens[index].native, options: previous[index].1)
                }
            }
            throw error
        }
    }

    private func updateMenu() {
        chooseItem.isEnabled = !isRendering
        applyItem.isEnabled = !isRendering && savedSource != nil
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
