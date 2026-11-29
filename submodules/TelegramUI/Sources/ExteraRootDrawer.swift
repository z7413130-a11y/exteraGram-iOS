import Display
import ExteraSettings
import TabBarUI
import TelegramPresentationData
import UIKit

final class ExteraRootTabBarController: TabBarControllerImpl {
    private var appearance: ExteraNavigationAppearance?
    private var tabBarHiddenForDrawer = false
    private var host: ExteraRootDrawerHost?
    private var chatTabItem: ObjectIdentifier?

    private var needsFallbackLauncher: Bool {
        guard self.appearance?.drawerMode == .drawer, let controller = self.currentController else { return false }
        return ObjectIdentifier(controller.tabBarItem) != self.chatTabItem
    }

    func configureDrawer(_ appearance: ExteraNavigationAppearance, tabRoles: [ObjectIdentifier: ExteraTab], theme: PresentationTheme, strings: ExteraStrings, onOpen: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.appearance = appearance
        self.chatTabItem = tabRoles.first(where: { $0.value == .chats })?.key
        self.configureExteraTabBar(appearance, roles: tabRoles)
        if appearance.drawerMode == .tabs {
            self.host?.detach()
            self.host = nil
        } else {
            let host = self.host ?? ExteraRootDrawerHost(frame: self.view.bounds)
            if host.superview == nil {
                self.view.addSubview(host)
                host.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                host.attachEdgeGesture(to: self.view)
                self.host = host
            }
            host.showsFallbackLauncher = self.needsFallbackLauncher
            host.configure(appearance, theme: theme, strings: strings, onOpen: onOpen, onClose: onClose)
            self.view.bringSubviewToFront(host)
        }
        let mustHide = appearance.drawerMode == .drawer && self.host != nil
        if self.tabBarHiddenForDrawer != mustHide {
            self.tabBarHiddenForDrawer = mustHide
            self.updateIsTabBarHidden(mustHide, transition: .immediate)
        }
    }

    func updateDrawer(title: String, subtitle: String?, photo: UIImage?, rows: [ExteraDrawerRow]) {
        self.host?.updateContent(title: title, subtitle: subtitle, photo: photo, rows: rows)
    }

    func presentDrawer() {
        self.host?.setPresented(true)
    }

    func dismissDrawer() {
        self.host?.setPresented(false)
    }

    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        let keyboard = (layout.inputHeight ?? 0) > 0
        var adjusted = layout
        if self.needsFallbackLauncher, !keyboard {
            adjusted.intrinsicInsets.bottom = max(adjusted.intrinsicInsets.bottom, layout.safeInsets.bottom + 60)
        }
        super.containerLayoutUpdated(adjusted, transition: transition)
        if let host = self.host {
            host.updateSafeArea(layout.safeInsets, statusBarHeight: layout.statusBarHeight)
            host.showsFallbackLauncher = self.needsFallbackLauncher
            host.isHidden = keyboard
            if keyboard { host.setPresented(false, animated: false) }
            host.frame = self.view.bounds
            self.view.bringSubviewToFront(host)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        self.host?.setPresented(false, animated: false)
        super.viewWillDisappear(animated)
    }
}

private final class ExteraRootDrawerHost: UIView, UIGestureRecognizerDelegate {
    private let scrim = UIControl()
    private let blur = UIVisualEffectView()
    private let panel = UIView()
    private let drawer = ExteraDrawerView(frame: .zero)
    private let launcher = UIButton(type: .system)
    private var edgeGesture: UIScreenEdgePanGestureRecognizer?
    private var appearance: ExteraNavigationAppearance?
    private var theme: PresentationTheme?
    private var strings = ExteraStrings(languageCode: "en")
    private var presented = false
    private var onOpen: (() -> Void)?
    private var onClose: (() -> Void)?
    private var rows: [ExteraDrawerRow] = []
    private var accountTitle = ""
    private var subtitle: String?
    private var photo: UIImage?
    private var contentSafeArea = UIEdgeInsets.zero
    var showsFallbackLauncher = false {
        didSet {
            self.launcher.isHidden = !self.showsFallbackLauncher
            self.setNeedsLayout()
        }
    }

