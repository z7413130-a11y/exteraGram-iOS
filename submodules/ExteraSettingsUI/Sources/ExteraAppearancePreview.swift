import AccountContext
import Display
import ExteraSettings
import ItemListUI
import SwiftSignalKit
import UIKit

enum ExteraLivePreview: Equatable {
    case avatars(CGFloat, Bool, Bool)
    case chatList(stories: Bool, search: Bool, dividers: Bool, counters: Bool, snow: Bool, senderAvatars: Bool)
    case header(title: String, centered: Bool, status: Bool, composeInMenu: Bool, compactCompose: Bool, blur: ExteraHeaderBlur)
    case folders(ExteraFolderIcons, ExteraFolderCounters, hideAll: Bool)
    case interface(ExteraNavigationAppearance)
    case menu(ExteraMenuAppearance, ExteraMenuOutline)
    case typography(ExteraTypography)
    case chatTheme(ExteraChatTheme)
    case motion(ExteraMotion)
    case messages(scale: CGFloat, shape: ExteraStickerShape, time: ExteraStickerTime, tails: Bool, editedIcon: Bool, reactions: Bool)
    case pills(ExteraPillConfiguration)
    case geometry(ExteraGlobalAppearance)

    var height: CGFloat {
        switch self {
        case .pills(let config): return CGFloat(config.capsuleHeight) + 134
        case .header, .folders: return 98
        case .geometry: return 268
        case .interface: return 278
        case .menu: return 330
        case .motion: return 240
        case .chatList: return 306
        case .messages: return 478
        case .typography: return 348
        case .chatTheme: return 302
        case .avatars: return 148
        }
    }
}

struct ExteraPreviewAccount: Equatable {
    let context: AccountContext

    static func == (lhs: Self, rhs: Self) -> Bool {
        return lhs.context === rhs.context
    }
}

final class ExteraAppearancePreviewItem: ListViewItem {
    let neighborDescriptor: AnyEquatable = .noNeighborInfluence
    let preview: ExteraLivePreview
    let presentationData: ItemListPresentationData
    let approximateHeight: CGFloat
    let account: ExteraPreviewAccount?

    init(preview: ExteraLivePreview, presentationData: ItemListPresentationData, account: ExteraPreviewAccount?) {
        self.account = account
        self.preview = preview
        self.presentationData = presentationData
        self.approximateHeight = preview.height
    }

    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, neighbors: ListViewItemNeighbors, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        Queue.mainQueue().async {
            let node = ExteraAppearancePreviewNode()
            node.contentSize = CGSize(width: params.width, height: self.approximateHeight)
            completion(node, { (nil, { _ in node.apply(self, params: params) }) })
        }
    }

    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, neighbors: ListViewItemNeighbors, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            let layout = ListViewItemNodeLayout(contentSize: CGSize(width: params.width, height: self.approximateHeight), insets: .zero)
            completion(layout, { _ in (node() as? ExteraAppearancePreviewNode)?.apply(self, params: params) })
        }
    }
}

private final class ExteraAppearancePreviewNode: ListViewItemNode {
    private let host = UIView()
    private var content: UIView?

    init() { super.init(layerBacked: false) }

