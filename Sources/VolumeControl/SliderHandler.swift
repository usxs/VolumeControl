import AppKit

class SliderHandler: NSObject {
    let command: Command
    weak var display: OtherDisplay?
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 30))

    private let slider = NSSlider(value: 0, minValue: 0, maxValue: 1, target: nil, action: nil)
    private let percentageLabel = NSTextField(labelWithString: "100%")
    private let muteButton = NSButton()
    private let iconView = NSImageView()
    private var isUpdating = false
    private var percentageWidth: NSLayoutConstraint!

    init(display: OtherDisplay, command: Command) {
        self.display = display
        self.command = command
        super.init()
        buildView()
        setValue(display.setupSliderCurrentValue(command: command))
    }

    private func buildView() {
        iconView.image = NSImage(
            systemSymbolName: "speaker.wave.2.fill",
            accessibilityDescription: L10n.t("Volume", "音量")
        )
        iconView.contentTintColor = .secondaryLabelColor
        iconView.translatesAutoresizingMaskIntoConstraints = false

        slider.target = self
        slider.action = #selector(sliderChanged)
        slider.isContinuous = true
        slider.controlSize = .small
        slider.translatesAutoresizingMaskIntoConstraints = false

        percentageLabel.font = .monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular)
        percentageLabel.textColor = .secondaryLabelColor
        percentageLabel.alignment = .right
        percentageLabel.translatesAutoresizingMaskIntoConstraints = false

        muteButton.bezelStyle = .inline
        muteButton.isBordered = false
        muteButton.imagePosition = .imageOnly
        muteButton.target = self
        muteButton.action = #selector(muteClicked)
        muteButton.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView(views: [iconView, slider, percentageLabel, muteButton])
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        percentageWidth = percentageLabel.widthAnchor.constraint(equalToConstant: 38)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: view.topAnchor),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 16),
            slider.widthAnchor.constraint(equalToConstant: 150),
            percentageWidth,
            muteButton.widthAnchor.constraint(equalToConstant: 20),
        ])
        applySliderPreferences()
    }

    private func applySliderPreferences() {
        let showPercentage = Preferences.defaults.bool(for: .enableSliderPercent)
        percentageLabel.isHidden = !showPercentage
        percentageWidth.constant = showPercentage ? 38 : 0
    }

    @objc private func sliderChanged() {
        guard !isUpdating, let display else { return }
        let value = Float(slider.doubleValue)
        let muteEnabled = display.readPrefAsBool(key: .enableMuteUnmute)
        if value == 0, muteEnabled {
            if !display.isMuted {
                display.toggleMute(fromVolumeSlider: true)
            }
        } else {
            display.setVolume(value, updateSlider: false)
        }
        updateLabels(value: display.isMuted ? 0 : value)
    }

    @objc private func muteClicked() {
        display?.toggleMute()
        setValue(display?.setupSliderCurrentValue(command: command) ?? 0)
    }

    func setValue(_ value: Float) {
        isUpdating = true
        slider.doubleValue = Double(max(0, min(1, value)))
        isUpdating = false
        updateLabels(value: value)
    }

    private func updateLabels(value: Float) {
        guard let display else { return }
        let muted = display.readPrefAsBool(key: .enableMuteUnmute) && display.isMuted
        let shownValue = muted ? 0 : value
        percentageLabel.stringValue = muted ? L10n.t("Muted", "已静音") : "\(Int(round(shownValue * 100)))%"
        let symbol = muted ? "speaker.slash.fill" : (shownValue == 0 ? "speaker.fill" : "speaker.wave.2.fill")
        iconView.image = NSImage(
            systemSymbolName: symbol,
            accessibilityDescription: L10n.t("Volume", "音量")
        )
        muteButton.image = NSImage(
            systemSymbolName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill",
            accessibilityDescription: L10n.t("Mute", "静音")
        )
        muteButton.isHidden = !display.readPrefAsBool(key: .enableMuteUnmute)
    }
}
