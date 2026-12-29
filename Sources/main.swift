import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private struct Selection: Codable, Sendable {
        let id: UUID
        let framing: WallpaperFraming

        var folder: URL { AppDelegate.library.appendingPathComponent(id.uuidString, isDirectory: true) }
        var image: URL { folder.appendingPathComponent("original") }
    }

    private struct Screen {
        let native: NSScreen
        let display: Display
    }

    private struct Desktop {
        let url: URL
        let options: [NSWorkspace.DesktopImageOptionKey: Any]
    }

    private struct Undo {
        let selection: Selection?
        let space: Int
        let screens: [Display]
        let previous: [(index: Int, desktop: Desktop)]
        let applied: [URL]
    }

    private enum ApplicationError: LocalizedError {
        case displaysUnavailable, spaceChanged, previousUnavailable

        var errorDescription: String? {
            switch self {
            case .displaysUnavailable: String(localized: "No displays are available. Try again when your displays are connected.")
            case .spaceChanged: String(localized: "Your desktop changed. Preview the current layout and try again.")
            case .previousUnavailable: String(localized: "The previous wallpaper is no longer available on this desktop.")
            }
        }
    }

    private nonisolated static var library: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FondoContinuo", isDirectory: true)
    }

    private let selectionKey = "WallpaperSelection"
    private let renderQueue = DispatchQueue(label: "WallpaperPlus.render", qos: .userInitiated)
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let details = NSMenuItem(title: String(localized: "Choose an image to get started"), action: nil, keyEquivalent: "")
    private var reapplyItem: NSMenuItem!
    private var undoItem: NSMenuItem!
    private var loginItem: NSMenuItem!
    private var cleanupItem: NSMenuItem!
    private var selection: Selection?
    private var undo: Undo?
    private var editor: WallpaperEditor?
    private var about: AboutWindow?
    private var isRendering = false
    private var pendingAutomaticUpdate = false
    private var pendingEditorApply: (URL, WallpaperFraming)?
    private var scheduledUpdate: DispatchWorkItem?
    private var space = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let url = Bundle.main.url(forResource: "MenuIcon", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            image.size = NSSize(width: 26, height: 26)
            image.isTemplate = true
            image.accessibilityDescription = "Wallpaper+"
            statusItem.length = 30
            statusItem.button?.image = image
        } else {
            statusItem.button?.title = "W+"
        }
        statusItem.button?.toolTip = "Wallpaper+"

        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        details.isEnabled = false
        menu.addItem(details)
        menu.addItem(.separator())
        item(String(localized: "Preview Wallpaper…"), #selector(showEditor), in: menu)
        item(String(localized: "Choose Image…"), #selector(chooseImage), "o", in: menu)
        reapplyItem = item(String(localized: "Reapply Wallpaper"), #selector(reapply), "r", in: menu)
        undoItem = item(String(localized: "Undo Wallpaper Change"), #selector(undoWallpaper), "z", in: menu)
        menu.addItem(.separator())
        loginItem = item(String(localized: "Open at Login"), #selector(toggleLogin), in: menu)
        item(String(localized: "Show Wallpaper Files"), #selector(showWallpaperFiles), in: menu)
        cleanupItem = item(String(localized: "Clean Up Old Copies…"), #selector(cleanUpOldCopies), in: menu)
        item(String(localized: "About Wallpaper+"), #selector(showAbout), in: menu)
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: String(localized: "Quit Wallpaper+"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        statusItem.menu = menu

        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: selectionKey) {
            selection = try? JSONDecoder().decode(Selection.self, from: data)
        } else if let name = defaults.string(forKey: "SelectedSource"), let id = UUID(uuidString: name) {
            selection = Selection(id: id, framing: .init())
        }
        if let selection, !FileManager.default.fileExists(atPath: selection.image.path) {
            self.selection = nil
        }
        if selection != nil { details.title = String(localized: "Wallpaper ready") }

        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceCenter.addObserver(self, selector: #selector(spaceChanged(_:)),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(displaysChanged(_:)),
            name: NSWorkspace.didWakeNotification, object: nil)
        updateMenu()
        scheduleAutomaticUpdate()

        if !defaults.bool(forKey: "HasOpenedWallpaperEditor") {
            defaults.set(true, forKey: "HasOpenedWallpaperEditor")
            if selection == nil { showEditor() }
        }
    }

    func menuWillOpen(_ menu: NSMenu) { updateMenu() }

    @discardableResult
    private func item(_ title: String, _ action: Selector, _ key: String = "", in menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func showEditor() {
        if editor == nil {
            editor = WallpaperEditor(displays: screens().map(\.display)) { [weak self] url, framing in
                self?.applyFromEditor(url, framing: framing)
            }
            if let selection {
                editor?.load(selection.image, framing: selection.framing)
            } else {
                editor?.trySample()
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        editor?.showWindow(nil)
        editor?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func chooseImage() {
        showEditor()
        editor?.chooseImage()
    }

    @objc private func showAbout() {
        if about == nil { about = AboutWindow() }
        NSApp.activate(ignoringOtherApps: true)
        about?.showWindow(nil)
        about?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func showWallpaperFiles() {
        do {
            try FileManager.default.createDirectory(at: Self.library, withIntermediateDirectories: true)
            NSWorkspace.shared.open(Self.library)
        } catch {
            showError(error)
        }
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            showError(error)
        }
        updateMenu()
    }

    @objc private func reapply() {
        if let selection { apply(selection, automatic: false) }
    }

    @objc private func displaysChanged(_ notification: Notification) {
        editor?.updateDisplays(screens().map(\.display))
        scheduleAutomaticUpdate()
    }

    @objc private func spaceChanged(_ notification: Notification) {
        space += 1
        scheduleAutomaticUpdate()
    }

    private func scheduleAutomaticUpdate() {
        scheduledUpdate?.cancel()
        let update = DispatchWorkItem { [weak self] in self?.updateManagedWallpaper() }
        scheduledUpdate = update
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: update)
    }

    private func updateManagedWallpaper() {
        if isRendering {
            pendingAutomaticUpdate = true
        } else if let selection {
            apply(selection, automatic: true)
        }
    }

    private func screens() -> [Screen] {
        NSScreen.screens.compactMap { screen -> Screen? in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let id = screen.deviceDescription[key] as? NSNumber, !screen.frame.isEmpty else { return nil }
            return Screen(native: screen, display: Display(id: id.uint32Value, frame: screen.frame, scale: screen.backingScaleFactor))
        }.sorted { $0.display.id < $1.display.id }
    }

    private func applyFromEditor(_ url: URL, framing: WallpaperFraming) {
        if isRendering {
            pendingEditorApply = (url, framing)
            return
        }
        if let selection, url == selection.image {
            apply(Selection(id: selection.id, framing: framing), automatic: false, fromEditor: true)
        } else {
            apply(Selection(id: UUID(), framing: framing), importing: url, automatic: false, fromEditor: true)
        }
    }

    private func apply(
        _ target: Selection, importing original: URL? = nil, automatic: Bool, fromEditor: Bool = false
    ) {
        guard !isRendering else { return }
        let currentScreens = screens()
        guard !currentScreens.isEmpty else {
            if !automatic { report(ApplicationError.displaysUnavailable, fromEditor: fromEditor) }
            return
        }
        if automatic, !currentScreens.contains(where: { isManaged($0, by: target) }) { return }

        let displays = currentScreens.map(\.display)
        let expectedSpace = space
        isRendering = true
        if !automatic { details.title = String(localized: "Preparing wallpaper…") }
        updateMenu()

        renderQueue.async { [weak self] in
            let result = Result {
                if let original, !FileManager.default.fileExists(atPath: target.image.path) {
                    try FileManager.default.createDirectory(at: target.folder, withIntermediateDirectories: true)
                    try FileManager.default.copyItem(at: original, to: target.image)
                }
                return try WallpaperRenderer.render(
                    source: target.image, folder: target.folder, displays: displays, framing: target.framing
                )
            }
            DispatchQueue.main.async {
                self?.finish(result, target: target, original: original, automatic: automatic,
                             fromEditor: fromEditor, expected: displays, expectedSpace: expectedSpace)
            }
        }
    }

    private func finish(
        _ result: Result<[URL], Error>, target: Selection, original: URL?, automatic: Bool,
        fromEditor: Bool, expected: [Display], expectedSpace: Int
    ) {
        isRendering = false
        defer {
            if !isRendering {
                updateMenu()
                if let (url, framing) = pendingEditorApply {
                    pendingEditorApply = nil
                    applyFromEditor(url, framing: framing)
                } else if pendingAutomaticUpdate {
                    pendingAutomaticUpdate = false
                    scheduleAutomaticUpdate()
                }
            }
        }

        do {
            let urls = try result.get()
            let current = screens()
            guard space == expectedSpace else { throw ApplicationError.spaceChanged }
            guard current.map(\.display) == expected else {
                if current.isEmpty { throw ApplicationError.displaysUnavailable }
                apply(target, importing: original, automatic: automatic, fromEditor: fromEditor)
                return
            }
            let indices = current.indices.filter { !automatic || isManaged(current[$0], by: target) }
            guard !indices.isEmpty else { return }
            let changes = indices.compactMap { index -> (Int, Desktop)? in
                guard NSWorkspace.shared.desktopImageURL(for: current[index].native) != urls[index] else { return nil }
                return (index, Desktop(url: urls[index], options: [
                    .imageScaling: NSImageScaling.scaleAxesIndependently.rawValue,
                    .allowClipping: false
                ]))
            }
            let previous = try install(changes, on: current)
            if !automatic {
                if !changes.isEmpty {
                    undo = previous.count == changes.count
                        ? Undo(selection: selection, space: space, screens: expected, previous: previous, applied: urls)
                        : nil
                }
                persist(target)
                if fromEditor { editor?.didApply(savedImage: target.image) }
            }
            details.title = if indices.count == 1 {
                String(localized: "Wallpaper applied to one display")
            } else {
                String(localized: "Wallpaper applied")
            }
        } catch {
            if original != nil, case .failure = result {
                renderQueue.async { try? FileManager.default.removeItem(at: target.folder) }
            }
            if !automatic {
                report(error, fromEditor: fromEditor)
            } else if space == expectedSpace {
                details.title = String(localized: "Could not apply wallpaper")
            }
        }
    }

    private func isManaged(_ screen: Screen, by target: Selection) -> Bool {
        guard let url = NSWorkspace.shared.desktopImageURL(for: screen.native), url.isFileURL else { return false }
        return url.deletingLastPathComponent().standardizedFileURL.path == target.folder.standardizedFileURL.path
            && url.lastPathComponent.hasPrefix("span-")
    }

    @objc private func undoWallpaper() {
        guard let undo, !isRendering else { return }
        let current = screens()
        guard undo.space == space, undo.screens == current.map(\.display),
              !undo.previous.isEmpty,
              undo.previous.allSatisfy({ index, _ in
                  NSWorkspace.shared.desktopImageURL(for: current[index].native) == undo.applied[index]
              }) else {
            self.undo = nil
            report(ApplicationError.previousUnavailable, fromEditor: false)
            updateMenu()
            return
        }
        do {
            _ = try install(undo.previous, on: current)
            persist(undo.selection)
            if let selection {
                editor?.load(selection.image, framing: selection.framing)
            } else {
                editor?.trySample()
            }
            self.undo = nil
            details.title = String(localized: "Previous wallpaper restored")
            updateMenu()
        } catch {
            report(error, fromEditor: false)
        }
    }

    private func install(_ changes: [(Int, Desktop)], on screens: [Screen]) throws -> [(Int, Desktop)] {
        let workspace = NSWorkspace.shared
        let previous = changes.compactMap { index, _ -> (Int, Desktop)? in
            let screen = screens[index].native
            guard let url = workspace.desktopImageURL(for: screen) else { return nil }
            return (index, Desktop(url: url, options: workspace.desktopImageOptions(for: screen) ?? [:]))
        }
        var applied: Set<Int> = []
        do {
            for (index, desktop) in changes {
                try workspace.setDesktopImageURL(desktop.url, for: screens[index].native, options: desktop.options)
                applied.insert(index)
            }
        } catch {
            for (index, desktop) in previous where applied.contains(index) {
                try? workspace.setDesktopImageURL(desktop.url, for: screens[index].native, options: desktop.options)
            }
            throw error
        }
        return previous
    }

    private func persist(_ selection: Selection?) {
        self.selection = selection
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "SelectedSource")
        if let selection, let data = try? JSONEncoder().encode(selection) {
            defaults.set(data, forKey: selectionKey)
        } else {
            defaults.removeObject(forKey: selectionKey)
        }
    }

    @objc private func cleanUpOldCopies() {
        guard !isRendering else { return }
        let alert = NSAlert()
        alert.messageText = String(localized: "Remove old photo copies?")
        alert.informativeText = String(localized: "Wallpaper+ keeps the current photo, the photo needed for Undo, and all crops that macOS may still use.")
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.addButton(withTitle: String(localized: "Remove Copies"))
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertSecondButtonReturn, !isRendering else { return }
        removeOldCopies()
    }

    private func removeOldCopies() {
        let keep = Set([selection?.id, undo?.selection?.id].compactMap { $0 })
        renderQueue.async { [weak self] in
            let files = FileManager.default
            let folders = (try? files.contentsOfDirectory(at: Self.library, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey])) ?? []
            var failed = false
            for folder in folders {
                guard let id = UUID(uuidString: folder.lastPathComponent), !keep.contains(id),
                      let values = try? folder.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
                      values.isDirectory == true, values.isSymbolicLink == false else { continue }
                // Other Spaces can still reference the rendered files in this folder.
                let copy = folder.appendingPathComponent("original")
                guard files.fileExists(atPath: copy.path) else { continue }
                do { try files.removeItem(at: copy) }
                catch { failed = true }
            }
            let hadErrors = failed
            DispatchQueue.main.async {
                self?.details.title = hadErrors
                    ? String(localized: "Some old photo copies could not be removed")
                    : String(localized: "Old photo copies cleaned up")
            }
        }
    }

    private func report(_ error: Error, fromEditor: Bool) {
        details.title = String(localized: "Could not apply wallpaper")
        if fromEditor { editor?.applyFailed(error) }
        else { showError(error) }
    }

    private func showError(_ error: Error) {
        let alert = NSAlert(error: error)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func updateMenu() {
        reapplyItem.isEnabled = !isRendering && selection != nil
        cleanupItem.isEnabled = !isRendering
        undoItem.isEnabled = !isRendering && undo?.space == space && undo?.screens == screens().map(\.display)
            && undo?.previous.isEmpty == false
        let loginStatus = SMAppService.mainApp.status
        loginItem.state = loginStatus == .enabled ? .on : loginStatus == .requiresApproval ? .mixed : .off
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
