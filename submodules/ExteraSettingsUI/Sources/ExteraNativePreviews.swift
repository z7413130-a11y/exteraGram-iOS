import AccountContext
import AsyncDisplayKit
import AvatarNode
import ChatListHeaderComponent
import ChatListTitleView
import ComponentFlow
import Display
import ExteraSettings
import HorizontalTabsComponent
import NavigationBarComponent
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import UIKit
import WallpaperBackgroundNode

public var exteraMakeChatListPreviewItems: ((AccountContext) -> [ListViewItem])?

private func previewPeer(_ name: String, index: Int) -> EnginePeer {
    let peerId = EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(Int64(index + 20)))
    return .user(TelegramUser(id: peerId, accessHash: nil, firstName: name, lastName: nil, username: nil, phone: nil,
        photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil,
        nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil,
        subscriberCount: nil, verificationIconFileId: nil))
}

private func previewStorySubscriptions() -> EngineStorySubscriptions {
    let items = ["Mira", "Alex", "Sam"].enumerated().map { index, name -> EngineStorySubscriptions.Item in
        return EngineStorySubscriptions.Item(peer: previewPeer(name, index: index), hasUnseen: index < 2, hasUnseenCloseFriends: false,
            hasLiveItems: false, hasPending: false, storyCount: 1, unseenCount: index < 2 ? 1 : 0, lastTimestamp: 0)
    }
    return EngineStorySubscriptions(accountItem: nil, items: items, hasMoreToken: nil)
}

final class ExteraAvatarPreviewView: UIView {
    private let avatars = (0..<3).map { _ in AvatarNode(font: avatarPlaceholderFont(size: 22)) }
    private var animate = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        for avatar in self.avatars {
            let button = UIButton(type: .system)
            button.addAction(UIAction { [weak self, weak avatar] _ in
                guard let self, let avatar, self.animate, !UIAccessibility.isReduceMotionEnabled else { return }
                let motion = ExteraMotion().forTarget(.chatOpen)
                guard motion.allowsMotion else { return }
                avatar.view.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
                motion.animate(duration: 0.25, { avatar.view.transform = .identity })
            }, for: .touchUpInside)
            button.addSubview(avatar.view)
            avatar.view.isUserInteractionEnabled = false
            self.addSubview(button)
        }
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, rounding: CGFloat, uniform: Bool, animate: Bool) {
        self.animate = animate
        let data = context.sharedContext.currentPresentationData.with { $0 }
        let strings = ExteraStrings(languageCode: data.strings.baseLanguageCode)
        let names = [strings.text("Mira", "Мира"), strings.text("Alex", "Алекс"), strings.text("Forum", "Форум")]
        for (index, avatar) in self.avatars.enumerated() {
            let clipStyle: AvatarNodeClipStyle = index == 2 && !uniform ? .roundedRect : (rounding == 0.5 ? .round : .customRadius(rounding))
            avatar.setPeer(context: context, theme: data.theme, peer: previewPeer(names[index], index: index),
                clipStyle: clipStyle, displayDimensions: CGSize(width: 52, height: 52))
            avatar.setStoryStats(
                storyStats: AvatarNode.StoryStats(totalCount: index == 1 ? 3 : 1, unseenCount: index == 2 ? 0 : 1,
                    hasUnseenCloseFriendsItems: false, hasLiveItems: false),
                presentationParams: AvatarNode.StoryPresentationParams(colors: AvatarNode.Colors(theme: data.theme),
                    lineWidth: 2, inactiveLineWidth: 1),
                transition: .immediate
            )
            avatar.view.superview?.accessibilityLabel = names[index]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let dimension: CGFloat = min(52, floor((self.bounds.width - 24) / 3))
        guard dimension > 0 else { return }
        let width = dimension * 3 + 24
        for (index, avatar) in self.avatars.enumerated() {
            avatar.view.superview?.frame = CGRect(x: (self.bounds.width - width) / 2 + CGFloat(index) * (dimension + 12),
                y: (self.bounds.height - dimension) / 2, width: dimension, height: dimension)
            avatar.frame = CGRect(x: 0, y: 0, width: dimension, height: dimension)
        }
    }
}

