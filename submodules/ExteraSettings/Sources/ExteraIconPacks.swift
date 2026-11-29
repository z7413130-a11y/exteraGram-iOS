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
    "Chat List/ComposeIcon": "newChat",
    "Chat List/SearchIcon": "search",
    "Navigation/Search": "search",
    "Navigation/Close": "close",
    "Peer Info/ButtonSearch": "search",
    "Peer Info/ButtonCall": "calls",
    "Peer Info/ButtonVideo": "video",
    "Item List/Icons/Profile": "contacts",
    "Settings/SetAvatar": "gallery",
    "Settings/SetUsername": "newChat",
    "Chat/Context Menu/Reply": "reply",
    "Chat/Context Menu/Forward": "forward",
    "Chat/Context Menu/Delete": "delete",
    "Chat/Context Menu/Copy": "copy",
    "Chat/Context Menu/Search": "search",
    "Chat/Context Menu/Play": "play",
    "Chat/Context Menu/Pause": "pause",
    "Chat/Input/Text/IconAttachment": "attachment",
    "Chat/Input/Text/IconMicrophone": "microphone",
    "Chat/Input/Text/IconVideo": "video",
    "GlobalMusicPlayer/Play": "play",
    "GlobalMusicPlayer/Pause": "pause",
    "Media Gallery/Close": "close",
    "Components/Close": "close",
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

    public func makeBundleIconProvider() -> ((String, UIImage) -> UIImage?)? {
        guard self != .builtIn(.standard) else { return nil }
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = assetIconRoles.count
        return { name, original in
            guard let role = assetIconRoles[name], original.size.width > 0, original.size.height > 0 else { return nil }
            let key = name as NSString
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
