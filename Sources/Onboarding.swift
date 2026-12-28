import AppKit

@MainActor
final class Onboarding: NSWindowController, NSWindowDelegate {
    private struct Step {
        let title: String
        let instruction: String
        let symbol: String?
    }

    private let steps = [
        Step(title: String(localized: "Open Wallpaper+"),
             instruction: String(localized: "Open Wallpaper+ from Applications or Spotlight. Click the two screens and sun in the menu bar."),
             symbol: "menubar.rectangle"),
        Step(title: String(localized: "Choose a wallpaper"),
             instruction: String(localized: "Click Choose Image… and select a picture. A wide photo works well for side-by-side displays."),
             symbol: "photo.on.rectangle"),
        Step(title: String(localized: "One image across your displays"),
             instruction: String(localized: "Once applied, the image continues across your screens. Leave Wallpaper+ open to adjust it when your displays move."),
             symbol: nil)
    ]

    private let menuIcon: NSImage?
    private let onClose: () -> Void
    private let image = NSImageView()
    private let progress = NSTextField(labelWithString: "")
    private let heading = NSTextField(wrappingLabelWithString: "")
    private let instruction = NSTextField(wrappingLabelWithString: "")
    private let resources = NSTextField(wrappingLabelWithString: "")
    private let back = NSButton()
    private let next = NSButton()
    private var index = 0

    init(menuIcon: NSImage?, onClose: @escaping () -> Void) {
        self.menuIcon = menuIcon
        self.onClose = onClose
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 350),
            styleMask: [.titled, .closable], backing: .buffered, defer: false
        )
        super.init(window: window)
        window.title = "Wallpaper+"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        setupContent(in: window)
        showStep()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }

    private func setupContent(in window: NSWindow) {
        guard let content = window.contentView else { return }

        image.imageScaling = .scaleProportionallyUpOrDown
        image.contentTintColor = .labelColor
        progress.textColor = .secondaryLabelColor
        progress.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        heading.font = .systemFont(ofSize: 23, weight: .semibold)
        instruction.font = .systemFont(ofSize: 14)
        resources.font = .systemFont(ofSize: 12)
        resources.textColor = .secondaryLabelColor

        for label in [progress, heading, instruction, resources] {
            label.alignment = .center
        }

        let stack = NSStackView(views: [image, progress, heading, instruction, resources])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 9
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)

        back.title = String(localized: "Back")
        back.bezelStyle = .rounded
        back.target = self
        back.action = #selector(previousStep)
        next.bezelStyle = .rounded
        next.target = self
        next.action = #selector(nextStep)
        next.keyEquivalent = "\r"

        let buttons = NSStackView(views: [back, next])
        buttons.spacing = 8
        buttons.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(buttons)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 26),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -26),
            image.widthAnchor.constraint(equalToConstant: 120),
            image.heightAnchor.constraint(equalToConstant: 78),
            heading.widthAnchor.constraint(equalTo: stack.widthAnchor),
            instruction.widthAnchor.constraint(equalTo: stack.widthAnchor),
            resources.widthAnchor.constraint(equalTo: stack.widthAnchor),
            buttons.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            buttons.trailingAnchor.constraint(equalTo: stack.trailingAnchor)
        ])
    }

    private func showStep() {
        let step = steps[index]
        let last = index == steps.count - 1
        progress.stringValue = String.localizedStringWithFormat(String(localized: "Step %ld of 3"), index + 1)
        heading.stringValue = step.title
        instruction.stringValue = step.instruction
        resources.isHidden = !last
        resources.stringValue = String(localized: "Idle on an M2 Mac: 11 MB memory and 0.0% CPU. Download: about 0.2 MB, compared with 4.36 MB for SpreadPaper 1.12.0.")
        back.isEnabled = index != 0
        next.title = last ? String(localized: "Done") : String(localized: "Next")

        if let symbol = step.symbol {
            image.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 58, weight: .regular))
        } else {
            image.image = menuIcon
        }
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            image.alphaValue = 0
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                image.animator().alphaValue = 1
            }
        }
    }

    @objc private func previousStep() {
        index -= 1
        showStep()
    }

    @objc private func nextStep() {
        if index == steps.count - 1 {
            close()
        } else {
            index += 1
            showStep()
        }
    }
}
