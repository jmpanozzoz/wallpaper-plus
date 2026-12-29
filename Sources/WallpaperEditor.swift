import AppKit

@MainActor
private final class LayoutPreview: NSView {
    var displays: [Display] = [] { didSet { needsDisplay = true } }
    var image: CGImage? { didSet { needsDisplay = true } }
    var imageSize = CGSize.zero
    var framing = WallpaperFraming() { didSet { needsDisplay = true } }
    private var lastPoint: CGPoint?

    override var acceptsFirstResponder: Bool { true }
    private var canvas: CGRect { displays.reduce(.null) { $0.union($1.frame) } }
    private var scale: CGFloat {
        guard !canvas.isEmpty else { return 0 }
        return min(max(0, bounds.width - 36) / canvas.width, max(0, bounds.height - 36) / canvas.height)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        guard scale > 0, let context = NSGraphicsContext.current?.cgContext else { return }
        let origin = CGPoint(x: bounds.midX - canvas.midX * scale, y: bounds.midY - canvas.midY * scale)
        let transform = CGAffineTransform(scaleX: scale, y: scale).concatenating(
            CGAffineTransform(translationX: origin.x, y: origin.y)
        )
        for display in displays {
            let frame = display.frame.applying(transform)
            context.saveGState()
            context.clip(to: frame)
            context.setFillColor(NSColor.black.cgColor)
            context.fill(frame)
            if let image {
                context.interpolationQuality = .high
                context.draw(image, in: framing.placement(of: imageSize, in: canvas).applying(transform))
            }
            context.restoreGState()
            context.setStrokeColor(NSColor.separatorColor.cgColor)
            context.stroke(frame.insetBy(dx: 0.5, dy: 0.5))
        }
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        lastPoint = convert(event.locationInWindow, from: nil)
    }

    override func mouseUp(with event: NSEvent) { lastPoint = nil }

    override func mouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let lastPoint { pan(dx: point.x - lastPoint.x, dy: point.y - lastPoint.y) }
        lastPoint = point
    }

    override func keyDown(with event: NSEvent) {
        switch event.specialKey {
        case .leftArrow: pan(dx: -8, dy: 0)
        case .rightArrow: pan(dx: 8, dy: 0)
        case .upArrow: pan(dx: 0, dy: 8)
        case .downArrow: pan(dx: 0, dy: -8)
        default: super.keyDown(with: event)
        }
    }

    private func pan(dx: CGFloat, dy: CGFloat) {
        guard image != nil, scale > 0 else { return }
        let placement = framing.placement(of: imageSize, in: canvas)
        let travelX = (placement.width - canvas.width) * scale / 2
        let travelY = (placement.height - canvas.height) * scale / 2
        if travelX > 0 { framing.x = min(1, max(-1, framing.x + dx / travelX)) }
        if travelY > 0 { framing.y = min(1, max(-1, framing.y + dy / travelY)) }
    }
}

@MainActor
final class WallpaperEditor: NSWindowController {
    private let preview = LayoutPreview()
    private let zoom = NSSlider(value: 1, minValue: 1, maxValue: 3, target: nil, action: nil)
    private let applyButton = NSButton()
    private let status = NSTextField(wrappingLabelWithString: "")
    private var source: URL?
    private var isApplying = false
    private var loadTask: Task<Void, Never>?
    private var picker: NSOpenPanel?
    private let onApply: (URL, WallpaperFraming) -> Void

