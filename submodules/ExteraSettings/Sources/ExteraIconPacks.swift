import UIKit

public enum ExteraBuiltInIconPack: Int, CaseIterable {
    case standard, solar, remix

    public func title(_ strings: ExteraStrings) -> String {
        switch self {
        case .standard: return strings.text("Default", "Стандартный")
        case .solar: return "Solar"
        case .remix: return "Remix"
        }
    }
}

private let assetIconRoles: [String: String] = [
    "Chat List/AddIcon": "add",
    "Chat List/AudioIcon": "music",
    "Chat List/CallIncomingIcon": "calls",
    "Chat List/CallOutgoingIcon": "calls",
    "Chat List/CallVideoIncomingIcon": "video",
    "Chat List/CallVideoOutgoingIcon": "video",
    "Chat List/ComposeIcon": "newChat",
    "Chat List/ForwardedIcon": "forward",
    "Chat List/InfoIcon": "help",
    "Chat List/NavigationMore": "more",
    "Chat List/NavigationShare": "share",
    "Chat List/PeerMutedIcon": "muted",
    "Chat List/PeerPinnedIcon": "pin",
    "Chat List/SearchIcon": "search",
    "Chat List/SearchInlineButtonIcon": "search",
    "Chat List/VoiceMessageIcon": "microphone",
    "Chat/Attach Menu/Camera": "camera",
    "Chat/Attach Menu/Cloud": "download",
    "Chat/Attach Menu/Link": "link",
    "Chat/Attach Menu/Location": "location",
    "Chat/Context Menu/Add": "add",
    "Chat/Context Menu/AddFolder": "folder",
    "Chat/Context Menu/AddMusic": "music",
    "Chat/Context Menu/AddUser": "contacts",
    "Chat/Context Menu/Archive": "folder",
    "Chat/Context Menu/Back": "back",
    "Chat/Context Menu/Call": "calls",
    "Chat/Context Menu/Camera": "camera",
    "Chat/Context Menu/Check": "check",
    "Chat/Context Menu/Copy": "copy",
    "Chat/Context Menu/Delete": "delete",
    "Chat/Context Menu/Download": "download",
    "Chat/Context Menu/DownloadTone": "download",
    "Chat/Context Menu/Edit": "newChat",
    "Chat/Context Menu/Fave": "bookmark",
    "Chat/Context Menu/File": "file",
    "Chat/Context Menu/Folder": "folder",
    "Chat/Context Menu/Forward": "forward",
    "Chat/Context Menu/Groups": "accounts",
    "Chat/Context Menu/Help": "help",
    "Chat/Context Menu/Image": "gallery",
    "Chat/Context Menu/Info": "help",
    "Chat/Context Menu/Link": "link",
    "Chat/Context Menu/Lock": "lock",
    "Chat/Context Menu/More": "more",
    "Chat/Context Menu/Muted": "muted",
    "Chat/Context Menu/Pause": "pause",
    "Chat/Context Menu/PhoneCall": "calls",
    "Chat/Context Menu/Pin": "pin",
    "Chat/Context Menu/Play": "play",
    "Chat/Context Menu/Privacy": "shield",
    "Chat/Context Menu/Reactions": "heart",
    "Chat/Context Menu/Reply": "reply",
    "Chat/Context Menu/Save": "download",
    "Chat/Context Menu/Schedule": "schedule",
    "Chat/Context Menu/Search": "search",
    "Chat/Context Menu/Settings": "settings",
    "Chat/Context Menu/Share": "share",
    "Chat/Context Menu/SoundOff": "muted",
    "Chat/Context Menu/SoundOn": "bell",
    "Chat/Context Menu/Statistics": "statistics",
    "Chat/Context Menu/Time": "time",
    "Chat/Context Menu/Timer": "time",
    "Chat/Context Menu/Translate": "translate",
    "Chat/Context Menu/User": "contacts",
    "Chat/Context Menu/VideoCall": "video",
    "Chat/Context Menu/VoiceChat": "microphone",
    "Chat/Input/Text/AccessoryIconKeyboard": "keyboard",
    "Chat/Input/Text/AccessoryIconSchedule": "schedule",
    "Chat/Input/Text/IconAttachment": "attachment",
    "Chat/Input/Text/IconForward": "forward",
    "Chat/Input/Text/IconForwardSend": "forward",
    "Chat/Input/Text/IconMicrophone": "microphone",
    "Chat/Input/Text/IconVideo": "video",
    "Chat/Input/Text/SendIcon": "send",
    "Components/Close": "close",
    "Components/Search Bar/Clear": "close",
    "Components/Search Bar/Loupe": "search",
    "GlobalMusicPlayer/Next": "next",
    "GlobalMusicPlayer/OrderRandom": "shuffle",
    "GlobalMusicPlayer/Pause": "pause",
    "GlobalMusicPlayer/Play": "play",
    "GlobalMusicPlayer/Previous": "previous",
    "GlobalMusicPlayer/Repeat": "repeat",
    "GlobalMusicPlayer/RepeatOne": "repeatOne",
    "GlobalMusicPlayer/Share": "share",
    "Item List/Icons/Add": "add",
    "Item List/Icons/Appearance": "extera",
    "Item List/Icons/Brush": "extera",
    "Item List/Icons/Chat": "chats",
    "Item List/Icons/Clock": "time",
    "Item List/Icons/Data": "statistics",
    "Item List/Icons/Devices": "device",
    "Item List/Icons/Download": "download",
    "Item List/Icons/File": "file",
    "Item List/Icons/Folder": "folder",
    "Item List/Icons/Group": "accounts",
    "Item List/Icons/Language": "translate",
    "Item List/Icons/Link": "link",
    "Item List/Icons/Location": "location",
    "Item List/Icons/Member": "contacts",
    "Item List/Icons/Members": "accounts",
    "Item List/Icons/Messages": "chats",
    "Item List/Icons/Microphone": "microphone",
    "Item List/Icons/Notifications": "bell",
    "Item List/Icons/Phone": "calls",
    "Item List/Icons/Photo": "gallery",
    "Item List/Icons/Pie": "statistics",
    "Item List/Icons/Privacy": "shield",
    "Item List/Icons/Profile": "contacts",
    "Item List/Icons/Proxy": "shield",
    "Item List/Icons/Reactions": "heart",
    "Item List/Icons/SavedMessages": "bookmark",
    "Item List/Icons/Settings": "settings",
    "Item List/Icons/Share": "share",
    "Item List/Icons/Shuffle": "shuffle",
    "Item List/Icons/Stats": "statistics",
    "Item List/Icons/Support": "help",
    "Item List/Icons/Translation": "translate",
    "Item List/Icons/Video": "video",
    "Media Gallery/Close": "close",
    "Navigation/Add": "add",
    "Navigation/Back": "back",
    "Navigation/Close": "close",
    "Navigation/Done": "check",
    "Navigation/Question": "help",
    "Navigation/Search": "search",
    "Navigation/Share": "share",
    "Peer Info/ButtonAddMember": "add",
    "Peer Info/ButtonCall": "calls",
    "Peer Info/ButtonMessage": "chats",
    "Peer Info/ButtonMore": "more",
    "Peer Info/ButtonMute": "muted",
    "Peer Info/ButtonSearch": "search",
    "Peer Info/ButtonUnmute": "bell",
    "Peer Info/ButtonVideo": "video",
    "Peer Info/ButtonVoiceChat": "microphone",
    "Peer Info/SaveMusic": "music",
    "Peer Info/SavedMusic": "music",
    "Settings/EditTheme": "extera",
    "Settings/Refresh": "repeat",
    "Settings/SetAvatar": "gallery",
    "Settings/SetUsername": "newChat",
]
private let customIconRoles = Set(assetIconRoles.values).union(ExteraDrawerItem.allCases.map(\.rawValue))

