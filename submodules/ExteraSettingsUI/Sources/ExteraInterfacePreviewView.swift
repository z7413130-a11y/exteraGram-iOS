import AccountContext
import AppBundle
import ComponentFlow
import ExteraSettings
import TabBarComponent
import ItemListUI
import NewsFeedSupport
import SwiftSignalKit
import TelegramUIPreferences
import UIKit

final class ExteraInterfacePreviewView: UIView {
    private let bar = ComponentView<Empty>()
    private let chatList = ExteraNativeChatListPreviewView(frame: .zero)
    private var tabItems: [ExteraTab: UITabBarItem] = [:]
    private var selectedTab: ExteraTab = .chats
    private var data: ItemListPresentationData?
    private var strings = ExteraStrings(languageCode: "en")
    private var tabs: [ExteraTab] = []
    private weak var account: AccountContext?
    private var supportsNews = false
    private var showsCalls = CallListSettings.defaultSettings.showTab
    private let callsDisposable = MetaDisposable()
    private let barMaterial = ExteraMaterialView(frame: .zero)
    private let launcher = UIButton(type: .system)
    private let caption = UILabel()
    private let drawer = ExteraDrawerView(frame: .zero)
    private var config: ExteraNavigationAppearance?
    private var shown = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.clipsToBounds = true
        self.addSubview(self.chatList)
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

    deinit { self.callsDisposable.dispose() }

