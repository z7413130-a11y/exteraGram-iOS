import CoreGraphics
import SwiftSignalKit

public enum ExteraAppearance {
    public static var hidesUnreadCounters: Bool {
        ExteraSettingsStore.shared.value(for: ExteraPreferences.tabCounterMode) == 2
    }

    public static var hidesDividers: Bool {
        ExteraSettingsStore.shared.value(for: ExteraPreferences.dividerStyle) == 0
    }

    public static var avatarCornerFraction: CGFloat {
        let value = ExteraSettingsStore.shared.value(for: ExteraPreferences.avatarCorners)
        return CGFloat(min(28, max(0, value)) / 56)
    }

    public static var customSectionRadius: CGFloat? {
        guard let value = ExteraSettingsStore.shared.storedValue(for: ExteraPreferences.sectionRadius) else { return nil }
        return CGFloat(min(26, max(0, value)))
    }

    public static var stickerScale: CGFloat {
        let value = ExteraSettingsStore.shared.value(for: ExteraPreferences.stickerSize)
        return CGFloat(1 + (min(20, max(4, value)) - 12) / 24)
    }
}

/// Preferences that affect shared presentation data or resources on open screens.
public struct ExteraGlobalAppearance: Equatable {
    public let style: ExteraSurfaceStyle
    public let geometry: ExteraGeometry
    public let typography: ExteraTypography
    public let iconPack: ExteraIconPack
    public let sectionRadius: CGFloat?
    public let avatarRadius: Double

    public init(store: ExteraSettingsStore = .shared) {
        self.style = store.value(for: ExteraPreferences.interfaceStyle)
        self.geometry = store.value(for: ExteraPreferences.geometry).normalized
        self.typography = store.value(for: ExteraPreferences.typography).normalized
        self.iconPack = ExteraIconPack(store: store)
        self.sectionRadius = store.storedValue(for: ExteraPreferences.sectionRadius).map { CGFloat(min(32, max(0, $0))) }
        self.avatarRadius = store.value(for: ExteraPreferences.avatarCorners)
    }

    private static let currentValue = Atomic(value: ExteraGlobalAppearance())
    private static let changesPromise = ValuePromise(ExteraGlobalAppearance(), ignoreRepeated: true)
    private static let observation = ExteraSettingsStore.shared.changes.start(next: { _ in
        let appearance = ExteraGlobalAppearance()
        _ = Self.currentValue.swap(appearance)
        Self.changesPromise.set(appearance)
    })

    public static var current: Self {
        _ = self.observation
        return self.currentValue.with { $0 }
    }

    public static var changes: Signal<Self, NoError> {
        _ = self.observation
        return self.changesPromise.get()
    }

    /// Leaves the component's native dimension intact until the corresponding option is customized.
    public func controlRadius(_ original: CGFloat, height: CGFloat) -> CGFloat {
        return self.geometry.controlRadius(original, height: height, style: self.style)
    }

    public func sectionCornerRadius(_ nativeRadius: CGFloat, maximum: CGFloat = 32) -> CGFloat {
        let inherited: CGFloat
        switch self.style {
        case .telegram: inherited = nativeRadius
        case .classic: inherited = min(nativeRadius, 8)
        case .liquidGlass: inherited = max(nativeRadius, 22)
        }
        return min(maximum, self.sectionRadius ?? inherited)
    }

    public func horizontalInset(_ original: CGFloat) -> CGFloat {
        return max(0, original + CGFloat(self.geometry.insets - ExteraGeometry().insets))
    }
}

/// The chat uses this value to refresh existing rows only after a visual setting changes.
public struct ExteraChatVisualSettings: Equatable {
    private let typography: ExteraTypography
    private let hideShare: Bool
    private let hideTail: Bool
    private let editedIcon: Bool
    private let stickerSize: Double
    private let stickerShape: Int
    private let stickerTime: Int
    private let hidePremium: Bool
    private let freezeEmoji: Bool
    private let hideVideoRecording: Bool
    private let hidePrivateReactions: Bool
    private let hideChannelReactions: Bool
    private let hideGroupReactions: Bool

    public init(store: ExteraSettingsStore = .shared) {
        self.typography = store.value(for: ExteraPreferences.typography).normalized
        self.hideShare = store.value(for: ExteraPreferences.hideShareButton)
        self.hideTail = store.value(for: ExteraPreferences.removeMessageTail)
        self.editedIcon = store.value(for: ExteraPreferences.replaceEditedWithIcon)
        self.stickerSize = store.value(for: ExteraPreferences.stickerSize)
        self.stickerShape = store.value(for: ExteraPreferences.stickerShape)
        self.stickerTime = store.value(for: ExteraPreferences.stickerTimeMode)
        self.hidePremium = store.value(for: ExteraPreferences.hidePremiumBadges)
        self.freezeEmoji = store.value(for: ExteraPreferences.hideAnimatedEmoji)
        self.hideVideoRecording = store.value(for: ExteraPreferences.hideVideoRecording)
        self.hidePrivateReactions = store.value(for: ExteraPreferences.hideReactionsInPrivateChats)
        self.hideChannelReactions = store.value(for: ExteraPreferences.hideReactionsInChannels)
        self.hideGroupReactions = store.value(for: ExteraPreferences.hideReactionsInGroups)
    }
}