public struct ExteraCustomIconPack: Codable, Equatable {
    public let id: UUID
    public let name: String
    public let symbols: [String: String]

    public func validated() -> Self? {
        let name = self.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...36).contains(name.count), name.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }),
              !self.symbols.isEmpty, self.symbols.count <= customIconRoles.count else { return nil }
        for (role, symbol) in self.symbols {
            guard customIconRoles.contains(role), (1...64).contains(symbol.utf8.count),
                  symbol.utf8.allSatisfy({ $0 == 46 || (48...57).contains($0) || (97...122).contains($0) }),
                  UIImage(systemName: symbol) != nil else { return nil }
        }
        return Self(id: self.id, name: name, symbols: self.symbols)
    }
}

public enum ExteraIconPack: Equatable {
    case builtIn(ExteraBuiltInIconPack)
    case custom(ExteraCustomIconPack)

    public init(store: ExteraSettingsStore = .shared) {
        if store.value(for: ExteraPreferences.iconPack) == 3,
           let id = store.value(for: ExteraPreferences.activeCustomIconPack),
           let pack = store.value(for: ExteraPreferences.customIconPacks).first(where: { $0.id == id }) {
            self = .custom(pack)
        } else {
            self = .builtIn(ExteraBuiltInIconPack(rawValue: store.value(for: ExteraPreferences.iconPack)) ?? .standard)
        }
    }