    init(displays: [Display], onApply: @escaping (URL, WallpaperFraming) -> Void) {
        self.onApply = onApply
        super.init(window: NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 460),
            styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false
        ))
        guard let window, let content = window.contentView else { return }
        window.title = String(localized: "Wallpaper Preview")
        window.minSize = NSSize(width: 540, height: 410)
        window.isReleasedWhenClosed = false
        window.center()

        let heading = NSTextField(labelWithString: String(localized: "One wallpaper across your displays"))
        heading.font = .systemFont(ofSize: 23, weight: .semibold)
        status.textColor = .secondaryLabelColor
        let choose = button(String(localized: "Choose Image…"), #selector(chooseImage))
        let sample = button(String(localized: "Try Sample"), #selector(trySample))
        let reset = button(String(localized: "Reset"), #selector(resetFraming))
        let zoomLabel = NSTextField(labelWithString: String(localized: "Zoom"))
        zoom.target = self
        zoom.action = #selector(changeZoom)
        zoom.setAccessibilityLabel(zoomLabel.stringValue)
        preview.setAccessibilityElement(true)
        preview.setAccessibilityLabel(String(localized: "Display layout preview"))
        preview.setAccessibilityHelp(String(localized: "Drag or use the arrow keys to position the image."))
        preview.wantsLayer = true
        preview.layer?.cornerRadius = 9
        preview.layer?.masksToBounds = true

        applyButton.title = String(localized: "Apply Wallpaper")
        applyButton.bezelStyle = .rounded
        applyButton.keyEquivalent = "\r"
        applyButton.target = self
        applyButton.action = #selector(apply)
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let controls = NSStackView(views: [choose, sample, spacer, zoomLabel, zoom, reset, applyButton])
        controls.spacing = 9
        controls.alignment = .centerY
        zoom.widthAnchor.constraint(equalToConstant: 88).isActive = true

        let stack = NSStackView(views: [heading, status, preview, controls])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -22),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -18),
            status.widthAnchor.constraint(equalTo: stack.widthAnchor),
            preview.widthAnchor.constraint(equalTo: stack.widthAnchor),
            preview.heightAnchor.constraint(greaterThanOrEqualToConstant: 170),
            controls.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        updateDisplays(displays)
        status.stringValue = String(localized: "Choose a photo or try the included panorama.")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    func updateDisplays(_ displays: [Display]) {
        preview.displays = displays
        updateControls()
    }

    func load(_ url: URL, framing: WallpaperFraming = .init()) {
        guard !isApplying else { return }
        loadTask?.cancel()
        status.stringValue = String(localized: "Loading preview…")
        source = nil
        preview.image = nil
        updateControls()
        loadTask = Task {
            let result = await Task.detached(priority: .userInitiated) {
                Result { try WallpaperRenderer.preview(url) }
            }.value
            guard !Task.isCancelled else { return }
            switch result {
            case let .success((image, size)):
                preview.imageSize = size
                preview.image = image
                preview.framing = framing
                zoom.doubleValue = framing.zoom
                source = url
                status.stringValue = String(localized: "Drag or use the arrow keys to position the image.")
            case let .failure(error):
                status.stringValue = error.localizedDescription
            }
            updateControls()
        }
    }

    func didApply(savedImage: URL) {
        isApplying = false
        source = savedImage
        updateControls()
        status.stringValue = String(localized: "Wallpaper applied.")
        close()
    }

    func applyFailed(_ error: Error) {
        isApplying = false
        updateControls()
        status.stringValue = error.localizedDescription
    }

    @objc func chooseImage() {
        guard !isApplying, picker == nil, let window else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.canChooseDirectories = false
        panel.title = String(localized: "Choose an image to span your displays")
        picker = panel
        panel.beginSheetModal(for: window) { [weak self] answer in
            self?.picker = nil
            if answer == .OK, let url = panel.url { self?.load(url) }
        }
    }

    @objc func trySample() {
        if let sample = Bundle.main.url(forResource: "Sample", withExtension: "jpg") { load(sample) }
    }

    @objc private func changeZoom() { preview.framing.zoom = zoom.doubleValue }
    @objc private func resetFraming() {
        preview.framing = WallpaperFraming()
        zoom.doubleValue = 1
    }

    @objc private func apply() {
        guard let source, !isApplying, !preview.displays.isEmpty else { return }
        isApplying = true
        updateControls()
        status.stringValue = String(localized: "Preparing wallpaper…")
        onApply(source, preview.framing)
    }

    private func updateControls() {
        applyButton.isEnabled = source != nil && !preview.displays.isEmpty && !isApplying
        zoom.isEnabled = source != nil && !isApplying
    }

    private func button(_ title: String, _ action: Selector) -> NSButton {
        NSButton(title: title, target: self, action: action)
    }
}