final class ExteraChatHeaderPreviewView: UIView {
    private let bar = ComponentView<Empty>()
    private var render: ((ComponentTransition) -> Void)?

    func configure(context: AccountContext, title: String, centered: Bool, status: Bool, composeInMenu: Bool, compactCompose: Bool, blur: ExteraHeaderBlur, search: Bool = false, stories: Bool = false, drawerMode: ExteraDrawerMode? = nil, openDrawer: (() -> Void)? = nil) {
        let subscriptions = stories ? previewStorySubscriptions() : nil
        self.render = { [weak self, weak context] transition in
            guard let self, let context, self.bounds.width > 60 else { return }
            let data = context.sharedContext.currentPresentationData.with { $0 }
            let drawer = (drawerMode ?? ExteraNavigationAppearance().drawerMode) != .tabs
            let menuImage = ExteraIconPack().navigationMenuImage
            let leading: NavigationBarComponent.Button.Content
            if drawer, let menuImage {
                leading = .image(menuImage.withRenderingMode(.alwaysTemplate))
            } else {
                leading = .text(title: data.strings.Common_Edit, isBold: false)
            }
            let titleContent = NetworkStatusTitle(text: title, activity: false, hasProxy: false, connectsViaProxy: false,
                isPasscodeSet: false, isManuallyLocked: false, peerStatus: status ? .premium : nil)
            let content = ChatListHeaderComponent.Content(title: title, titleComponent: nil, chatListTitle: titleContent,
                leftButton: .init(id: "previewEdit", content: leading, action: { _ in if drawer { openDrawer?() } },
                    accessibilityLabel: drawer ? ExteraStrings(languageCode: data.strings.baseLanguageCode).text("Open menu", "Открыть меню") : nil),
                rightButtons: [.init(id: "previewCompose", content: composeInMenu ? .more : .icon(imageName: "Chat List/ComposeIcon"),
                    glassCornerRadius: compactCompose ? 9 : nil, action: { _ in })],
                backPressed: nil, overflowInfo: [:])
            let material: ChatListNavigationBar.EdgeAppearance
            switch blur {
            case .standard: material = .standard
            case .progressive: material = UIAccessibility.isReduceTransparencyEnabled || ProcessInfo.processInfo.isLowPowerModeEnabled ? .gradient : .progressive
            case .gradient: material = .gradient
            case .none: material = .solid
            }
            let size = self.bar.update(transition: transition, component: AnyComponent(ChatListNavigationBar(
                context: context, theme: data.theme, strings: data.strings, statusBarHeight: 0,
                leftInset: 0, rightInset: 0, search: search ? .init(isEnabled: true) : nil, activeSearch: nil,
                primaryContent: content, secondaryContent: nil, secondaryTransition: 0,
                preferCenteredTitle: centered, preferLeadingTitle: !centered, storySubscriptions: subscriptions, storiesIncludeHidden: false,
                uploadProgress: [:], headerPanels: nil, tabsNode: nil, tabsNodeIsSearch: false,
                accessoryPanelContainer: nil, accessoryPanelContainerHeight: 0, edgeAppearance: material,
                activateSearch: { _ in }, openStatusSetup: { _ in }, allowAutomaticOrder: {})),
                environment: {}, containerSize: self.bounds.size)
            if let view = self.bar.view as? ChatListNavigationBar.View {
                if view.superview == nil {
                    self.addSubview(view)
                }
                view.isUserInteractionEnabled = drawer && openDrawer != nil
                transition.setFrame(view: view, frame: CGRect(origin: .zero, size: size))
                let offset = stories ? -ChatListNavigationBar.storiesScrollHeight : 0
                view.applyScroll(offset: offset, allowAvatarsExpansion: stories, forceUpdate: true, transition: transition)
            }
        }
        self.render?(UIAccessibility.isReduceMotionEnabled ? .immediate : .easeInOut(duration: 0.22))
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.render?(.immediate)
    }
}

