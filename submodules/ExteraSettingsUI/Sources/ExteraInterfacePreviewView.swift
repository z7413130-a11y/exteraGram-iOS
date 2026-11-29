import AppBundle
import ComponentFlow
import ExteraSettings
import TabBarComponent
import ItemListUI
import UIKit

final class ExteraInterfacePreviewView: UIView {
    private let bar = ComponentView<Empty>()
    private var tabItems: [ExteraTab: UITabBarItem] = [:]
    private var selectedTab: ExteraTab = .chats
    private var data: ItemListPresentationData?
    private var strings = ExteraStrings(languageCode: "en")
    private var tabs: [ExteraTab] = []
    private let barMaterial = ExteraMaterialView(frame: .zero)
    private let launcher = UIButton(type: .system)
    private let caption = UILabel()
    private let drawer = ExteraDrawerView(frame: .zero)
    private var config: ExteraNavigationAppearance?
    private var shown = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.clipsToBounds = true
        self.addSubview(self.caption)
        self.addSubview(self.barMaterial)
        self.addSubview(self.launcher)
        self.addSubview(self.drawer)
        self.caption.numberOfLines = 0
        self.caption.textAlignment = .center
        self.caption.font = .preferredFont(forTextStyle: .caption1)
        self.launcher.addAction(UIAction { [weak self] _ in self?.toggleDrawer() }, for: .touchUpInside)
        self.drawer.isHidden = true
    }

    required init?(coder: NSCoder) { return nil }

    func configure(config: ExteraNavigationAppearance, data: ItemListPresentationData, strings: ExteraStrings) {
        self.config = config
        let theme = data.theme
        self.data = data
        self.strings = strings
        self.tabs = config.order.filter { ($0 != .calls || !config.hidesCalls) && ($0 != .news || !config.hidesNews) }
        if !self.tabs.contains(self.selectedTab) { self.selectedTab = .chats }
        self.caption.textColor = theme.list.itemPrimaryTextColor
        self.launcher.setImage(config.iconPack.navigationMenuImage, for: .normal)
        self.launcher.tintColor = theme.list.itemAccentColor
        self.launcher.accessibilityLabel = strings.text("Preview side menu", "Предпросмотр бокового меню")
        self.launcher.isHidden = config.drawerMode == .tabs
        if self.launcher.isHidden && self.shown {
            self.shown = false
            self.drawer.isHidden = true
        }
        self.updateBar(transition: UIAccessibility.isReduceMotionEnabled ? .immediate : .easeInOut(duration: 0.2))
        self.drawer.configure(appearance: config.interface, geometry: config.geometry, sectionRadius: CGFloat(config.sectionRadius), fill: theme.list.itemBlocksBackgroundColor,
            foreground: theme.list.itemPrimaryTextColor, accent: theme.list.itemAccentColor, dark: theme.overallDarkAppearance,
            title: strings.text("Preview account", "Пример аккаунта"), subtitle: nil, photo: nil,
            closeLabel: strings.text("Close menu", "Закрыть меню"), sectionTitle: strings.text("Navigation", "Навигация"),
            items: config.interface.drawerOrder.filter { !config.interface.hiddenDrawerItems.contains($0) }.map { item in
                ExteraDrawerRow(title: item.title(strings), symbol: item.symbol, image: config.iconPack.image(item), selected: item == .chats, action: { [weak self] in
                    self?.caption.text = item.title(strings)
                    self?.toggleDrawer()
                })
            }, onClose: { [weak self] in self?.toggleDrawer() })
        self.setNeedsLayout()
    }

    private func updateBar(transition: ComponentTransition) {
        guard let config = self.config, let data = self.data, self.bounds.width > 30 else { return }
        let style = config.interface.barStyle
        let inset: CGFloat = style == .floating ? 20 : 8
        let items = self.tabs.map { tab -> TabBarComponent.Item in
            let item: UITabBarItem
            if let value = self.tabItems[tab] {
                item = value
            } else {
                let suffix = tab.rawValue.prefix(1).uppercased() + String(tab.rawValue.dropFirst())
                let icon = UIImage(bundleImageName: "Chat List/Tabs/Icon" + suffix) ?? UIImage(systemName: tab.symbol)
                item = UITabBarItem(title: nil, image: icon?.withRenderingMode(.alwaysTemplate), selectedImage: icon?.withRenderingMode(.alwaysTemplate))
                self.tabItems[tab] = item
            }
            item.title = tab.title(self.strings)
            if tab == .chats {
                item.badgeValue = ExteraAppearance.hidesUnreadCounters ? nil : "2"
            }
            return TabBarComponent.Item(content: .tabBarItem(item), imageOverride: config.iconPack.image(tab), action: { [weak self] _ in
                guard let self else { return }
                self.selectedTab = tab
                self.caption.text = tab.title(self.strings)
                self.updateBar(transition: UIAccessibility.isReduceMotionEnabled ? .immediate : .spring(duration: 0.3))
            }, doubleTapAction: nil, contextAction: nil)
        }
        let size = self.bar.update(transition: transition, component: AnyComponent(TabBarComponent(
            theme: data.theme, strings: data.strings, items: items, search: nil,
            selectedId: self.tabItems[self.selectedTab].map { AnyHashable(ObjectIdentifier($0)) },
            outerInsets: UIEdgeInsets(top: 0, left: inset, bottom: 8, right: inset),
            axis: .horizontal, isCompact: config.hidesLabels,
            horizontalCornerRadius: style == .telegram ? nil : CGFloat(config.interface.barRadius))),
            environment: {}, containerSize: CGSize(width: self.bounds.width - inset * 2, height: 72))
        let frame = CGRect(x: floor((self.bounds.width - size.width) / 2), y: self.bounds.height - size.height - 8, width: size.width, height: size.height)
        if let view = self.bar.view {
            if view.superview == nil { self.insertSubview(view, aboveSubview: self.barMaterial) }
            transition.setFrame(view: view, frame: frame)
            view.isHidden = config.drawerMode == .drawer
        }
        self.barMaterial.isHidden = style != .glass || config.drawerMode == .drawer
        self.barMaterial.update(style: .liquidGlass, fill: data.theme.rootController.tabBar.backgroundColor,
            tint: data.theme.list.itemAccentColor, dark: data.theme.overallDarkAppearance, radius: CGFloat(config.interface.barRadius))
        transition.setFrame(view: self.barMaterial, frame: frame)
        if self.caption.text == nil { self.caption.text = self.selectedTab.title(self.strings) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.launcher.frame = CGRect(x: 4, y: 0, width: 44, height: 44)
        self.caption.frame = CGRect(x: 44, y: 4, width: max(1, self.bounds.width - 68), height: 42)
        self.updateBar(transition: .immediate)
        let width = max(1, (self.bounds.width - 12) * CGFloat(self.config?.interface.drawerWidth ?? 80) / 100)
        self.drawer.bounds = CGRect(x: 0, y: 0, width: width, height: max(1, self.bounds.height - 12))
        self.drawer.center = CGPoint(x: 6 + width / 2, y: self.bounds.midY)
    }

    private func toggleDrawer() {
        self.shown.toggle()
        let shown = self.shown
        if shown { self.drawer.isHidden = false }
        let motion = (self.config?.motion ?? ExteraMotion()).forTarget(.menus)
        let offset = motion.restingOffset(horizontal: -self.drawer.bounds.width)
        if shown { self.drawer.transform = offset }
        motion.animate(duration: 0.28, {
            self.drawer.transform = shown ? .identity : offset
            self.drawer.alpha = shown ? 1 : 0
        }, completion: { [weak self] finished in
            if finished && self?.shown == shown { self?.drawer.isHidden = !shown }
        })
    }
}
