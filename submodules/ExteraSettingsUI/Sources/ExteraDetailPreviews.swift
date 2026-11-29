import AccountContext
import AsyncDisplayKit
import Display
import ExteraSettings
import ItemListUI
import UIKit

final class ExteraMessageStylesPreviewView: UIView {
    private let messages = ExteraConversationPreviewView(frame: .zero)
    private let sticker = ExteraConversationPreviewView(frame: .zero)
    private let messagesTitle = UILabel()
    private let stickerTitle = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        for (title, sample) in [(self.messagesTitle, self.messages), (self.stickerTitle, self.sticker)] {
            title.font = .preferredFont(forTextStyle: .subheadline)
            title.accessibilityTraits = .header
            self.addSubview(title)
            sample.layer.cornerCurve = .continuous
            self.addSubview(sample)
        }
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, data: ItemListPresentationData, strings: ExteraStrings, reactions: Bool) {
        self.messagesTitle.text = strings.text("Messages", "Сообщения")
        self.stickerTitle.text = strings.text("Sticker", "Стикер")
        let appearance = data.theme.exteraAppearance ?? ExteraGlobalAppearance.current
        for (title, view) in [(self.messagesTitle, self.messages), (self.stickerTitle, self.sticker)] {
            title.textColor = data.theme.list.itemSecondaryTextColor
            view.layer.cornerRadius = appearance.sectionCornerRadius(12)
        }
        self.messages.configure(context: context, appearance: .inherited, showReaction: reactions, sample: .messages)
        self.sticker.configure(context: context, appearance: .inherited, showReaction: false, sample: .sticker)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = self.bounds.width
        let inset: CGFloat = 8
        let titleHeight: CGFloat = 24
        // Reserve enough room for the largest sticker and its date; taller messages remain scrollable.
        let messagesHeight = min(132, max(80, self.bounds.height - 2 * titleHeight - 258))
        self.messagesTitle.frame = CGRect(x: inset, y: 0, width: max(1, width - inset * 2), height: titleHeight)
        self.messages.frame = CGRect(x: 0, y: titleHeight, width: width, height: messagesHeight)
        self.stickerTitle.frame = CGRect(x: inset, y: self.messages.frame.maxY + 4, width: max(1, width - inset * 2), height: titleHeight)
        let stickerY = self.stickerTitle.frame.maxY
        self.sticker.frame = CGRect(x: 0, y: stickerY, width: width, height: max(1, self.bounds.height - stickerY))
    }
}

final class ExteraTypographyPreviewView: UIView {
    private let stack = UIStackView()
    private let title = UILabel()
    private let body = UILabel()
    private let caption = UILabel()
    private let conversation = ExteraConversationPreviewView(frame: .zero)

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.stack.axis = .vertical
        self.stack.spacing = 5
        for label in [self.title, self.body, self.caption] {
            label.numberOfLines = 0
            self.stack.addArrangedSubview(label)
        }
        self.title.accessibilityTraits = .header
        self.addSubview(self.stack)
        self.addSubview(self.conversation)
    }

    required init?(coder: NSCoder) { return nil }

    func configure(context: AccountContext, typography: ExteraTypography, data: ItemListPresentationData, strings: ExteraStrings) {
        let list = data.theme.list
        let samples: [(UILabel, String, UIFont, UIFont.Weight, UIColor)] = [
            (self.title, strings.text("Typography", "Типографика"), Font.semibold(22), .semibold, list.itemPrimaryTextColor),
            (self.body, strings.text("This is how normal text looks.", "Так выглядит обычный текст."), Font.regular(16), .regular, list.itemPrimaryTextColor),
            (self.caption, strings.text("Caption 👋 ☕ ❤️", "Подпись 👋 ☕ ❤️"), Font.regular(13), .regular, list.itemSecondaryTextColor),
        ]
        for (label, text, font, weight, color) in samples {
            label.attributedText = typography.emojiStyle.applying(to: NSAttributedString(string: text, font: typography.font(font, weight: weight), textColor: color))
        }
        self.conversation.configure(context: context, appearance: .inherited, showReaction: false, sample: .messages)
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = max(1, self.bounds.width - 24)
        let height = self.stack.systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
        self.stack.frame = CGRect(x: 12, y: 4, width: width, height: height)
        let chatY = self.stack.frame.maxY + 10
        self.conversation.frame = CGRect(x: 0, y: chatY, width: self.bounds.width, height: max(1, self.bounds.height - chatY))
    }
}

