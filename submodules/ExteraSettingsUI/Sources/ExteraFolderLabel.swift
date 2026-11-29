import ComponentFlow
import UIKit

public struct ExteraFolderLabel: Component {
    let title: String
    let icon: String
    let color: UIColor

    public init(title: String, icon: String, color: UIColor) {
        self.title = title
        self.icon = icon
        self.color = color
    }

    public func makeView() -> UILabel {
        let view = UILabel()
        view.lineBreakMode = .byTruncatingTail
        return view
    }

    public func update(view: UILabel, availableSize: CGSize, state: EmptyComponentState, environment: Environment<Empty>, transition: ComponentTransition) -> CGSize {
        let font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        let text = NSMutableAttributedString(string: "", attributes: [.font: font])
        if let image = UIImage(systemName: self.icon, withConfiguration: UIImage.SymbolConfiguration(font: font)) {
            let attachment = NSTextAttachment()
            attachment.image = image.withTintColor(self.color, renderingMode: .alwaysOriginal)
            text.append(NSAttributedString(attachment: attachment))
        }
        if !self.title.isEmpty {
            text.append(NSAttributedString(string: " " + self.title, attributes: [.font: font, .foregroundColor: self.color]))
        }
        view.attributedText = text
        return view.sizeThatFits(availableSize)
    }
}