final class ExteraFolderTabsPreviewView: UIView {
    private let tabs = ComponentView<Empty>()
    private var render: ((ComponentTransition) -> Void)?
    private var selected = 0

    func configure(context: AccountContext, mode: ExteraFolderIcons, counters: ExteraFolderCounters, hideAll: Bool) {
        self.render = { [weak self, weak context] transition in
            guard let self, let context, self.bounds.width > 60 else { return }
            let data = context.sharedContext.currentPresentationData.with { $0 }
            let strings = ExteraStrings(languageCode: data.strings.baseLanguageCode)
            let samples = [(data.strings.ChatList_Tabs_All, "square.stack"),
                (strings.text("Work", "Работа"), "folder"), (strings.text("Personal", "Личное"), "bookmark")]
            let options = samples.enumerated().compactMap { index, sample -> HorizontalTabsComponent.Tab? in
                if hideAll && self.selected != 0 && index == 0 { return nil }
                let content: HorizontalTabsComponent.Tab.Content = mode == .text
                    ? .title(.init(text: sample.0, entities: [], enableAnimations: false))
                    : .custom(AnyComponent(ExteraFolderLabel(title: mode == .icons ? "" : sample.0,
                        icon: sample.1, color: data.theme.list.itemPrimaryTextColor)))
                let badge: HorizontalTabsComponent.Tab.Badge? = index == 1 && counters != .hidden
                    ? .init(title: counters == .unmuted ? "2" : "6", isAccent: true) : nil
                return .init(id: AnyHashable(index), content: content, badge: badge,
                    action: { [weak self] in
                        guard let self else { return }
                        self.selected = self.selected == index ? 0 : index
                        self.render?(UIAccessibility.isReduceMotionEnabled ? .immediate : .easeInOut(duration: 0.22))
                    }, accessibilityLabel: sample.0)
            }
            let size = self.tabs.update(transition: transition, component: AnyComponent(HorizontalTabsComponent(
                context: context, theme: data.theme, tabs: options, selectedTab: AnyHashable(self.selected),
                isEditing: false, liftWhileSwitching: !UIAccessibility.isReduceMotionEnabled)),
                environment: {}, containerSize: self.bounds.size)
            if let view = self.tabs.view {
                if view.superview == nil { self.addSubview(view) }
                transition.setFrame(view: view, frame: CGRect(x: 0, y: (self.bounds.height - size.height) / 2,
                    width: size.width, height: size.height))
            }
        }
        self.render?(UIAccessibility.isReduceMotionEnabled ? .immediate : .easeInOut(duration: 0.22))
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.render?(.immediate)
    }
}