    func updateSafeArea(_ insets: UIEdgeInsets, statusBarHeight: CGFloat?) {
        var safe = insets
        safe.top = max(safe.top, statusBarHeight ?? 0)
        if self.contentSafeArea != safe {
            self.contentSafeArea = safe
            self.setNeedsLayout()
        }
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        self.setNeedsLayout()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.addSubview(self.blur)
        self.blur.isUserInteractionEnabled = false
        self.addSubview(self.scrim)
        self.addSubview(self.launcher)
        self.addSubview(self.panel)
        self.panel.addSubview(self.drawer)
        self.panel.layer.shadowColor = UIColor.black.cgColor
        self.panel.layer.shadowOpacity = 0.24
        self.panel.layer.shadowRadius = 18
        self.panel.layer.shadowOffset = CGSize(width: 0, height: 5)
        self.scrim.backgroundColor = UIColor.black.withAlphaComponent(0.28)
        self.scrim.addAction(UIAction { [weak self] _ in self?.setPresented(false) }, for: .touchUpInside)
        self.launcher.setImage(UIImage(systemName: "line.3.horizontal"), for: .normal)
        self.launcher.layer.cornerRadius = 22
        self.launcher.addAction(UIAction { [weak self] _ in self?.setPresented(true) }, for: .touchUpInside)
        let closePan = UIPanGestureRecognizer(target: self, action: #selector(self.pan(_:)))
        closePan.delegate = self
        self.drawer.addGestureRecognizer(closePan)
        self.blur.alpha = 0
        self.scrim.alpha = 0
        self.panel.isHidden = true
        self.launcher.isHidden = true
    }

    required init?(coder: NSCoder) { return nil }

    var rtl: Bool { self.effectiveUserInterfaceLayoutDirection == .rightToLeft }

    func attachEdgeGesture(to view: UIView) {
        let edge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(self.edge(_:)))
        edge.edges = self.rtl ? .right : .left
        edge.cancelsTouchesInView = false
        edge.delegate = self
        view.addGestureRecognizer(edge)
        self.edgeGesture = edge
    }

    func detach() {
        self.setPresented(false, animated: false)
        if let gesture = self.edgeGesture { gesture.view?.removeGestureRecognizer(gesture) }
        self.removeFromSuperview()
    }

    func configure(_ appearance: ExteraNavigationAppearance, theme: PresentationTheme, strings: ExteraStrings, onOpen: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.appearance = appearance
        self.theme = theme
        self.strings = strings
        self.onOpen = onOpen
        self.onClose = onClose
        self.launcher.accessibilityLabel = strings.text("Open navigation menu", "Открыть меню навигации")
        self.launcher.tintColor = theme.list.itemAccentColor
        self.launcher.backgroundColor = theme.list.itemBlocksBackgroundColor
        self.launcher.layer.borderWidth = 1 / UIScreen.main.scale
        self.launcher.layer.borderColor = theme.list.itemAccentColor.withAlphaComponent(0.32).cgColor
        self.blur.effect = UIAccessibility.isReduceTransparencyEnabled || ProcessInfo.processInfo.isLowPowerModeEnabled ? nil : UIBlurEffect(style: theme.overallDarkAppearance ? .systemThinMaterialDark : .systemThinMaterialLight)
        self.renderRows()
        self.setNeedsLayout()
    }

    func updateContent(title: String, subtitle: String?, photo: UIImage?, rows: [ExteraDrawerRow]) {
        self.accountTitle = title
        self.subtitle = subtitle
        self.photo = photo
        self.rows = rows
        self.renderRows()
    }

