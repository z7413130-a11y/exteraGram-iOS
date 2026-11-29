import Darwin
import UIKit

/// Displays device-local values. The owner can suspend sampling while its chat list is covered.
public final class ExteraPillStrip: UIView, UIScrollViewDelegate, UIDragInteractionDelegate, UIDropInteractionDelegate {
    private let scroll = UIScrollView()
    private let track = UIStackView()
    private var stacks: [UIStackView] = []
    private var buttons: [ExteraPill: [UIButton]] = [:]
    private var configuration = ExteraPillConfiguration()
    private var language = "en"
    private var foreground = UIColor.label
    private var accent = UIColor.systemBlue
    private var surface = UIColor.secondarySystemBackground
    private var dark = false
    private var proxyEnabled: Bool?
    private var active = false
    private var selecting: ((ExteraPill) -> Void)?
    private var reorder: ((ExteraPill, ExteraPill) -> Void)?
    private lazy var dropInteraction = UIDropInteraction(delegate: self)

    private struct PillDrag {
        weak var view: ExteraPillStrip?
        let widget: ExteraPill
    }
    private var timer: Timer?
    private var remoteTask: Task<Void, Never>?
    private var remoteValues: [ExteraPill: ExteraPillLiveData.Reading] = [:]
    private var remoteAllowed = false
    private var needsLoopPosition = false