final class ExteraNativeChatListPreviewView: UIView {
    private let header = ExteraChatHeaderPreviewView()
    private let scroll = UIScrollView()
    private let rows = ASDisplayNode()
    private let snow = ExteraSnowView(frame: .zero)
    private var nodes: [ListViewItemNode] = []
    private var items: [ListViewItem] = []
    private var showsSearch = false
    private var showsStories = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.clipsToBounds = true
        self.scroll.contentInsetAdjustmentBehavior = .never
        self.scroll.addSubview(self.rows.view)
        self.addSubview(self.scroll)
        self.addSubview(self.header)
        self.snow.isUserInteractionEnabled = false
        self.addSubview(self.snow)
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, stories: Bool, search: Bool, snow: Bool, drawerMode: ExteraDrawerMode? = nil, openDrawer: (() -> Void)? = nil) {
        let store = ExteraSettingsStore.shared
        let data = context.sharedContext.currentPresentationData.with { $0 }
        let strings = ExteraStrings(languageCode: data.strings.baseLanguageCode)
        let title = ExteraChatListTitle(rawValue: store.value(for: ExteraPreferences.titleText)) ?? .chats
        self.showsSearch = search
        self.showsStories = stories
        self.backgroundColor = data.theme.chatList.backgroundColor
        self.header.configure(context: context, title: title.title(strings), centered: ExteraChatTitlePlacement(store: store) == .center,
            status: !store.value(for: ExteraPreferences.hideActionBarStatus),
            composeInMenu: store.value(for: ExteraPreferences.hideFloatingButton), compactCompose: store.value(for: ExteraPreferences.squareFab),
            blur: ExteraHeaderBlur(store: store), search: search, stories: stories, drawerMode: drawerMode, openDrawer: openDrawer)
        self.items = exteraMakeChatListPreviewItems?(context) ?? []
        self.snow.update(active: snow, color: data.theme.rootController.navigationBar.primaryTextColor)
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard self.bounds.width > 72 else { return }
        let headerHeight = (self.showsSearch ? 111.0 : 55.0) + (self.showsStories ? ChatListNavigationBar.storiesScrollHeight : 0)
        self.header.frame = CGRect(x: 0, y: 0, width: self.bounds.width, height: headerHeight)
        self.snow.frame = self.header.frame
        self.scroll.frame = CGRect(x: 0, y: headerHeight, width: self.bounds.width, height: max(1, self.bounds.height - headerHeight))
        let params = ListViewItemLayoutParams(width: self.scroll.bounds.width, leftInset: 0, rightInset: 0,
            availableHeight: self.scroll.bounds.height)
        updateExteraPreviewRows(items: self.items, nodes: &self.nodes, container: self.rows, params: params)
        let size = CGSize(width: self.scroll.bounds.width, height: self.nodes.reduce(0) { $0 + $1.frame.height })
        self.scroll.contentSize = size
        self.rows.frame = CGRect(origin: .zero, size: size)
        var y: CGFloat = 0
        for node in self.nodes {
            node.isUserInteractionEnabled = false
            node.updateFrame(CGRect(x: 0, y: y, width: size.width, height: node.frame.height), within: size)
            y += node.frame.height
        }
    }
}

func updateExteraPreviewRows(items: [ListViewItem], nodes: inout [ListViewItemNode], container: ASDisplayNode, params: ListViewItemLayoutParams) {
    while nodes.count > items.count { nodes.removeLast().removeFromSupernode() }
    for index in items.indices {
        let item = items[index]
        let neighbors = ListViewItemNeighbors(previous: index > 0 ? items[index - 1].neighborDescriptor : nil,
            next: index + 1 < items.count ? items[index + 1].neighborDescriptor : nil)
        if nodes.indices.contains(index) {
            let node = nodes[index]
            item.updateNode(async: { $0() }, node: { node }, params: params, neighbors: neighbors, animation: .None) { layout, apply in
                node.contentSize = layout.contentSize
                node.insets = layout.insets
                node.frame = CGRect(origin: node.frame.origin, size: layout.size)
                apply(ListViewItemApply())
            }
        } else {
            var configuredNode: ListViewItemNode?
            item.nodeConfiguredForParams(async: { $0() }, params: params, synchronousLoads: true, neighbors: neighbors) { node, apply in
                apply().1(ListViewItemApply())
                configuredNode = node
            }
            if let node = configuredNode {
                nodes.append(node)
                container.addSubnode(node)
            }
        }
    }
}