    private func renderRows() {
        guard let appearance = self.appearance, let theme = self.theme else { return }
        self.drawer.configure(appearance: appearance.interface, geometry: appearance.geometry, sectionRadius: CGFloat(appearance.sectionRadius), fill: theme.list.itemBlocksBackgroundColor,
            foreground: theme.list.itemPrimaryTextColor, accent: theme.list.itemAccentColor, dark: theme.overallDarkAppearance,
            title: self.accountTitle, subtitle: self.subtitle, photo: self.photo,
            closeLabel: self.strings.text("Close menu", "Закрыть меню"), sectionTitle: self.strings.text("Navigation", "Навигация"), items: self.rows, onClose: { [weak self] in self?.setPresented(false) })
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return self.presented ? self.bounds.contains(point) : self.showsFallbackLauncher && self.launcher.frame.contains(point)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.blur.frame = self.bounds
        self.scrim.frame = self.bounds
        let safe = UIEdgeInsets(top: max(self.safeAreaInsets.top, self.contentSafeArea.top),
            left: max(self.safeAreaInsets.left, self.contentSafeArea.left),
            bottom: max(self.safeAreaInsets.bottom, self.contentSafeArea.bottom),
            right: max(self.safeAreaInsets.right, self.contentSafeArea.right))
        let fitted = self.bounds.inset(by: safe).insetBy(dx: 12, dy: 10)
        let width = max(1, min(420, fitted.width, floor(fitted.width * CGFloat(self.appearance?.interface.drawerWidth ?? 80) / 100)))
        let x = self.rtl ? fitted.maxX - width : fitted.minX
        self.panel.bounds = CGRect(x: 0, y: 0, width: width, height: max(1, fitted.height))
        self.panel.center = CGPoint(x: x + width / 2, y: fitted.midY)
        self.drawer.frame = self.panel.bounds
        self.panel.layer.shadowPath = UIBezierPath(roundedRect: self.panel.bounds, cornerRadius: CGFloat(self.appearance?.sectionRadius ?? 20)).cgPath
        let launcherBottom: CGFloat = 8
        self.launcher.frame = CGRect(x: self.rtl ? self.bounds.width - safe.right - 56 : safe.left + 12,
            y: max(safe.top, self.bounds.height - safe.bottom - launcherBottom - 44), width: 44, height: 44)
        self.edgeGesture?.edges = self.rtl ? .right : .left
    }

    func setPresented(_ value: Bool, animated: Bool = true) {
        guard self.presented != value, !value || !self.isHidden else { return }
        self.presented = value
        let transition = (self.appearance?.motion ?? ExteraMotion()).forTarget(.menus)
        let motion = animated && transition.allowsMotion
        self.layoutIfNeeded()
        let shift = self.panel.bounds.width + max(self.contentSafeArea.left, self.contentSafeArea.right) + 30
        let offscreen = transition.restingOffset(horizontal: self.rtl ? shift : -shift)
        if value {
            self.onOpen?()
            self.panel.isHidden = false
            self.panel.transform = motion ? offscreen : .identity
            self.panel.alpha = motion && transition.style == .scale ? 0 : 1
        } else {
            self.onClose?()
        }
        self.accessibilityViewIsModal = value
        let updates = {
            self.panel.transform = value || !motion ? .identity : offscreen
            self.panel.alpha = value || transition.style != .scale ? 1 : 0
            self.blur.alpha = value ? 1 : 0
            self.scrim.alpha = value ? 1 : 0
            self.launcher.alpha = value ? 0 : 1
        }
        let completion: (Bool) -> Void = { [weak self] finished in
            guard let self, finished, self.presented == value else { return }
            self.panel.isHidden = !value
            let target: UIView? = value ? self.drawer : (self.showsFallbackLauncher ? self.launcher : nil)
            UIAccessibility.post(notification: .screenChanged, argument: target)
        }
        if motion {
            transition.animate(duration: 0.28, updates, completion: completion)
        } else {
            updates()
            completion(true)
        }
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard !self.isHidden, self.window != nil else { return false }
        if gestureRecognizer === self.edgeGesture { return !self.presented }
        guard self.presented, let gesture = gestureRecognizer as? UIPanGestureRecognizer else { return false }
        let velocity = gesture.velocity(in: self)
        return abs(velocity.x) > abs(velocity.y) && (self.rtl ? velocity.x > 0 : velocity.x < 0)
    }

    @objc private func edge(_ gesture: UIScreenEdgePanGestureRecognizer) {
        if gesture.state == .ended, abs(gesture.translation(in: self).x) > 34 { self.setPresented(true) }
    }

    @objc private func pan(_ gesture: UIPanGestureRecognizer) {
        if gesture.state == .ended, abs(gesture.translation(in: self).x) > 34 { self.setPresented(false) }
    }

    override func accessibilityPerformEscape() -> Bool {
        guard self.presented else { return false }
        self.setPresented(false)
        return true
    }
}
