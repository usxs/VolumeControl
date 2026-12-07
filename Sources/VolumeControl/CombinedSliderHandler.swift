import AppKit

class CombinedSliderHandler: NSObject {
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 30))
    private let displays: [OtherDisplay]
    private let slider = NSSlider(value: 0, minValue: 0, maxValue: 1, target: nil, action: nil)
    private let percentageLabel = NSTextField(labelWithString: "100%")
    private let iconView = NSImageView()
    private var isUpdating = false
    private var percentageWidth: NSLayoutConstraint!

    init(displays: [OtherDisplay]) {
        self.displays = displays
        super.init()
        buildView()
        let average = displays.map { $0.setupSliderCurrentValue(command: .audioSpeakerVolume) }.reduce(0, +) / Float(max(1, displays.count))
        setValue(average)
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

        let stack = NSStackView(views: [iconView, slider, percentageLabel])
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
            slider.widthAnchor.constraint(equalToConstant: 170),
            percentageWidth,
        ])
        applySliderPreferences()
    }

    private func applySliderPreferences() {
        let showPercentage = Preferences.defaults.bool(for: .enableSliderPercent)
        percentageLabel.isHidden = !showPercentage
        percentageWidth.constant = showPercentage ? 38 : 0
    }

    @objc private func sliderChanged() {
        guard !isUpdating else { return }
        let value = Float(slider.doubleValue)
        for display in displays {
            display.setVolume(value, updateSlider: false)
        }
        updateLabel(value)
    }

    func setValue(_ value: Float) {
        isUpdating = true
        slider.doubleValue = Double(max(0, min(1, value)))
        isUpdating = false
        updateLabel(value)
    }

    private func updateLabel(_ value: Float) {
        percentageLabel.stringValue = "\(Int(round(value * 100)))%"
        let symbol = value == 0 ? "speaker.fill" : "speaker.wave.2.fill"
        iconView.image = NSImage(
            systemSymbolName: symbol,
            accessibilityDescription: L10n.t("Volume", "音量")
        )
    }
}
