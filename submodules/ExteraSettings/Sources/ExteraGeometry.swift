import Foundation

public enum ExteraSectionDivider: Int, CaseIterable, Codable {
    case standard, hidden, line, segments

    public func title(_ strings: ExteraStrings) -> String {
        switch self {
        case .standard: return strings.text("Standard", "Стандартные")
        case .hidden: return strings.text("Hidden", "Скрытые")
        case .line: return strings.text("Lines", "Линии")
        case .segments: return strings.text("Segments", "Сегменты")
        }
    }
}

public struct ExteraGeometry: Codable, Equatable {
    public var buttonRadius = 10
    public var hasExplicitButtonRadius: Bool?
    public var spacing = 10
    public var insets = 12
    public var sectionHeaders = false
    public var dividers: ExteraSectionDivider = .standard

    public init() {}

    public var usesCustomButtonRadius: Bool {
        return self.hasExplicitButtonRadius ?? (self.buttonRadius != Self().buttonRadius)
    }

    public func controlRadius(_ original: CGFloat, height: CGFloat, style: ExteraSurfaceStyle) -> CGFloat {
        let radius: CGFloat
        if self.usesCustomButtonRadius {
            radius = CGFloat(self.buttonRadius)
        } else {
            switch style {
            case .telegram: radius = original
            case .classic: radius = min(original, 8)
            case .liquidGlass: radius = max(original, 18)
            }
        }
        return min(max(0, height / 2), radius)
    }

    public var normalized: Self {
        var copy = self
        copy.buttonRadius = min(22, max(0, self.buttonRadius))
        copy.spacing = min(24, max(4, self.spacing))
        copy.insets = min(24, max(8, self.insets))
        return copy
    }
}
