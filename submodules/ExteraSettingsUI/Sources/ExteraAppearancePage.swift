import Display
import ExteraSettings
import TelegramPresentationData
import UIKit

enum ExteraAppearancePage: Int, CaseIterable {
    case avatars
    case chatList
    case header
    case folders
    case navigation
    case appIcons
    case messages
    case pills
    case menuMaterials
    case typography
    case motion
    case icons
    case chatThemes
    case style
    case geometry

    func title(_ strings: ExteraStrings) -> String {
        switch self {
        case .avatars: return strings.text("Avatars", "Аватарки")
        case .chatList: return strings.text("Chat list", "Список чатов")
        case .header: return strings.text("Top bar", "Верхняя панель")
        case .folders: return strings.text("Chat folders", "Папки чатов")
        case .navigation: return strings.text("Navigation", "Навигация")
        case .appIcons: return strings.text("App icons", "Иконки приложения")
        case .messages: return strings.text("Messages and stickers", "Сообщения и стикеры")
        case .pills: return "Pill Stack"
        case .menuMaterials: return strings.text("Glass and context menus", "Стекло и контекстные меню")
        case .typography: return strings.text("Fonts and emoji", "Шрифты и эмодзи")
        case .motion: return strings.text("Animations", "Анимации")
        case .icons: return strings.text("Icon packs", "Наборы иконок")
        case .chatThemes: return strings.text("Chat themes", "Темы чатов")
        case .style: return strings.text("Interface styles", "Стили интерфейса")
        case .geometry: return strings.text("Interface geometry", "Геометрия интерфейса")
        }
    }

    private static let pageIcons: [ExteraAppearancePage: UIImage] = {
        let symbols: [(ExteraAppearancePage, String, UIColor)] = [
            (.avatars, "person.crop.circle", UIColor(rgb: 0x6257C8)),
            (.chatList, "bubble.left.and.bubble.right", UIColor(rgb: 0x2672C9)),
            (.header, "rectangle.topthird.inset.filled", UIColor(rgb: 0x177D9F)),
            (.folders, "folder.fill", UIColor(rgb: 0x227DB7)),
            (.navigation, "rectangle.bottomthird.inset.filled", UIColor(rgb: 0x5862C7)),
            (.messages, "text.bubble.fill", UIColor(rgb: 0x238555)),
            (.pills, "capsule.fill", UIColor(rgb: 0x804EB6)),
            (.menuMaterials, "rectangle.on.rectangle", UIColor(rgb: 0x536E98)),
            (.typography, "textformat", UIColor(rgb: 0x9B4FAA)),
            (.motion, "waveform", UIColor(rgb: 0xB96226)),
            (.icons, "square.grid.2x2", UIColor(rgb: 0x386AC1)),
            (.style, "paintpalette.fill", UIColor(rgb: 0xA94978)),
            (.geometry, "square.dashed", UIColor(rgb: 0x257E81)),
        ]
        var icons: [ExteraAppearancePage: UIImage] = [:]
        for (page, name, color) in symbols {
            let glyph = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold))
                ?? UIImage(systemName: "square", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold))
            icons[page] = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 30)).image { _ in
                color.setFill()
                UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 30, height: 30), cornerRadius: 8).fill()
                if let glyph {
                    glyph.withTintColor(.white, renderingMode: .alwaysOriginal).draw(
                        at: CGPoint(x: (30 - glyph.size.width) / 2, y: (30 - glyph.size.height) / 2))
                }
            }.withRenderingMode(.alwaysOriginal)
        }
        return icons
    }()

    var icon: UIImage? { Self.pageIcons[self] }

    func preview(store: ExteraSettingsStore, strings: ExteraStrings) -> ExteraLivePreview? {
        switch self {
        case .avatars:
            return .avatars(ExteraAppearance.avatarCornerFraction,
                store.value(for: ExteraPreferences.singleCornerRadius),
                store.value(for: ExteraPreferences.gooeyAvatarAnimation))
        case .chatList:
            return .chatList(stories: !store.value(for: ExteraPreferences.hideStories),
                search: !store.value(for: ExteraPreferences.hideDialogsSearchBar),
                dividers: !ExteraAppearance.hidesDividers, counters: !ExteraAppearance.hidesUnreadCounters,
                snow: store.value(for: ExteraPreferences.forceSnow),
                senderAvatars: store.value(for: ExteraPreferences.senderMiniAvatars))
        case .header:
            let title = ExteraChatListTitle(rawValue: store.value(for: ExteraPreferences.titleText)) ?? .chats
            return .header(title: title.title(strings), centered: ExteraChatTitlePlacement(store: store) == .center,
                status: !store.value(for: ExteraPreferences.hideActionBarStatus),
                composeInMenu: store.value(for: ExteraPreferences.hideFloatingButton),
                compactCompose: store.value(for: ExteraPreferences.squareFab),
                blur: ExteraHeaderBlur(store: store))
        case .folders:
            return .folders(ExteraFolderIcons(rawValue: store.value(for: ExteraPreferences.tabIcons)) ?? .text,
                ExteraFolderCounters(rawValue: store.value(for: ExteraPreferences.tabCounterMode)) ?? .all,
                hideAll: store.value(for: ExteraPreferences.hideAllChats))
        case .navigation:
            let config = ExteraNavigationAppearance(store: store)
            return .interface(config)
        case .messages:
            return .messages(scale: ExteraAppearance.stickerScale,
                shape: ExteraStickerShape(rawValue: store.value(for: ExteraPreferences.stickerShape)) ?? .standard,
                time: ExteraStickerTime(rawValue: store.value(for: ExteraPreferences.stickerTimeMode)) ?? .standard,
                tails: !store.value(for: ExteraPreferences.removeMessageTail),
                editedIcon: store.value(for: ExteraPreferences.replaceEditedWithIcon),
                reactions: !store.value(for: ExteraPreferences.hideReactionsInPrivateChats))
        case .typography: return .typography(store.value(for: ExteraPreferences.typography).normalized)
        case .motion: return .motion(ExteraMotion(store: store))
        case .geometry: return .geometry(ExteraGlobalAppearance(store: store))
        case .icons, .style: return .interface(ExteraNavigationAppearance(store: store, previewingBoth: true))
        case .chatThemes: return .chatTheme(.inherited)
        case .appIcons, .pills, .menuMaterials:
            return nil
        }
    }
}