    func apply(_ item: ExteraAppearancePreviewItem, params: ListViewItemLayoutParams) {
        if self.host.superview == nil { self.view.addSubview(self.host) }
        self.host.frame = CGRect(x: params.leftInset + 16, y: 8,
            width: max(1, params.width - params.leftInset - params.rightInset - 32), height: item.approximateHeight - 16)
        let appearance = item.presentationData.theme.exteraAppearance ?? ExteraGlobalAppearance.current
        self.host.layer.cornerRadius = appearance.sectionCornerRadius(18)
        self.host.layer.cornerCurve = .continuous
        self.host.clipsToBounds = true
        let list = item.presentationData.theme.list
        self.host.backgroundColor = list.itemBlocksBackgroundColor
        let strings = ExteraStrings(languageCode: item.presentationData.strings.baseLanguageCode)

        let newContent: UIView
        switch item.preview {
        case let .pills(configuration):
            let preview = (self.content as? ExteraPillPreviewView) ?? ExteraPillPreviewView(frame: .zero)
            preview.configure(configuration, context: item.account?.context, data: item.presentationData, strings: strings)
            newContent = preview
        case let .avatars(fraction, uniform, animate):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraAvatarPreviewView) ?? ExteraAvatarPreviewView(frame: .zero)
            preview.configure(context: account.context, rounding: fraction, uniform: uniform, animate: animate)
            newContent = preview
        case let .chatList(stories, search, _, _, snow, _):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraNativeChatListPreviewView) ?? ExteraNativeChatListPreviewView(frame: .zero)
            preview.configure(context: account.context, stories: stories, search: search, snow: snow)
            newContent = preview
        case let .motion(motion):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraMotionPreviewView) ?? ExteraMotionPreviewView(frame: .zero)
            preview.configure(context: account.context, motion: motion, presentation: item.presentationData, strings: strings)
            newContent = preview
        case let .chatTheme(theme):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraConversationPreviewView) ?? ExteraConversationPreviewView(frame: .zero)
            preview.configure(context: account.context, appearance: theme,
                showReaction: !ExteraSettingsStore.shared.value(for: ExteraPreferences.hideReactionsInPrivateChats))
            newContent = preview
        case let .typography(typography):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraTypographyPreviewView) ?? ExteraTypographyPreviewView(frame: .zero)
            preview.configure(context: account.context, typography: typography, data: item.presentationData, strings: strings)
            newContent = preview
        case let .header(title, centered, status, composeInMenu, compactCompose, blur):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraChatHeaderPreviewView) ?? ExteraChatHeaderPreviewView(frame: .zero)
            preview.configure(context: account.context, title: title, centered: centered, status: status,
                composeInMenu: composeInMenu, compactCompose: compactCompose, blur: blur)
            newContent = preview
        case let .folders(mode, counters, hideAll):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraFolderTabsPreviewView) ?? ExteraFolderTabsPreviewView(frame: .zero)
            preview.configure(context: account.context, mode: mode, counters: counters, hideAll: hideAll)
            newContent = preview
        case let .interface(config):
            let preview = (self.content as? ExteraInterfacePreviewView) ?? ExteraInterfacePreviewView(frame: .zero)
            preview.configure(config: config, data: item.presentationData, strings: strings, account: item.account?.context)
            newContent = preview
        case let .menu(menu, outline):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraContextMenuPreviewView) ?? ExteraContextMenuPreviewView(frame: .zero)
            preview.configure(context: account.context, strings: strings, appearance: menu, outline: outline)
            newContent = preview
        case let .messages(_, _, _, _, _, reactions):
            guard let account = item.account else { return }
            let preview = (self.content as? ExteraMessageStylesPreviewView) ?? ExteraMessageStylesPreviewView(frame: .zero)
            preview.configure(context: account.context, data: item.presentationData, strings: strings, reactions: reactions)
            newContent = preview
        case let .geometry(geometry):
            let preview = (self.content as? ExteraGeometryPreviewView) ?? ExteraGeometryPreviewView(frame: .zero)
            preview.configure(appearance: geometry, data: item.presentationData, strings: strings)
            newContent = preview
        }

        let layout = self.host.bounds.insetBy(dx: 10, dy: 10)
        newContent.frame = layout
        if self.content !== newContent {
            let oldContent = self.content
            self.content = newContent
            self.host.addSubview(newContent)
            if let oldContent, self.view.window != nil, !UIAccessibility.isReduceMotionEnabled {
                newContent.alpha = 0
                UIView.animate(withDuration: 0.18, animations: {
                    newContent.alpha = 1
                    oldContent.alpha = 0
                }, completion: { _ in oldContent.removeFromSuperview() })
            } else {
                oldContent?.removeFromSuperview()
            }
        }
    }
}
