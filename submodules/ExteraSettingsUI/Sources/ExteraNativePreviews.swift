import AccountContext
import AsyncDisplayKit
import ChatListHeaderComponent
import ChatListTitleView
import ComponentFlow
import Display
import ExteraSettings
import NavigationBarComponent
import TelegramCore
import TelegramPresentationData
import UIKit
import WallpaperBackgroundNode

final class ExteraChatHeaderPreviewView: UIView {
    private let bar = ComponentView<Empty>()
    private var render: ((ComponentTransition) -> Void)?

    func configure(context: AccountContext, title: String, centered: Bool, status: Bool, composeInMenu: Bool, compactCompose: Bool, blur: ExteraHeaderBlur) {
        self.render = { [weak self, weak context] transition in
            guard let self, let context, self.bounds.width > 60 else { return }
            let data = context.sharedContext.currentPresentationData.with { $0 }
            let drawer = ExteraNavigationAppearance().drawerMode != .tabs
            let menuImage = UIImage(systemName: "line.3.horizontal", withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .medium))
            let leading: NavigationBarComponent.Button.Content
            if drawer, let menuImage {
                leading = .image(menuImage.withRenderingMode(.alwaysTemplate))
            } else {
                leading = .text(title: data.strings.Common_Edit, isBold: false)
            }
            let titleContent = NetworkStatusTitle(text: title, activity: false, hasProxy: false, connectsViaProxy: false,
                isPasscodeSet: false, isManuallyLocked: false, peerStatus: status ? .premium : nil)
            let content = ChatListHeaderComponent.Content(title: title, titleComponent: nil, chatListTitle: titleContent,
                leftButton: .init(id: "previewEdit", content: leading, action: { _ in }),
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
                leftInset: 0, rightInset: 0, search: nil, activeSearch: nil,
                primaryContent: content, secondaryContent: nil, secondaryTransition: 0,
                preferCenteredTitle: centered, preferLeadingTitle: !centered, storySubscriptions: nil, storiesIncludeHidden: false,
                uploadProgress: [:], headerPanels: nil, tabsNode: nil, tabsNodeIsSearch: false,
                accessoryPanelContainer: nil, accessoryPanelContainerHeight: 0, edgeAppearance: material,
                activateSearch: { _ in }, openStatusSetup: { _ in }, allowAutomaticOrder: {})),
                environment: {}, containerSize: self.bounds.size)
            if let view = self.bar.view {
                if view.superview == nil {
                    view.isUserInteractionEnabled = false
                    self.addSubview(view)
                }
                transition.setFrame(view: view, frame: CGRect(origin: .zero, size: size))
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

final class ExteraConversationPreviewView: UIView {
    private static let bundledSticker: Data? = Bundle.main.url(forResource: "ExteraPreviewSticker", withExtension: "webp").flatMap { try? Data(contentsOf: $0) }
    private let scroll = UIScrollView()
    private let rows = ASDisplayNode()
    private var background: WallpaperBackgroundNode?
    private var nodes: [ListViewItemNode] = []
    private weak var context: AccountContext?
    private var sticker: TelegramMediaFile?
    private var appearance: ExteraChatTheme = .inherited
    private var showReaction = true
    private var reactionSelected = false
    private var lastSize = CGSize.zero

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

    func configure(context: AccountContext, appearance: ExteraChatTheme, showReaction: Bool) {
        if self.context !== context {
            self.context = context
            self.background?.view.removeFromSuperview()
            self.background = nil
            for node in self.nodes { node.removeFromSupernode() }
            self.nodes.removeAll()
            self.sticker = Self.loadSticker(context: context)
        }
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
        let fileId: Int64 = -441_109_755_238
        let resource = LocalFileMediaResource(fileId: fileId)
        context.engine.resources.storeResourceData(id: EngineMediaResource.Id(resource.id), data: data, synchronous: true)
        return TelegramMediaFile(fileId: EngineMedia.Id(namespace: 0, id: fileId), partialReference: nil,
            resource: resource, previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil,
            mimeType: "image/webp", size: Int64(data.count),
            attributes: [.Sticker(displayText: "", packReference: nil, maskData: nil),
                         .ImageSize(size: PixelDimensions(width: 512, height: 401))], alternativeRepresentations: [])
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
                theme = previewTheme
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
        var samples = [
            sample(id: 1, outgoing: false, text: strings.text("Did you see the new theme?", "Видел новую тему?")),
            sample(id: 2, outgoing: true, text: strings.text("Yes, it looks great!", "Да, отлично выглядит!"),
                edited: true),
        ]
        if let sticker = self.sticker {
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
                }, clickThroughMessage: nil, backgroundNode: background, availableReactions: nil, accountPeer: nil,
                isCentered: false, isPreview: true, isStandalone: false, rank: nil, rankRole: nil,
                isGiftMessageComposerPreview: false, activateGiftMessageInput: nil)
        }
        let params = ListViewItemLayoutParams(width: self.bounds.width, leftInset: 4, rightInset: 4,
            availableHeight: self.bounds.height)
        let transition: ContainedViewLayoutTransition = animated && !UIAccessibility.isReduceMotionEnabled
            ? .animated(duration: 0.22, curve: .easeInOut) : .immediate

        for index in items.indices {
            let item = items[index]
            let neighbors = ListViewItemNeighbors(previous: index > 0 ? items[index - 1].neighborDescriptor : nil,
                next: index + 1 < items.count ? items[index + 1].neighborDescriptor : nil)
            if self.nodes.indices.contains(index) {
                let node = self.nodes[index]
                item.updateNode(async: { $0() }, node: { node }, params: params, neighbors: neighbors, animation: .None) { layout, apply in
                    node.contentSize = layout.contentSize
                    node.insets = layout.insets
                    node.frame = CGRect(origin: node.frame.origin, size: layout.size)
                    apply(ListViewItemApply())
                }
            } else {
                item.nodeConfiguredForParams(async: { $0() }, params: params, synchronousLoads: true, neighbors: neighbors) { node, apply in
                    apply().1(ListViewItemApply())
                    self.nodes.append(node)
                    self.rows.addSubnode(node)
                }
            }
        }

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
