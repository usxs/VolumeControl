import AppKit

final class FormView: NSView {
    private let stack = NSStackView()

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -28),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -32),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func clear() {
        for view in stack.arrangedSubviews {
            stack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }

    func addSection(_ title: String) {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .labelColor
        if !stack.arrangedSubviews.isEmpty {
            stack.setCustomSpacing(24, after: stack.arrangedSubviews.last!)
        }
        stack.addArrangedSubview(label)
        stack.setCustomSpacing(10, after: label)
    }

    func addNote(_ text: String) {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 11)
        label.textColor = .secondaryLabelColor
        label.preferredMaxLayoutWidth = 460
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        stack.addArrangedSubview(label)
        label.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }

    func addRow(_ labelText: String, control: NSView, description: String? = nil) {
        let label = NSTextField(labelWithString: labelText)
        label.alignment = .left
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false

        let labelWrap = NSStackView(views: [label])
        labelWrap.orientation = .vertical
        labelWrap.alignment = .leading
        labelWrap.edgeInsets = NSEdgeInsets(top: 3, left: 0, bottom: 0, right: 0)
        labelWrap.translatesAutoresizingMaskIntoConstraints = false
        labelWrap.widthAnchor.constraint(equalToConstant: 130).isActive = true

        let controlStack = NSStackView()
        controlStack.orientation = .vertical
        controlStack.alignment = .leading
        controlStack.spacing = 3
        controlStack.addArrangedSubview(control)
        if let description {
            let desc = NSTextField(wrappingLabelWithString: description)
            desc.font = .systemFont(ofSize: 11)
            desc.textColor = .secondaryLabelColor
            desc.preferredMaxLayoutWidth = 330
            desc.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            controlStack.addArrangedSubview(desc)
        }

        let row = NSStackView(views: [labelWrap, controlStack])
        row.orientation = .horizontal
        row.alignment = .top
        row.spacing = 16
        stack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }

    func addWide(_ view: NSView) {
        stack.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }
}

class PreferencesViewController: NSViewController {
    let form = FormView()
    private let scrollView = NSScrollView()

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 560, height: 520))
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        form.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = form
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            form.leadingAnchor.constraint(equalTo: scrollView.contentView.leadingAnchor),
            form.trailingAnchor.constraint(equalTo: scrollView.contentView.trailingAnchor),
            form.topAnchor.constraint(equalTo: scrollView.contentView.topAnchor),
            form.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor),
        ])
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildForm()
    }

    func buildForm() {}

    func reload() {
        guard isViewLoaded else { return }
        form.clear()
        buildForm()
    }

    func popup(titles: [String], tags: [Int], action: Selector) -> NSPopUpButton {
        let popup = NSPopUpButton(frame: .zero, pullsDown: false)
        for (index, title) in titles.enumerated() {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.tag = tags.indices.contains(index) ? tags[index] : index
            popup.menu?.addItem(item)
        }
        popup.target = self
        popup.action = action
        popup.widthAnchor.constraint(equalToConstant: 260).isActive = true
        return popup
    }

    func checkbox(_ title: String, action: Selector) -> NSButton {
        NSButton(checkboxWithTitle: title, target: self, action: action)
    }

    func select(_ popup: NSPopUpButton, tag: Int) {
        if let item = popup.menu?.items.first(where: { $0.tag == tag }) {
            popup.select(item)
        }
    }
}