    public override init(frame: CGRect) {
        super.init(frame: frame)
        self.scroll.showsHorizontalScrollIndicator = false
        self.scroll.delegate = self
        self.track.spacing = 8
        self.track.alignment = .center
        self.scroll.addSubview(self.track)
        self.track.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            self.track.leadingAnchor.constraint(equalTo: self.scroll.contentLayoutGuide.leadingAnchor, constant: 12),
            self.track.trailingAnchor.constraint(equalTo: self.scroll.contentLayoutGuide.trailingAnchor, constant: -12),
            self.track.topAnchor.constraint(equalTo: self.scroll.contentLayoutGuide.topAnchor),
            self.track.bottomAnchor.constraint(equalTo: self.scroll.contentLayoutGuide.bottomAnchor),
            self.track.heightAnchor.constraint(equalTo: self.scroll.frameLayoutGuide.heightAnchor),
        ])
        self.addSubview(self.scroll)
    }

    required init?(coder: NSCoder) { return nil }

    deinit {
        self.timer?.invalidate()
        self.remoteTask?.cancel()
    }

    public func update(configuration: ExteraPillConfiguration, language: String, foreground: UIColor, accent: UIColor, surface: UIColor, dark: Bool, proxyEnabled: Bool?, active: Bool, permitRequests: Bool = true, reorder: ((ExteraPill, ExteraPill) -> Void)? = nil, selecting: @escaping (ExteraPill) -> Void) {
        let configuration = configuration.normalized
        let appearanceChanged = self.configuration != configuration || self.language != language || self.foreground != foreground
            || self.accent != accent || self.surface != surface || self.dark != dark
        let reorderChanged = (self.reorder == nil) != (reorder == nil)
        if reorderChanged {
            if reorder == nil { self.scroll.removeInteraction(self.dropInteraction) }
            else { self.scroll.addInteraction(self.dropInteraction) }
        }
        self.reorder = reorder
        let proxyChanged = self.proxyEnabled != proxyEnabled
        let remoteAllowed = permitRequests && configuration.allowExternalSources == true
        let remoteChanged = self.remoteAllowed != remoteAllowed || self.configuration.weatherCity != configuration.weatherCity
        let timerChanged = self.configuration.widgets != configuration.widgets || self.configuration.refreshInterval != configuration.refreshInterval || self.active != active || remoteChanged
        self.remoteAllowed = remoteAllowed
        if remoteChanged { self.remoteValues = [:] }
        self.configuration = configuration
        self.language = language
        self.foreground = foreground
        self.accent = accent
        self.surface = surface
        self.dark = dark
        self.proxyEnabled = proxyEnabled
        self.active = active
        self.selecting = selecting
        if appearanceChanged || remoteChanged || reorderChanged {
            self.rebuild()
        }
        if proxyChanged || appearanceChanged {
            self.refresh(widget: .proxy)
        }
        if timerChanged {
            self.updateTimer()
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        self.updateTimer()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        self.scroll.frame = self.bounds
        if self.needsLoopPosition {
            self.needsLoopPosition = false
            if self.stacks.count == 3 {
                self.scroll.layoutIfNeeded()
                self.scroll.contentOffset.x = self.stacks[1].frame.minX
            } else {
                self.scroll.contentOffset.x = 0
            }
        }
    }

    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard self.stacks.count == 3, !self.needsLoopPosition else { return }
        let middle = self.stacks[1].frame.minX
        let period = self.stacks[2].frame.minX - middle
        guard period > 0, self.scroll.contentSize.width > self.scroll.bounds.width + period else { return }
        if scrollView.contentOffset.x < middle - period * 0.5 {
            scrollView.contentOffset.x += period
        } else if scrollView.contentOffset.x > middle + period * 0.5 {
            scrollView.contentOffset.x -= period
        }
    }

    private func rebuild() {
        for stack in self.stacks {
            self.track.removeArrangedSubview(stack)
            stack.removeFromSuperview()
        }
        self.stacks.removeAll()
        self.buttons.removeAll()
        let repeated = self.configuration.loops && self.configuration.widgets.count > 1
        for index in 0..<(repeated ? 3 : 1) {
            let stack = UIStackView()
            stack.spacing = 8
            stack.accessibilityElementsHidden = repeated && index != 1
            for (position, widget) in self.configuration.widgets.enumerated() {
                let button = UIButton(type: .system)
                button.tintColor = self.accent
                button.layer.cornerCurve = .continuous
                button.layer.cornerRadius = CGFloat(min(self.configuration.cornerRadius, self.configuration.capsuleHeight / 2))
                button.clipsToBounds = true
                switch self.configuration.material {
                case .telegram:
                    button.backgroundColor = self.surface.withAlphaComponent(CGFloat(self.configuration.opacity) / 100)
                case .classic:
                    button.backgroundColor = self.accent.withAlphaComponent(CGFloat(self.configuration.opacity) / 500)
                    button.layer.borderWidth = 1 / UIScreen.main.scale
                    button.layer.borderColor = self.accent.withAlphaComponent(0.4).cgColor
                case .glass:
                    button.backgroundColor = self.surface.withAlphaComponent(CGFloat(self.configuration.opacity) / 150)
                    if !UIAccessibility.isReduceTransparencyEnabled, !ProcessInfo.processInfo.isLowPowerModeEnabled {
                        let blur = UIVisualEffectView(effect: UIBlurEffect(style: self.dark ? .systemThinMaterialDark : .systemThinMaterialLight))
                        blur.alpha = CGFloat(self.configuration.opacity) / 100
                        blur.isUserInteractionEnabled = false
                        blur.translatesAutoresizingMaskIntoConstraints = false
                        button.insertSubview(blur, at: 0)
                        NSLayoutConstraint.activate([
                            blur.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                            blur.trailingAnchor.constraint(equalTo: button.trailingAnchor),
                            blur.topAnchor.constraint(equalTo: button.topAnchor),
                            blur.bottomAnchor.constraint(equalTo: button.bottomAnchor),
                        ])
                    }
                    button.layer.borderWidth = 1 / UIScreen.main.scale
                    button.layer.borderColor = self.foreground.withAlphaComponent(0.18).cgColor
                }
                button.heightAnchor.constraint(equalToConstant: CGFloat(self.configuration.capsuleHeight)).isActive = true
                if self.reorder != nil {
                    let interaction = UIDragInteraction(delegate: self)
                    interaction.isEnabled = true
                    button.addInteraction(interaction)
                    button.accessibilityTraits = .staticText
                    let strings = ExteraStrings(languageCode: self.language)
                    var actions: [UIAccessibilityCustomAction] = []
                    for (offset, title) in [(-1, strings.text("Move earlier", "Передвинуть раньше")), (1, strings.text("Move later", "Передвинуть позже"))] {
                        let target = position + offset
                        guard self.configuration.widgets.indices.contains(target) else { continue }
                        let neighbor = self.configuration.widgets[target]
                        actions.append(UIAccessibilityCustomAction(name: title) { [weak self] _ in
                            guard let reorder = self?.reorder else { return false }
                            reorder(widget, neighbor)
                            return true
                        })
                    }
                    button.accessibilityCustomActions = actions
                } else if widget.usesNetwork && self.remoteAllowed {
                    button.addAction(UIAction { [weak self] _ in self?.refreshRemote() }, for: .touchUpInside)
                } else if widget == .memory || widget == .proxy {
                    button.addAction(UIAction { [weak self] _ in self?.selecting?(widget) }, for: .touchUpInside)
                } else {
                    button.isUserInteractionEnabled = false
                    button.accessibilityTraits = .staticText
                }
                self.buttons[widget, default: []].append(button)
                stack.addArrangedSubview(button)
            }
            self.track.addArrangedSubview(stack)
            self.stacks.append(stack)
        }
        for widget in self.configuration.widgets { self.refresh(widget: widget) }
        self.needsLoopPosition = true
        self.setNeedsLayout()
    }

    public func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: UIDragSession) -> [UIDragItem] {
        guard self.reorder != nil, let button = interaction.view as? UIButton,
              let widget = self.buttons.first(where: { $0.value.contains(where: { $0 === button }) })?.key else { return [] }
        let item = UIDragItem(itemProvider: NSItemProvider(object: widget.rawValue as NSString))
        item.localObject = PillDrag(view: self, widget: widget)
        return [item]
    }

    public func dragInteraction(_ interaction: UIDragInteraction, sessionAllowsMoveOperation session: UIDragSession) -> Bool { true }

    public func dragInteraction(_ interaction: UIDragInteraction, sessionIsRestrictedToDraggingApplication session: UIDragSession) -> Bool { true }

    private func draggedPill(_ session: UIDropSession) -> ExteraPill? {
        guard self.reorder != nil, session.localDragSession != nil,
              let item = session.items.first?.localObject as? PillDrag, item.view === self else { return nil }
        return item.widget
    }

    public func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
        return self.draggedPill(session) != nil
    }

    public func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
        return UIDropProposal(operation: self.draggedPill(session) == nil ? .forbidden : .move)
    }

    public func dropInteraction(_ interaction: UIDropInteraction, performDrop session: UIDropSession) {
        guard let source = self.draggedPill(session), let reorder = self.reorder else { return }
        let point = session.location(in: self)
        let hits = self.buttons.flatMap { widget, instances in
            instances.map { (widget, $0.convert($0.bounds, to: self)) }
        }.filter { $0.1.intersects(self.bounds) }
        guard let target = hits.min(by: { abs($0.1.midX - point.x) < abs($1.1.midX - point.x) })?.0,
              source != target else { return }
        reorder(source, target)
    }

    private func updateTimer() {
        self.timer?.invalidate()
        self.timer = nil
        self.remoteTask?.cancel()
        self.remoteTask = nil
        let samplesMemory = self.buttons[.memory] != nil
        let samplesNetwork = self.remoteAllowed && self.configuration.widgets.contains(where: \.usesNetwork)
        guard self.window != nil, self.active, samplesMemory || samplesNetwork else { return }
        self.refresh(widget: .memory)
        self.refreshRemote()
        let timer = Timer(timeInterval: TimeInterval(self.configuration.refreshInterval), repeats: true) { [weak self] _ in
            guard let self, self.window?.windowScene?.activationState == .foregroundActive else { return }
            self.refresh(widget: .memory)
            self.refreshRemote()
        }
        timer.tolerance = TimeInterval(self.configuration.refreshInterval) * 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refreshRemote() {
        guard self.remoteAllowed, self.active, self.window?.windowScene?.activationState == .foregroundActive,
              self.remoteTask == nil else { return }
        let config = self.configuration
        let marketWidgets: Set<ExteraPill> = [.btc, .gram, .currency]
        let needsMarkets = !marketWidgets.isDisjoint(with: config.widgets)
        let city = config.widgets.contains(.weather) ? config.weatherCity : nil
        guard needsMarkets || city != nil else { return }
        self.remoteTask = Task { @MainActor [weak self] in
            var values: [ExteraPill: ExteraPillLiveData.Reading] = [:]
            if needsMarkets { values = await ExteraPillLiveData.shared.read(.markets, interval: config.refreshInterval) }
            if !Task.isCancelled, let city {
                let weather = await ExteraPillLiveData.shared.read(.weather(city), interval: config.refreshInterval)
                values.merge(weather) { _, new in new }
            }
            guard let self, !Task.isCancelled else { return }
            self.remoteValues = values
            self.remoteTask = nil
            for widget in config.widgets where widget.usesNetwork { self.refresh(widget: widget) }
        }
    }

    private func refresh(widget: ExteraPill) {
        guard let buttons = self.buttons[widget] else { return }
        let strings = ExteraStrings(languageCode: self.language)
        let value: String
        switch widget {
        case .memory:
            value = self.window != nil && self.active ? Self.memoryValue(strings) : "—"
        case .proxy:
            value = self.proxyEnabled.map { $0 ? strings.text("On", "Вкл.") : strings.text("Off", "Выкл.") } ?? "—"
        case .custom, .custom2, .custom3:
            value = self.configuration.text(for: widget).flatMap { $0.isEmpty ? nil : $0 } ?? "—"
        case .weather, .btc, .gram, .currency:
            if let reading = self.remoteValues[widget] {
                let number = NumberFormatter()
                number.locale = Locale(identifier: self.language)
                number.numberStyle = widget == .btc || widget == .gram ? .currency : .decimal
                number.currencyCode = "USD"
                number.maximumFractionDigits = widget == .weather ? 0 : widget == .currency ? 3 : 2
                let formatted = number.string(from: NSNumber(value: reading.value)) ?? "—"
                value = (reading.stale ? "≈ " : "") + formatted + (widget == .weather ? " °C" : "")
            } else {
                value = "—"
            }
        }
        for button in buttons {
            var configuration = UIButton.Configuration.plain()
            configuration.image = UIImage(systemName: widget.symbol)
            configuration.imagePadding = 5
            configuration.title = "\(widget.title(strings)) · \(value)"
            configuration.baseForegroundColor = self.foreground
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 2, leading: 10, bottom: 2, trailing: 10)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = UIFont.preferredFont(forTextStyle: .caption1)
                return attributes
            }
            button.configuration = configuration
        }
    }

    private static func memoryValue(_ strings: ExteraStrings) -> String {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS, info.phys_footprint > 0 else { return "—" }
        return "\(info.phys_footprint / 1_048_576) \(strings.text("MiB", "МиБ"))"
    }
}