    private func image(forRole role: String) -> UIImage? {
        let image: UIImage?
        switch self {
        case .builtIn(.standard): return nil
        case .builtIn(.solar): image = UIImage(named: "ExteraSolar-" + role)
        case .builtIn(.remix): image = UIImage(named: "ExteraRemix-" + role)
        case let .custom(pack):
            image = pack.symbols[role].flatMap { UIImage(systemName: $0, withConfiguration: UIImage.SymbolConfiguration(pointSize: 21, weight: .regular)) }
        }
        return image?.withRenderingMode(.alwaysTemplate)
    }

    public func image(_ role: ExteraDrawerItem) -> UIImage? {
        return self.image(forRole: role.rawValue)
    }

    public var navigationMenuImage: UIImage? {
        return self.image(forRole: "menu") ?? UIImage(systemName: "line.3.horizontal",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .medium))
    }

    public func replacementImage(forAsset name: String) -> UIImage? {
        return assetIconRoles[name].flatMap { self.image(forRole: $0) }
    }

    public func makeBundleIconProvider() -> ((String, UIImage) -> UIImage?)? {
        guard self != .builtIn(.standard) else { return nil }
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = assetIconRoles.count
        return { name, original in
            guard let role = assetIconRoles[name], original.size.width > 0, original.size.height > 0 else { return nil }
            let key = "\(name):\(original.size.width):\(original.size.height):\(original.scale)" as NSString
            if let cached = cache.object(forKey: key) { return cached }
            guard let image = self.image(forRole: role), image.size.width > 0, image.size.height > 0 else { return nil }

            let format = UIGraphicsImageRendererFormat()
            format.scale = original.scale
            format.opaque = false
            let size = original.size
            let scale = min(size.width / image.size.width, size.height / image.size.height)
            let iconSize = CGSize(width: scale * image.size.width, height: scale * image.size.height)
            let rect = CGRect(x: (size.width - iconSize.width) / 2, y: (size.height - iconSize.height) / 2,
                width: iconSize.width, height: iconSize.height)
            let icon = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                image.withRenderingMode(.alwaysOriginal).draw(in: rect)
            }.withAlignmentRectInsets(original.alignmentRectInsets).withRenderingMode(original.renderingMode)
            let result = original.flipsForRightToLeftLayoutDirection ? icon.imageFlippedForRightToLeftLayoutDirection() : icon
            cache.setObject(result, forKey: key)
            return result
        }
    }

    public func image(_ tab: ExteraTab) -> UIImage? {
        guard let role = ExteraDrawerItem(rawValue: tab.rawValue) else { return nil }
        return self.image(role)
    }
}