final class ExteraGeometryPreviewView: UIView {
    private let scroll = UIScrollView()
    private let rows = ASDisplayNode()
    private let button = UIButton(type: .system)
    private var nodes: [ListViewItemNode] = []
    private var items: [ListViewItem] = []
    private var appearance = ExteraGlobalAppearance.current

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.scroll.contentInsetAdjustmentBehavior = .never
        self.scroll.addSubview(self.rows.view)
        self.scroll.addSubview(self.button)
        self.addSubview(self.scroll)
    }

    required init?(coder: NSCoder) { return nil }

    func configure(appearance: ExteraGlobalAppearance, data: ItemListPresentationData, strings: ExteraStrings) {
        self.appearance = appearance
        let theme = data.theme
        let style: ItemListSystemStyle = appearance.style == .classic ? .legacy : .glass
        self.backgroundColor = theme.list.blocksBackgroundColor
        var items: [ListViewItem] = []
        if appearance.geometry.sectionHeaders {
            items.append(ItemListSectionHeaderItem(presentationData: data,
                text: strings.text("Example section", "Пример секции"), sectionId: 0))
        }
        items.append(ItemListDisclosureItem(presentationData: data, systemStyle: style,
            title: strings.text("Section row", "Строка секции"), label: "", sectionId: 0, style: .blocks, action: nil))
        items.append(ItemListSwitchItem(presentationData: data, systemStyle: style,
            title: strings.text("Switch", "Переключатель"), value: true, maximumNumberOfLines: 0, sectionId: 0, style: .blocks, updated: { _ in }))
        items.append(ItemListDisclosureItem(presentationData: data, systemStyle: style,
            title: strings.text("Next section", "Следующая секция"), label: "", sectionId: 1, style: .blocks, action: nil))
        // A separate header changes the node type at index 0.
        if items.count != self.items.count {
            self.nodes.forEach { $0.removeFromSupernode() }
            self.nodes.removeAll()
        }
        self.items = items
        self.button.setTitle(strings.text("Example button", "Пример кнопки"), for: .normal)
        self.button.setTitleColor(theme.list.itemAccentColor, for: .normal)
        self.button.backgroundColor = theme.list.itemAccentColor.withAlphaComponent(0.12)
        self.button.layer.cornerCurve = .continuous
        self.button.isUserInteractionEnabled = false
        self.button.accessibilityTraits = .staticText
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard self.bounds.width > 60 else { return }
        let size = self.bounds.size
        let params = ListViewItemLayoutParams(width: size.width, leftInset: 0, rightInset: 0, availableHeight: size.height)
        updateExteraPreviewRows(items: self.items, nodes: &self.nodes, container: self.rows, params: params)
        var y: CGFloat = 0
        for node in self.nodes {
            y += node.insets.top
            node.isUserInteractionEnabled = false
            node.updateFrame(CGRect(x: 0, y: y, width: size.width, height: node.contentSize.height), within: size)
            y += node.contentSize.height + node.insets.bottom
        }
        self.scroll.frame = self.bounds
        let inset = self.appearance.horizontalInset(18)
        let buttonHeight: CGFloat = 38
        self.button.frame = CGRect(x: inset, y: y + 3,
            width: max(1, size.width - inset * 2), height: buttonHeight)
        self.button.layer.cornerRadius = self.appearance.controlRadius(19, height: buttonHeight)
        self.rows.frame = CGRect(x: 0, y: 0, width: size.width, height: y)
        self.scroll.contentSize = CGSize(width: size.width, height: self.button.frame.maxY + 4)
        self.scroll.isScrollEnabled = self.scroll.contentSize.height > size.height
    }
}

final class ExteraPillPreviewView: UIView {
    private let pills = ExteraPillStrip(frame: .zero)
    private let tabs = ExteraFolderTabsPreviewView()
    private let header = UILabel()
    private let empty = UILabel()
    private var configuration = ExteraPillConfiguration()

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.header.font = .preferredFont(forTextStyle: .headline)
        self.header.accessibilityTraits = .header
        self.empty.font = .preferredFont(forTextStyle: .footnote)
        self.empty.numberOfLines = 2
        self.empty.textAlignment = .center
        self.addSubview(self.header)
        self.addSubview(self.tabs)
        self.addSubview(self.pills)
        self.addSubview(self.empty)
    }

    required init?(coder: NSCoder) { return nil }

    func configure(_ configuration: ExteraPillConfiguration, context: AccountContext?, data: ItemListPresentationData, strings: ExteraStrings) {
        self.configuration = configuration
        let theme = data.theme
        self.backgroundColor = theme.chatList.backgroundColor
        self.header.text = ExteraTab.chats.title(strings)
        self.header.textColor = theme.list.itemPrimaryTextColor
        self.empty.text = strings.text("Enable a widget to preview it", "Включи виджет для предпросмотра")
        self.empty.textColor = theme.list.itemSecondaryTextColor
        let isEmpty = configuration.widgets.isEmpty
        self.empty.isHidden = !isEmpty
        self.pills.isHidden = isEmpty
        if let context {
            let store = ExteraSettingsStore.shared
            self.tabs.configure(context: context, mode: ExteraFolderIcons(rawValue: store.value(for: ExteraPreferences.tabIcons)) ?? .text,
                counters: ExteraFolderCounters(rawValue: store.value(for: ExteraPreferences.tabCounterMode)) ?? .all,
                hideAll: store.value(for: ExteraPreferences.hideAllChats))
        }
        let reorder: ((ExteraPill, ExteraPill) -> Void)? = configuration.widgets.count > 1 ? { source, target in
            let store = ExteraSettingsStore.shared
            var updated = store.value(for: ExteraPreferences.pillStack).normalized
            updated.move(source, toPositionOf: target)
            store.set(updated, for: ExteraPreferences.pillStack)
        } : nil
        self.pills.update(configuration: configuration, language: data.strings.baseLanguageCode,
            foreground: theme.list.itemPrimaryTextColor, accent: theme.list.itemAccentColor,
            surface: theme.list.itemBlocksBackgroundColor, dark: theme.overallDarkAppearance,
            proxyEnabled: nil, active: true, permitRequests: false, reorder: reorder, selecting: { _ in })
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = self.bounds.width
        let capsuleHeight = CGFloat(self.configuration.capsuleHeight) + 8
        let headerHeight: CGFloat = 38
        let tabHeight: CGFloat = 48
        self.header.frame = CGRect(x: 12, y: 0, width: max(1, width - 24), height: headerHeight)
        let tabsY = headerHeight + (self.configuration.aboveFolders ? capsuleHeight : 0)
        self.tabs.frame = CGRect(x: 0, y: tabsY, width: width, height: tabHeight)
        let pillsY = headerHeight + (self.configuration.aboveFolders ? 0 : tabHeight)
        self.pills.frame = CGRect(x: 0, y: pillsY, width: width, height: capsuleHeight)
        self.empty.frame = self.pills.frame
    }
}