    func configure(config: ExteraNavigationAppearance, data: ItemListPresentationData, strings: ExteraStrings, account: AccountContext? = nil) {
        self.config = config
        let theme = data.theme
        self.data = data
        self.strings = strings
        self.supportsNews = account.map { isNewsFeedEnabled(appConfiguration: $0.currentAppConfiguration.with { $0 }) } ?? true
        if self.account !== account {
            self.account = account
            self.showsCalls = CallListSettings.defaultSettings.showTab
            self.callsDisposable.set(nil)
            if let account {
                self.callsDisposable.set((account.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.callListSettings])
                |> deliverOnMainQueue).start(next: { [weak self] data in
                    guard let self else { return }
                    self.showsCalls = data.entries[ApplicationSpecificSharedDataKeys.callListSettings]?.get(CallListSettings.self)?.showTab
                        ?? CallListSettings.defaultSettings.showTab
                    self.updateBar(transition: .immediate)
                }))
            }
        }
        self.caption.textColor = theme.list.itemPrimaryTextColor
        self.caption.isHidden = account != nil
        self.chatList.isHidden = account == nil
        if let account {
            self.chatList.configure(context: account, stories: false, search: false, snow: false, drawerMode: config.drawerMode, openDrawer: { [weak self] in self?.toggleDrawer() })
        }
        self.launcher.setImage(config.iconPack.navigationMenuImage, for: .normal)
        self.launcher.tintColor = theme.list.itemAccentColor
        self.launcher.accessibilityLabel = strings.text("Preview side menu", "Предпросмотр бокового меню")
        self.launcher.isHidden = account != nil || config.drawerMode == .tabs
        if config.drawerMode == .tabs && self.shown {
            self.shown = false
            self.drawer.isHidden = true
        }
        self.updateBar(transition: UIAccessibility.isReduceMotionEnabled ? .immediate : .easeInOut(duration: 0.2))
        self.drawer.configure(appearance: config.interface, geometry: config.geometry, sectionRadius: CGFloat(config.sectionRadius), fill: theme.list.itemBlocksBackgroundColor,
            foreground: theme.list.itemPrimaryTextColor, accent: theme.list.itemAccentColor, dark: theme.overallDarkAppearance,
            title: strings.text("Preview account", "Пример аккаунта"), subtitle: nil, photo: nil,
            closeLabel: strings.text("Close menu", "Закрыть меню"), sectionTitle: strings.text("Navigation", "Навигация"),
            items: config.interface.drawerOrder.filter { !config.interface.hiddenDrawerItems.contains($0) && ($0 != .news || self.supportsNews) }.map { item in
                ExteraDrawerRow(title: item.title(strings), symbol: item.symbol, image: config.iconPack.image(item), selected: item == .chats, action: { [weak self] in
                    self?.caption.text = item.title(strings)
                    self?.toggleDrawer()
                })
            }, onClose: { [weak self] in self?.toggleDrawer() })
        self.setNeedsLayout()
    }

    private func updateBar(transition: ComponentTransition) {
        guard let config = self.config, let data = self.data, self.bounds.width > 30 else { return }
        self.tabs = config.order.filter {
            ($0 != .calls || (self.showsCalls && !config.hidesCalls)) && ($0 != .news || (self.supportsNews && !config.hidesNews))
        }
        if !self.tabs.contains(self.selectedTab) { self.selectedTab = .chats }
        let style = config.interface.barStyle
        let inset: CGFloat = style == .floating ? 28 : (config.hidesLabels ? 12 : 21)
        let items = self.tabs.map { tab -> TabBarComponent.Item in
            let item: UITabBarItem
            let title = tab.title(self.strings)
            let badge = tab == .chats && !ExteraAppearance.hidesUnreadCounters ? "2" : nil
            if let value = self.tabItems[tab], value.title == title, value.badgeValue == badge {
                item = value
            } else {
                let suffix = tab.rawValue.prefix(1).uppercased() + String(tab.rawValue.dropFirst())
                let icon = UIImage(bundleImageName: "Chat List/Tabs/Icon" + suffix) ?? UIImage(systemName: tab.symbol)
                item = UITabBarItem(title: title, image: icon?.withRenderingMode(.alwaysTemplate), selectedImage: icon?.withRenderingMode(.alwaysTemplate))
                item.badgeValue = badge
                self.tabItems[tab] = item
            }
            return TabBarComponent.Item(content: .tabBarItem(item), imageOverride: config.iconPack.image(tab), action: { [weak self] _ in
                guard let self else { return }
                self.selectedTab = tab
                self.caption.text = tab.title(self.strings)
                self.updateBar(transition: exteraTabSelectionTransition(config.motion))
            }, doubleTapAction: nil, contextAction: nil)
        }
        let size = self.bar.update(transition: transition, component: AnyComponent(TabBarComponent(
            theme: data.theme, strings: data.strings, items: items, search: nil,
            selectedId: self.tabItems[self.selectedTab].map { AnyHashable(ObjectIdentifier($0)) },
            outerInsets: UIEdgeInsets(top: 0, left: inset, bottom: 8, right: inset),
            axis: .horizontal, isCompact: config.hidesLabels,
            horizontalCornerRadius: config.tabBarCornerRadius)),
            environment: {}, containerSize: CGSize(width: self.bounds.width - inset * 2, height: 100))
        let frame = CGRect(x: floor((self.bounds.width - size.width) / 2), y: self.bounds.height - size.height - 8, width: size.width, height: size.height)
        if let view = self.bar.view as? TabBarComponent.View {
            if view.superview == nil { self.insertSubview(view, aboveSubview: self.barMaterial) }
            transition.setFrame(view: view, frame: frame)
            view.isHidden = config.drawerMode == .drawer
        }
        let region = (self.bar.view as? TabBarComponent.View)?.tabRegionFrame ?? .zero
        if let material = config.tabBarMaterial, config.drawerMode != .drawer, !region.isEmpty {
            self.barMaterial.isHidden = false
            self.barMaterial.update(style: material, fill: data.theme.rootController.tabBar.backgroundColor,
                tint: data.theme.list.itemAccentColor, dark: data.theme.overallDarkAppearance,
                radius: min(CGFloat(config.interface.barRadius), region.height / 2))
            transition.setFrame(view: self.barMaterial, frame: region.offsetBy(dx: frame.minX, dy: frame.minY))
        } else {
            self.barMaterial.isHidden = true
        }
        if self.caption.text == nil { self.caption.text = self.selectedTab.title(self.strings) }
    }

    func playNextTab() {
        guard let config = self.config, self.tabs.count > 1 else { return }
        let current = self.tabs.firstIndex(of: self.selectedTab) ?? 0
        self.selectedTab = self.tabs[(current + 1) % self.tabs.count]
        self.updateBar(transition: exteraTabSelectionTransition(config.motion))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.chatList.frame = self.bounds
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