final class ExteraConversationPreviewView: UIView {
    enum Sample { case conversation, messages, sticker }
    private static let bundledSticker: Data? = Bundle.main.url(forResource: "ExteraPreviewSticker", withExtension: "webp").flatMap { try? Data(contentsOf: $0) }
    private let scroll = UIScrollView()
    private let rows = ASDisplayNode()
    private var background: WallpaperBackgroundNode?
    private var nodes: [ListViewItemNode] = []
    private weak var context: AccountContext?
    private var sticker: TelegramMediaFile?
    private var availableReactions: AvailableReactions?
    private let reactionsDisposable = MetaDisposable()
    private var appearance: ExteraChatTheme = .inherited
    private var showReaction = true
    private var reactionSelected = false
    private var lastSize = CGSize.zero
    private var sample: Sample = .conversation

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.clipsToBounds = true
        self.scroll.contentInsetAdjustmentBehavior = .never
        self.scroll.showsVerticalScrollIndicator = false
        self.scroll.alwaysBounceVertical = false
        self.addSubview(self.scroll)
        self.rows.subnodeTransform = CATransform3DMakeRotation(.pi, 0, 0, 1)
        self.scroll.addSubview(self.rows.view)
    }

    required init?(coder: NSCoder) { return nil }

    deinit { self.reactionsDisposable.dispose() }

    func configure(context: AccountContext, appearance: ExteraChatTheme, showReaction: Bool, sample: Sample = .conversation) {
        if self.sample != sample {
            self.sample = sample
            self.nodes.forEach { $0.removeFromSupernode() }
            self.nodes.removeAll()
        }
        if self.context !== context {
            self.context = context
            self.background?.view.removeFromSuperview()
            self.background = nil
            for node in self.nodes { node.removeFromSupernode() }
            self.nodes.removeAll()
            self.sticker = nil
            self.availableReactions = nil
            self.reactionsDisposable.set((context.engine.stickers.availableReactions()
            |> take(1)
            |> deliverOnMainQueue).start(next: { [weak self] available in
                self?.availableReactions = available
                self?.updateMessages(animated: false)
            }))
        }
        if sample != .messages && self.sticker == nil { self.sticker = Self.loadSticker(context: context) }
        self.appearance = appearance
        self.showReaction = showReaction
        self.updateMessages(animated: self.lastSize == self.bounds.size)
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.scroll.frame = self.bounds
        if self.lastSize != self.bounds.size {
            self.lastSize = self.bounds.size
            self.updateMessages(animated: false)
        }
    }

    private static func loadSticker(context: AccountContext) -> TelegramMediaFile? {
        guard let data = bundledSticker else { return nil }
        let fileId: Int64 = -441_109_755_239
        let resource = LocalFileMediaResource(fileId: fileId)
        context.engine.resources.storeResourceData(id: EngineMediaResource.Id(resource.id), data: data, synchronous: true)
        return TelegramMediaFile(fileId: EngineMedia.Id(namespace: 0, id: fileId), partialReference: nil,
            resource: resource, previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil,
            mimeType: "image/webp", size: Int64(data.count),
            attributes: [.Sticker(displayText: "", packReference: nil, maskData: nil),
                         .ImageSize(size: PixelDimensions(width: 512, height: 512))], alternativeRepresentations: [])
    }

    private func updateMessages(animated: Bool) {
        guard let context = self.context, self.bounds.width > 72 else { return }
        let presentation = context.sharedContext.currentPresentationData.with { $0 }
        let strings = ExteraStrings(languageCode: presentation.strings.baseLanguageCode)
        var theme = presentation.theme
        var wallpaper = presentation.chatWallpaper
        if let palette = self.appearance.palette(dark: theme.overallDarkAppearance) {
            wallpaper = .color(palette.wallpaper)
            if let previewTheme = makePresentationTheme(mediaBox: context.sharedContext.accountManager.mediaBox,
                themeReference: .builtin(theme.overallDarkAppearance ? .night : .day), accentColor: UIColor(rgb: palette.accent),
                bubbleColors: [palette.outgoing], wallpaper: wallpaper) {
                theme = previewTheme.withExteraAppearance(theme.exteraAppearance ?? ExteraGlobalAppearance.current)
            }
        }

        let background: WallpaperBackgroundNode
        if let value = self.background {
            background = value
        } else {
            background = createWallpaperBackgroundNode(context: context, forChatDisplay: false)
            self.background = background
            self.scroll.insertSubview(background.view, at: 0)
        }
        background.update(wallpaper: wallpaper, animated: false)
        background.updateBubbleTheme(bubbleTheme: theme, bubbleCorners: presentation.chatBubbleCorners)

        let demoPeer = EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(1))
        let baseTime: Int32 = 45_000
        let stamp = EditedMessageAttribute(date: baseTime + 60, isHidden: false)
        let reactions = ReactionsMessageAttribute(canViewList: false, isTags: false,
            reactions: [MessageReaction(value: .builtin("❤️"), count: self.reactionSelected ? 2 : 1,
                chosenOrder: self.reactionSelected ? 0 : nil)], recentPeers: [], topPeers: [])
        func sample(id: Int32, outgoing: Bool, text: String, edited: Bool = false, media: [EngineMedia] = []) -> EngineMessage {
            return EngineMessage(stableId: UInt32(id), stableVersion: 0,
                id: EngineMessage.Id(peerId: demoPeer, namespace: 0, id: id),
                globallyUniqueId: nil, groupingKey: nil, groupInfo: nil, threadId: nil, timestamp: baseTime + id * 60,
                flags: outgoing ? [] : [.Incoming], tags: [], globalTags: [], localTags: [], customTags: [],
                forwardInfo: nil, author: nil, text: text, attributes: edited ? (self.showReaction ? [stamp, reactions] : [stamp]) : [], media: media,
                peers: [:], associatedMessages: [:], associatedMessageIds: [],
                associatedMedia: [:], associatedThreadInfo: nil, associatedStories: [:])
        }
        var samples = self.sample == .sticker ? [] : [
            sample(id: 1, outgoing: false, text: strings.text("Did you see the new theme? 👋", "Видел новую тему? 👋")),
            sample(id: 2, outgoing: true, text: strings.text("Yes, it looks great!", "Да, отлично выглядит!"),
                edited: true),
        ]
        if self.sample != .messages, let sticker = self.sticker {
            samples.append(sample(id: 3, outgoing: false, text: "", media: [.file(sticker)]))
        }

        let items = samples.reversed().map { message in
            context.sharedContext.makeChatMessagePreviewItem(context: context, messages: [message],
                theme: theme, strings: presentation.strings, wallpaper: wallpaper,
                fontSize: presentation.chatFontSize, chatBubbleCorners: presentation.chatBubbleCorners,
                dateTimeFormat: presentation.dateTimeFormat, nameOrder: presentation.nameDisplayOrder,
                forcedResourceStatus: nil, tapMessage: { [weak self] tapped in
                    guard tapped.id.id == 2, let self, self.showReaction else { return }
                    self.reactionSelected.toggle()
                    self.updateMessages(animated: true)
                }, clickThroughMessage: nil, backgroundNode: background, availableReactions: self.availableReactions, accountPeer: nil,
                isCentered: false, isPreview: true, isStandalone: false, rank: nil, rankRole: nil,
                isGiftMessageComposerPreview: false, activateGiftMessageInput: nil)
        }
        let params = ListViewItemLayoutParams(width: self.bounds.width, leftInset: 4, rightInset: 4,
            availableHeight: self.bounds.height)
        let transition: ContainedViewLayoutTransition = animated && !UIAccessibility.isReduceMotionEnabled
            ? .animated(duration: 0.22, curve: .easeInOut) : .immediate

        updateExteraPreviewRows(items: items, nodes: &self.nodes, container: self.rows, params: params)

        let height = max(self.bounds.height, self.nodes.reduce(16) { $0 + $1.frame.height })
        let size = CGSize(width: self.bounds.width, height: height)
        self.scroll.contentSize = size
        background.frame = CGRect(origin: .zero, size: size)
        background.updateLayout(size: size, displayMode: .aspectFill, transition: .immediate)
        self.rows.frame = CGRect(origin: .zero, size: size)
        var y = height - 8 - self.nodes.reduce(0) { $0 + $1.frame.height }
        for node in self.nodes {
            let frame = CGRect(x: 0, y: y, width: self.bounds.width, height: node.frame.height)
            node.updateFrame(frame, within: size, updateFrame: false)
            transition.updateFrame(node: node, frame: frame)
            y += node.frame.height
        }
    }
}
